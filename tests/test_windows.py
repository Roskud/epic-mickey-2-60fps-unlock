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


def env_for(steam, **extra) -> dict:
    env = dict(os.environ, EM2_LANG="en", EM2_FORCE="1", EM2_NONINTERACTIVE="1",
               EM2_GAME_DIR=str(steam["game"]), EM2_BASE_URL=str(ROOT / "windows"),
               EM2_PAYLOAD_URL=str(ROOT / "release/DEM2.exe"))
    env.update(extra)
    return env


def run_command(shell: str, command: str, env: dict) -> subprocess.CompletedProcess:
    return subprocess.run([shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", command], env=env,
                          capture_output=True, text=True, encoding="utf-8", errors="replace",
                          stdin=subprocess.DEVNULL)


def test_get_ps1_is_ascii_without_exit():
    text = (ROOT / "windows/get.ps1").read_bytes()
    assert text.isascii(), "irm | iex must not depend on how the download is decoded"
    assert b"\nexit" not in text and " exit " not in text.decode()


def test_patcher_alone_downloads_payload(shell, steam, tmp_path):
    lone = tmp_path / "lone"
    lone.mkdir()
    shutil.copy(SCRIPT, lone / "patcher.ps1")
    result = subprocess.run([shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(lone / "patcher.ps1")],
                            env=env_for(steam), capture_output=True, text=True, encoding="utf-8",
                            errors="replace", stdin=subprocess.DEVNULL)
    assert result.returncode == 0, result.stdout + result.stderr
    assert "Downloading DEM2.exe" in result.stdout
    assert "-Restore" in result.stdout  # tells the one-line restore, not restore.bat
    assert patcher.is_patched(steam["game"] / "DEM2.exe")


def test_damaged_download_changes_nothing(shell, steam, tmp_path):
    lone = tmp_path / "lone"
    lone.mkdir()
    shutil.copy(SCRIPT, lone / "patcher.ps1")
    bad = tmp_path / "bad.exe"
    bad.write_bytes(b"MZ not the real thing")
    result = subprocess.run([shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(lone / "patcher.ps1")],
                            env=env_for(steam, EM2_PAYLOAD_URL=str(bad)), capture_output=True, text=True,
                            encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL)
    assert result.returncode == 1
    assert "checksum" in result.stdout
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE


def test_one_liner_irm_iex_and_restore(shell, steam):
    """irm .../get.ps1 | iex, then the scriptblock form with -Restore; the session must survive both."""
    get = str(ROOT / "windows/get.ps1").replace("'", "''")
    install = run_command(shell, f"Get-Content -Raw -LiteralPath '{get}' | Invoke-Expression; 'SESSION-ALIVE'", env_for(steam))
    assert "SESSION-ALIVE" in install.stdout, install.stdout + install.stderr
    assert "Done!" in install.stdout
    assert patcher.is_patched(steam["game"] / "DEM2.exe")

    restore = run_command(shell, f"& ([scriptblock]::Create((Get-Content -Raw -LiteralPath '{get}'))) -Restore; 'SESSION-ALIVE'",
                          env_for(steam))
    assert "SESSION-ALIVE" in restore.stdout, restore.stdout + restore.stderr
    assert (steam["game"] / "DEM2.exe").read_bytes() == ORIGINAL_EXE
    assert (steam["game"] / "ConfigFiles.ini").read_bytes() == SAMPLE_CONFIG.encode("latin-1")
