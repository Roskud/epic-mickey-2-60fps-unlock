"""steamdeck/install.sh and restore.sh against a fake Steam library."""
from __future__ import annotations

import os
import subprocess
from pathlib import Path

import pytest

import patcher
from conftest import ORIGINAL_EXE, ROOT, SAMPLE_CONFIG

INSTALL = ROOT / "steamdeck/install.sh"
RESTORE = ROOT / "steamdeck/restore.sh"


def run(script: Path, steam: dict[str, Path], *args: str, deck: bool = False, lang: str = "en",
        force: bool = True, piped: bool = False, payload_url: str | None = None) -> subprocess.CompletedProcess:
    """Run a script; piped=True feeds it to bash on stdin from an empty folder, like curl | bash."""
    dmi = steam["home"].parent / "dmi"
    dmi.mkdir(exist_ok=True)
    (dmi / "board_vendor").write_text("Valve\n" if deck else "LENOVO\n")
    env = {
        "PATH": os.environ["PATH"],
        "HOME": str(steam["home"]),
        "EM2_LANG": lang,
        "EM2_DMI_DIR": str(dmi),
        "EM2_NONINTERACTIVE": "1",
        # the fake game's DEM2.exe is not the real Steam build
        "EM2_FORCE": "1" if force else "0",
        "EM2_PAYLOAD_URL": payload_url or (ROOT / "release/DEM2.exe").as_uri(),
    }
    if piped:
        cwd = steam["home"].parent / "cwd"
        cwd.mkdir(exist_ok=True)
        return subprocess.run(["bash", "-s", "--", *args], env=env, capture_output=True, text=True,
                              input=script.read_text(), cwd=cwd)
    return subprocess.run(["bash", str(script), *args], env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL)


def config(steam) -> str:
    return (steam["game"] / "ConfigFiles.ini").read_bytes().decode("latin-1")


def test_install_finds_game_on_sd_card_and_patches(steam):
    result = run(INSTALL, steam)
    assert result.returncode == 0, result.stdout + result.stderr
    game = steam["game"]
    assert patcher.is_patched(game / "DEM2.exe")
    assert (game / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE
    assert (game / "ConfigFiles.ini.bak").read_bytes() == SAMPLE_CONFIG.encode("latin-1")
    # the shell installer and patcher.py produce exactly the same ConfigFiles.ini
    assert config(steam) == patcher.update_config_text(SAMPLE_CONFIG)
    # not a Steam Deck: the resolution is left alone
    assert not (steam["appdata"] / "AppSettings.ini").exists()


def test_install_twice_keeps_original_backup(steam):
    assert run(INSTALL, steam).returncode == 0
    first = config(steam)
    result = run(INSTALL, steam)
    assert result.returncode == 0
    assert "already patched" in result.stdout
    assert config(steam) == first
    assert (steam["game"] / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE


def test_steam_update_refreshes_backup(steam):
    assert run(INSTALL, steam).returncode == 0
    updated = ORIGINAL_EXE + b"new build"
    (steam["game"] / "DEM2.exe").write_bytes(updated)
    assert run(INSTALL, steam).returncode == 0
    assert (steam["game"] / "DEM2.exe.bak").read_bytes() == updated


def test_steam_deck_resolution_created_and_removed(steam):
    assert run(INSTALL, steam, deck=True).returncode == 0
    ini = steam["appdata"] / "AppSettings.ini"
    text = ini.read_text()
    assert "WindowWidth=1280" in text and "WindowHeight=800" in text
    assert run(RESTORE, steam, deck=True).returncode == 0
    assert not ini.exists()


def test_existing_appsettings_is_backed_up_and_restored(steam):
    ini = steam["appdata"] / "AppSettings.ini"
    original = "[Renderer]\r\nWindowWidth=1920\r\nWindowHeight=1080\r\nAntiAliasing=1\r\n"
    ini.write_bytes(original.encode())
    assert run(INSTALL, steam, "--resolution", "1280x720").returncode == 0
    text = ini.read_text()
    assert "WindowWidth=1280" in text and "WindowHeight=720" in text and "AntiAliasing=1" in text
    assert run(RESTORE, steam).returncode == 0
    assert ini.read_bytes() == original.encode()


def test_restore_returns_original_files(steam):
    assert run(INSTALL, steam).returncode == 0
    result = run(RESTORE, steam)
    assert result.returncode == 0, result.stderr
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert config(steam) == SAMPLE_CONFIG
    assert not (steam["game"] / "DEM2.exe.bak").exists()


def test_restore_without_backups_is_harmless(steam):
    result = run(RESTORE, steam)
    assert result.returncode == 0
    assert "nothing to restore" in result.stderr


def test_status_changes_nothing(steam):
    before = sorted(p.name for p in steam["game"].iterdir())
    result = run(INSTALL, steam, "--status")
    assert result.returncode == 0
    assert sorted(p.name for p in steam["game"].iterdir()) == before


def test_explicit_game_dir_and_russian_messages(steam, tmp_path):
    other = tmp_path / "elsewhere"
    other.mkdir()
    for name in ("DEM2.exe", "ConfigFiles.ini"):
        (other / name).write_bytes((steam["game"] / name).read_bytes())
    result = run(INSTALL, steam, "--game-dir", str(other), lang="ru")
    assert result.returncode == 0
    assert "Готово" in result.stdout
    assert patcher.is_patched(other / "DEM2.exe")
    assert not (steam["game"] / "DEM2.exe.bak").exists()


def test_game_not_found_fails(steam):
    (steam["home"] / ".local/share/Steam/steamapps/libraryfolders.vdf").unlink()
    result = run(INSTALL, steam)
    assert result.returncode == 1
    assert "--game-dir" in result.stderr


@pytest.mark.parametrize("value", ["big", "1280"])
def test_bad_resolution_is_rejected(steam, value):
    assert run(INSTALL, steam, "--resolution", value).returncode == 1


def test_appsettings_crlf_is_kept_when_keys_are_added(steam):
    ini = steam["appdata"] / "AppSettings.ini"
    ini.write_bytes(b"[Renderer]\r\nAntiAliasing=1\r\n[Launcher]\r\nLanguage=1\r\n")
    assert run(INSTALL, steam, "--resolution", "1280x800").returncode == 0
    raw = ini.read_bytes()
    assert b"\n" not in raw.replace(b"\r\n", b""), raw
    assert raw.startswith(b"[Renderer]\r\n") and b"WindowWidth=1280\r\n" in raw and b"[Launcher]\r\nLanguage=1\r\n" in raw


def test_unknown_steam_build_is_refused_without_force(steam):
    result = run(INSTALL, steam, force=False)
    assert result.returncode == 1
    assert "--force" in result.stderr
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert not (steam["game"] / "DEM2.exe.bak").exists()


def test_one_liner_downloads_payload(steam):
    """curl ... | bash: no archive next to the script, DEM2.exe is downloaded and verified."""
    result = run(INSTALL, steam, piped=True)
    assert result.returncode == 0, result.stdout + result.stderr
    assert patcher.is_patched(steam["game"] / "DEM2.exe")
    assert "Downloading DEM2.exe" in result.stdout
    assert "| bash -s -- --restore" in result.stdout
    assert not list((steam["home"].parent / "cwd").iterdir())

    restore = run(INSTALL, steam, "--restore", piped=True)
    assert restore.returncode == 0, restore.stderr
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE


def test_one_liner_failed_download_changes_nothing(steam, tmp_path):
    result = run(INSTALL, steam, piped=True, payload_url=(tmp_path / "missing.exe").as_uri())
    assert result.returncode == 1
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert not (steam["game"] / "DEM2.exe.bak").exists()


def test_one_liner_damaged_download_changes_nothing(steam, tmp_path):
    bad = tmp_path / "bad.exe"
    bad.write_bytes(b"MZ not the real thing")
    result = run(INSTALL, steam, piped=True, payload_url=bad.as_uri())
    assert result.returncode == 1
    assert "checksum" in result.stderr
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE


def test_help_works_when_piped(steam):
    result = run(INSTALL, steam, "--help", piped=True)
    assert result.returncode == 0 and "--restore" in result.stdout
