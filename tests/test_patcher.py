"""patcher.py: config rewrite, exe patching and backups."""
from __future__ import annotations

import shutil
from pathlib import Path

import pytest

import patcher
from conftest import ORIGINAL_EXE, ROOT, SAMPLE_CONFIG, make_pe


def test_release_exe_matches_known_hash_and_limiter():
    data = (ROOT / "release/DEM2.exe").read_bytes()
    assert patcher.sha256(ROOT / "release/DEM2.exe") == patcher.PATCHED_SHA256
    assert not patcher.has_steamstub(data)
    assert data.find(patcher.LIMITER_60) == 0xE3F734
    assert patcher.LIMITER_30 not in data


def test_release_config_has_all_settings():
    assert patcher.config_ok((ROOT / "release/ConfigFiles.ini").read_bytes().decode("latin-1"))


def test_config_rewrite_keeps_crlf_and_other_lines():
    out = patcher.update_config_text(SAMPLE_CONFIG)
    lines = out.split("\r\n")
    assert "LockedFrameRate=60.0" in lines
    assert "LockedFrameRatePAL=60.0" in lines
    assert "WaitForVSync=false" in lines
    assert "PlayerStairHeight=0.30" in lines
    assert lines[-4:] == ["", "[DefaultAbilities_Toss]", "Height=7.5", ""]
    assert "Height=3" in lines  # Height in another section is not touched
    assert "\n" not in out.replace("\r\n", "")


def test_config_rewrite_is_idempotent():
    once = patcher.update_config_text(SAMPLE_CONFIG)
    assert patcher.update_config_text(once) == once


def test_existing_toss_section_is_fixed_not_duplicated():
    text = "LockedFrameRate=30.0\n[DefaultAbilities_Toss]\nHeight=5.0\nSpeed=2\n[Other]\nHeight=1\n"
    out = patcher.update_config_text(text)
    assert out.count("[DefaultAbilities_Toss]") == 1
    assert "[DefaultAbilities_Toss]\nHeight=7.5\nSpeed=2\n[Other]\nHeight=1\n" in out
    assert "Height=5.0" not in out


def test_limiter_patch():
    data = make_pe([".text"], b"x" * 10 + patcher.LIMITER_30 + b"y")
    patched = patcher.patch_limiter(data)
    assert patcher.LIMITER_60 in patched and len(patched) == len(data)
    assert patcher.patch_limiter(patched) == patched


def test_unknown_build_is_refused():
    with pytest.raises(patcher.PatchError):
        patcher.patch_limiter(make_pe([".text"], b"nothing here"))


def test_steamstub_detected_by_bind_section():
    assert patcher.has_steamstub(ORIGINAL_EXE)
    assert not patcher.has_steamstub(make_pe([".text", ".rdata"]))


def test_install_and_restore(steam):
    game: Path = steam["game"]
    assert patcher.main([str(game)]) == 1  # the fake exe is not the known Steam build
    assert (game / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert patcher.main([str(game), "--force"]) == 0
    assert patcher.is_patched(game / "DEM2.exe")
    assert (game / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE
    assert patcher.config_ok((game / "ConfigFiles.ini").read_bytes().decode("latin-1"))

    # second run changes nothing and keeps the original backup
    assert patcher.main([str(game), "--force"]) == 0
    assert (game / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE

    assert patcher.main([str(game), "--restore"]) == 0
    assert (game / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert (game / "ConfigFiles.ini").read_bytes() == SAMPLE_CONFIG.encode("latin-1")
    assert not (game / "DEM2.exe.bak").exists()


def test_in_place_patch_of_unprotected_exe(steam):
    game: Path = steam["game"]
    plain = make_pe([".text", ".rdata"], b"\0" * 8 + patcher.LIMITER_30)
    (game / "DEM2.exe").write_bytes(plain)
    assert patcher.main([str(game), "--in-place"]) == 0
    assert patcher.LIMITER_60 in (game / "DEM2.exe").read_bytes()
    assert patcher.is_patched(game / "DEM2.exe")
    assert patcher.main([str(game), "--in-place"]) == 0
    assert (game / "DEM2.exe.bak").read_bytes() == plain


def test_in_place_protected_exe_without_wine_fails_cleanly(steam, monkeypatch):
    monkeypatch.setattr(patcher.platform, "system", lambda: "Linux")
    monkeypatch.setattr(patcher.shutil, "which", lambda name: None)
    game: Path = steam["game"]
    assert patcher.main([str(game), "--in-place"]) == 1
    assert (game / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert not (game / "DEM2.exe.bak").exists()


def test_damaged_payload_is_refused(steam, tmp_path, monkeypatch):
    fake_root = tmp_path / "pkg"
    (fake_root / "release").mkdir(parents=True)
    shutil.copy(ROOT / "patcher.py", fake_root)
    (fake_root / "release/DEM2.exe").write_bytes(b"MZ broken")
    monkeypatch.setattr(patcher, "SCRIPT_DIR", fake_root)
    assert patcher.main([str(steam["game"]), "--force"]) == 1
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
