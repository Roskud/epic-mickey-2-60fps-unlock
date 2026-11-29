#!/usr/bin/env python3
"""Disney Epic Mickey 2: The Power of Two — 60 FPS & Oswald toss fix (cross-platform CLI).

    python3 patcher.py                  install (finds the game automatically)
    python3 patcher.py --restore        put the original files back (30 FPS)
    python3 patcher.py --status         show what is installed, change nothing
    python3 patcher.py "D:\\SteamLibrary\\steamapps\\common\\Disney Epic Mickey 2"

The ready-made release/DEM2.exe is used when it is next to this script. Without it the
game's own DEM2.exe is patched in place: SteamStub is removed with tools/Steamless
(through Wine outside Windows) and the 30.0f frame limit becomes 60.0f.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import platform
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

VERSION = "1.1.0"
GAME_NAME = "Disney Epic Mickey 2"
EXE = "DEM2.exe"
CONFIG = "ConfigFiles.ini"
# DEM2.exe of the Steam release (SteamStub-protected) and the 60 FPS build made from it
ORIGINAL_SHA256 = "aeb0f4173156378f4e05811b97c2aea0b3783404a53ee770f43d66d25a80931d"
PATCHED_SHA256 = "5c476da678b55b5f2736f57f17aeba8916db8f0a56e9698b1a9723f879d8d530"
SCRIPT_DIR = Path(__file__).resolve().parent

# Frame limiter in .rdata: -30.0f, +30.0f, -90.0f. Only the middle value changes.
LIMITER_30 = struct.pack("<3f", -30.0, 30.0, -90.0)
LIMITER_60 = struct.pack("<3f", -30.0, 60.0, -90.0)
LIMITER_VALUE_OFFSET = 4


class PatchError(Exception):
    pass


# ---------------------------------------------------------------- discovery

def steam_roots() -> list[Path]:
    roots: list[Path] = []
    if platform.system() == "Windows":
        try:
            import winreg

            for hive, key in ((winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam"),
                              (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam")):
                try:
                    with winreg.OpenKey(hive, key) as handle:
                        for name in ("SteamPath", "InstallPath"):
                            try:
                                roots.append(Path(winreg.QueryValueEx(handle, name)[0]))
                            except OSError:
                                pass
                except OSError:
                    pass
        except ImportError:
            pass
        for env in ("ProgramFiles(x86)", "ProgramFiles"):
            if os.environ.get(env):
                roots.append(Path(os.environ[env]) / "Steam")
    else:
        home = Path.home()
        roots += [home / ".local/share/Steam", home / ".steam/steam", home / ".steam/root",
                  home / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
                  home / ".var/app/com.valvesoftware.Steam/.steam/steam"]
    return roots


def parse_library_folders(vdf: Path) -> list[Path]:
    try:
        text = vdf.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return []
    return [Path(m.replace("\\\\", "\\")) for m in re.findall(r'"path"\s+"([^"]+)"', text)]


def steam_libraries() -> list[Path]:
    libraries: list[Path] = []
    for root in steam_roots():
        libraries.append(root)
        for vdf in (root / "steamapps/libraryfolders.vdf", root / "config/libraryfolders.vdf"):
            libraries += parse_library_folders(vdf)
    if platform.system() == "Windows":
        for letter in "CDEFGHIJKLMNOPQRSTUVWXYZ":
            drive = Path(f"{letter}:\\")
            if drive.exists():
                libraries += [drive / sub for sub in ("SteamLibrary", "Steam", "Games/SteamLibrary", "Games/Steam")]
    else:
        for pattern in ("/run/media/*/*", "/run/media/*", "/media/*/*", "/mnt/*"):
            libraries += [p for p in Path("/").glob(pattern.lstrip("/")) if (p / "steamapps").is_dir()]
    unique: list[Path] = []
    for lib in libraries:
        if lib not in unique:
            unique.append(lib)
    return unique


def find_game_dir() -> Path | None:
    for directory in (Path.cwd(), SCRIPT_DIR):
        if (directory / EXE).is_file() and (directory / CONFIG).is_file():
            return directory
    for lib in steam_libraries():
        directory = lib / "steamapps" / "common" / GAME_NAME
        if (directory / EXE).is_file():
            return directory
    return None


# ---------------------------------------------------------------- DEM2.exe

def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def is_patched(path: Path) -> bool:
    """The ready-made 60 FPS build, or an exe this script patched in place."""
    if not path.is_file():
        return False
    if sha256(path) == PATCHED_SHA256:
        return True
    data = path.read_bytes()
    try:
        return not has_steamstub(data) and data.count(LIMITER_60) == 1 and LIMITER_30 not in data
    except PatchError:
        return False


def pe_sections(data: bytes) -> list[str]:
    """Names of the PE sections; SteamStub adds one called .bind."""
    if data[:2] != b"MZ":
        raise PatchError(f"{EXE} is not a Windows executable")
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        raise PatchError(f"{EXE} is not a Windows executable")
    count = struct.unpack_from("<H", data, pe + 6)[0]
    table = pe + 24 + struct.unpack_from("<H", data, pe + 20)[0]
    return [data[table + 40 * i:table + 40 * i + 8].rstrip(b"\0").decode("ascii", "replace") for i in range(count)]


def has_steamstub(data: bytes) -> bool:
    return ".bind" in pe_sections(data)


def patch_limiter(data: bytes) -> bytes:
    """Return the executable with the 30 FPS limit raised to 60 FPS."""
    if data.count(LIMITER_60) == 1 and LIMITER_30 not in data:
        return data
    if data.count(LIMITER_30) != 1:
        raise PatchError("frame limiter not found: this DEM2.exe build is not supported")
    index = data.index(LIMITER_30)
    return data[:index] + LIMITER_60 + data[index + len(LIMITER_30):]


def run_steamless(exe: Path) -> bytes:
    cli = SCRIPT_DIR / "tools" / "Steamless" / "Steamless.CLI.exe"
    if not cli.is_file():
        raise PatchError(f"Steamless not found: {cli}")
    command = [str(cli), str(exe)]
    if platform.system() != "Windows":
        if not shutil.which("wine"):
            raise PatchError("DEM2.exe is protected by SteamStub; removing it here needs Wine "
                             "(or use install.sh with the ready-made release/DEM2.exe)")
        command.insert(0, "wine")
    unpacked = exe.with_name(exe.name + ".unpacked.exe")
    unpacked.unlink(missing_ok=True)
    result = subprocess.run(command, capture_output=True, text=True, timeout=180)
    if not unpacked.is_file():
        raise PatchError(f"Steamless failed:\n{result.stdout}{result.stderr}")
    try:
        return unpacked.read_bytes()
    finally:
        unpacked.unlink(missing_ok=True)


def find_payload(game_dir: Path) -> Path | None:
    for candidate in (SCRIPT_DIR / "release" / EXE, SCRIPT_DIR / EXE):
        if candidate.is_file() and candidate.resolve() != (game_dir / EXE).resolve():
            return candidate
    return None


def install_exe(game_dir: Path, use_payload: bool = True, force: bool = False) -> str:
    exe = game_dir / EXE
    backup = exe.with_name(EXE + ".bak")
    if is_patched(exe):
        return "already patched"

    payload = find_payload(game_dir) if use_payload else None
    if payload is not None:
        # the ready-made exe is built from one exact Steam build; do not put it over anything else
        if sha256(exe) != ORIGINAL_SHA256 and not force:
            raise PatchError(f"{EXE} is not the known Steam build (changed by another mod, or a different "
                             "version); verify the game files in Steam, or use --force or --in-place")
        if sha256(payload) != PATCHED_SHA256:
            raise PatchError(f"{payload} is damaged (checksum mismatch); download it again")
        new_data = payload.read_bytes()
        how = "ready-made release/DEM2.exe"
    else:
        data = exe.read_bytes()
        if has_steamstub(data):
            data = run_steamless(exe)
        new_data = patch_limiter(data)
        how = "patched in place"

    shutil.copy2(exe, backup)
    exe.write_bytes(new_data)
    return how


# ---------------------------------------------------------------- ConfigFiles.ini

def update_config_text(text: str) -> str:
    """60 FPS limit, no VSync wait, [DefaultAbilities_Toss] Height=7.5; other lines kept as they are."""
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = re.split(r"\r?\n", text)
    if lines and lines[-1] == "":
        lines.pop()
    out: list[str] = []
    in_toss = seen = False
    for line in lines:
        if re.match(r"\s*\[", line):
            in_toss = re.fullmatch(r"\s*\[DefaultAbilities_Toss\]\s*", line) is not None
            out.append(line)
            if in_toss:
                out.append("Height=7.5")
                seen = True
        elif in_toss and re.match(r"\s*Height\s*=", line):
            continue
        elif re.match(r"\s*LockedFrameRate\s*=", line):
            out.append("LockedFrameRate=60.0")
        elif re.match(r"\s*LockedFrameRatePAL\s*=", line):
            out.append("LockedFrameRatePAL=60.0")
        elif re.match(r"\s*WaitForVSync\s*=", line, re.IGNORECASE):
            out.append("WaitForVSync=false")
        else:
            out.append(line)
    if not seen:
        out += ["", "[DefaultAbilities_Toss]", "Height=7.5"]
    return newline.join(out) + newline


def config_ok(text: str) -> bool:
    return all(re.search(p, text, re.MULTILINE) for p in
               (r"^LockedFrameRate=60\.0", r"^\[DefaultAbilities_Toss\]", r"^Height=7\.5"))


def install_config(game_dir: Path) -> None:
    config = game_dir / CONFIG
    backup = config.with_name(CONFIG + ".bak")
    if not backup.exists():
        shutil.copy2(config, backup)
    raw = config.read_bytes().decode("latin-1")
    config.write_bytes(update_config_text(raw).encode("latin-1"))


# ---------------------------------------------------------------- commands

def restore(game_dir: Path) -> list[str]:
    restored = []
    for name in (EXE, CONFIG):
        backup = game_dir / (name + ".bak")
        if backup.exists():
            os.replace(backup, game_dir / name)
            restored.append(name)
    return restored


def status(game_dir: Path) -> None:
    exe, config = game_dir / EXE, game_dir / CONFIG
    if is_patched(exe):
        state = "patched (60 FPS)"
    elif exe.is_file() and sha256(exe) == ORIGINAL_SHA256:
        state = "original Steam build (30 FPS)"
    else:
        state = "unknown build"
    print(f"    {EXE}: {state}")
    ok = config.is_file() and config_ok(config.read_bytes().decode("latin-1"))
    print(f"    {CONFIG}: {'60 FPS settings and toss fix are in place' if ok else 'no mod changes'}")
    for name in (EXE, CONFIG):
        if (game_dir / (name + ".bak")).exists():
            print(f"    backup: {name}.bak")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Disney Epic Mickey 2 — 60 FPS & Oswald toss fix")
    parser.add_argument("game_dir", nargs="?", type=Path, help="game folder (found automatically if omitted)")
    parser.add_argument("--restore", "--uninstall", action="store_true", help="put the original files back")
    parser.add_argument("--status", action="store_true", help="show what is installed")
    parser.add_argument("--in-place", action="store_true",
                        help="patch the game's own DEM2.exe even if release/DEM2.exe is available")
    parser.add_argument("--force", action="store_true",
                        help="install release/DEM2.exe over a DEM2.exe that is not the known Steam build")
    parser.add_argument("--version", action="version", version=VERSION)
    args = parser.parse_args(argv)

    print("=" * 60)
    print(f"  Disney Epic Mickey 2 — 60 FPS Fix {VERSION}")
    print("=" * 60)

    game_dir = args.game_dir or find_game_dir()
    if game_dir is None or not (game_dir / EXE).is_file():
        print(f"[-] {EXE} not found. Pass the game folder, for example:")
        print(f'    python3 patcher.py "C:\\Program Files (x86)\\Steam\\steamapps\\common\\{GAME_NAME}"')
        return 1
    game_dir = game_dir.resolve()
    print(f"[+] Game folder: {game_dir}")

    try:
        if args.status:
            status(game_dir)
        elif args.restore:
            restored = restore(game_dir)
            if restored:
                print(f"[+] Restored: {', '.join(restored)} (30 FPS)")
            else:
                print("[!] No backups found, nothing to restore")
        else:
            if not (game_dir / CONFIG).is_file():
                raise PatchError(f"{CONFIG} is missing from the game folder; verify the game files in Steam")
            print(f"[+] {EXE}: {install_exe(game_dir, use_payload=not args.in_place, force=args.force)}")
            install_config(game_dir)
            print(f"[+] {CONFIG}: LockedFrameRate=60.0, WaitForVSync=false, [DefaultAbilities_Toss] Height=7.5")
            print("[+] Done! Launch the game from Steam as usual. Back to 30 FPS: patcher.py --restore")
    except (PatchError, OSError, subprocess.SubprocessError) as error:
        print(f"[-] {error}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
