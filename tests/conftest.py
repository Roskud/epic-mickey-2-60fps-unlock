"""Shared fixtures: a fake Steam library with a fake copy of the game."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

import patcher  # noqa: E402

GAME_NAME = "Disney Epic Mickey 2"

# Shape of the game's ConfigFiles.ini (CRLF, values spread over many lines).
SAMPLE_CONFIG = (
    "BucketMemoryUse=true\r\n"
    "WaitForVSync=TRUE\r\n"
    "PlayerStairHeight=0.30\r\n"
    "LockedFrameRate=30.0\r\n"
    "LockedFrameRatePAL=25.0\r\n"
    "[CONV_PoTW_DoorPirateDefault]\r\n"
    "Text1=Are you going to help me?\r\n"
    "Height=3\r\n"
)


def make_pe(sections: list[str], payload: bytes = b"") -> bytes:
    """A minimal PE image with the given section names followed by payload bytes."""
    pe = 0x40
    header = bytearray(pe + 24 + 40 * len(sections))
    header[:2] = b"MZ"
    struct.pack_into("<I", header, 0x3C, pe)
    header[pe:pe + 4] = b"PE\0\0"
    struct.pack_into("<HH", header, pe + 4, 0x14C, len(sections))
    struct.pack_into("<H", header, pe + 20, 0)
    for i, name in enumerate(sections):
        header[pe + 24 + 40 * i:pe + 24 + 40 * i + 8] = name.encode().ljust(8, b"\0")
    return bytes(header) + payload


ORIGINAL_EXE = make_pe([".text", ".rdata", ".bind"], b"\0" * 64 + patcher.LIMITER_30 + b"\0" * 64)


@pytest.fixture
def steam(tmp_path: Path) -> dict[str, Path]:
    """HOME with Steam on the internal drive and the game in a second library (SD card)."""
    home = tmp_path / "home"
    steam_root = home / ".local/share/Steam"
    (steam_root / "steamapps").mkdir(parents=True)
    sd = tmp_path / "run/media/deck/sdcard"
    game = sd / "steamapps/common" / GAME_NAME
    game.mkdir(parents=True)
    (steam_root / "steamapps/libraryfolders.vdf").write_text(
        '"libraryfolders"\n{\n\t"0"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n\t"1"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n}\n'
        % (steam_root, sd)
    )
    (game / "DEM2.exe").write_bytes(ORIGINAL_EXE)
    (game / "ConfigFiles.ini").write_bytes(SAMPLE_CONFIG.encode("latin-1"))
    appdata = sd / ("steamapps/compatdata/245300/pfx/drive_c/users/steamuser/AppData/Roaming/"
                    "Disney Interactive Studios/Epic Mickey 2")
    appdata.mkdir(parents=True)
    return {"home": home, "game": game, "appdata": appdata, "sd": sd}
