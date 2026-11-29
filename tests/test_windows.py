"""windows/patcher.ps1 under Windows PowerShell 5.1 and PowerShell 7 (whichever are installed)."""
from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

import pytest

import patcher
from conftest import ORIGINAL_EXE, ROOT, SAMPLE_CONFIG

SCRIPT = ROOT / "windows/patcher.ps1"
SHELLS = [name for name in ("powershell", "pwsh") if shutil.which(name)]

pytestmark = pytest.mark.skipif(not SHELLS, reason="PowerShell is not installed")


@pytest.fixture(params=SHELLS)
def shell(request) -> str:
    return request.param


def run(shell: str, game: Path, *args: str, lang: str = "en", force: bool = True) -> subprocess.CompletedProcess:
    # the fake game's DEM2.exe is not the real Steam build
    env = dict(os.environ, EM2_LANG=lang, EM2_FORCE="1" if force else "0")
    command = [shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT),
               "-GameDir", str(game), "-NonInteractive", *args]
    return subprocess.run(command, env=env, capture_output=True, text=True, encoding="utf-8",
                          errors="replace", stdin=subprocess.DEVNULL)


def test_script_is_utf8_with_bom_and_crlf():
    raw = SCRIPT.read_bytes()
    assert raw.startswith(b"\xef\xbb\xbf"), "Windows PowerShell 5.1 needs a BOM to read Cyrillic text"
    assert b"\r\n" in raw and b"\n" not in raw.replace(b"\r\n", b"")


def test_install_status_restore(shell, steam):
    game = steam["game"]
    result = run(shell, game)
    assert result.returncode == 0, result.stdout + result.stderr
    assert patcher.is_patched(game / "DEM2.exe")
    assert (game / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE
    assert (game / "ConfigFiles.ini").read_bytes().decode("latin-1") == patcher.update_config_text(SAMPLE_CONFIG)

    again = run(shell, game)
    assert again.returncode == 0 and "already patched" in again.stdout
    assert (game / "DEM2.exe.bak").read_bytes() == ORIGINAL_EXE

    status = run(shell, game, "-Status")
    assert status.returncode == 0 and "patched (60 FPS)" in status.stdout

    restore = run(shell, game, "-Restore", lang="ru")
    assert restore.returncode == 0, restore.stdout + restore.stderr
    assert "Оригинальные файлы возвращены" in restore.stdout
    assert (game / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert (game / "ConfigFiles.ini").read_bytes() == SAMPLE_CONFIG.encode("latin-1")


def test_missing_game_fails(shell, tmp_path):
    result = run(shell, tmp_path)
    assert result.returncode == 1
    assert "DEM2.exe" in result.stdout


def test_unknown_steam_build_is_refused_without_force(shell, steam):
    result = run(shell, steam["game"], force=False)
    assert result.returncode == 1
    assert "-Force" in result.stdout
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
