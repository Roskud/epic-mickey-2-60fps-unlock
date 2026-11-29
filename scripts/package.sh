#!/usr/bin/env bash
# Builds the three release archives into dist/:
#   EpicMickey2_60FPS_Windows.zip       install.bat + restore.bat + patcher.ps1 + release/DEM2.exe
#   EpicMickey2_60FPS_SteamDeck.zip     install.sh + restore.sh + .desktop launchers + release/DEM2.exe
#   EpicMickey2_60FPS_Manual_Files.zip  DEM2.exe + ConfigFiles.ini for copying by hand
# and SHA256SUMS.txt. File dates come from the last commit, so the archives are reproducible.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$ROOT/dist"
VERSION="$(cat "$ROOT/VERSION")"
STAMP="$(git -C "$ROOT" log -1 --format=%cd --date=format:%Y%m%d%H%M.%S 2>/dev/null || date +%Y%m%d%H%M.%S)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

rm -rf "$DIST"
mkdir -p "$DIST"

readme() {  # readme <platform text file> <dest>
    sed "s/@VERSION@/$VERSION/g" "$ROOT/docs/package/$1" > "$2"
}

pack() {  # pack <dir> <zip name>
    find "$1" -exec touch -h -t "$STAMP" {} +
    (cd "$1" && find . -mindepth 1 -print | LC_ALL=C sort | sed 's|^\./||' | zip -X -q -@ "$DIST/$2")
    echo "dist/$2"
}

# Windows
w="$WORK/windows"
mkdir -p "$w/release"
cp "$ROOT/windows/install.bat" "$ROOT/windows/restore.bat" "$ROOT/windows/patcher.ps1" "$w/"
cp "$ROOT/release/DEM2.exe" "$w/release/"
readme windows.txt "$w/README.txt"
sed -i 's/$/\r/' "$w/README.txt"
pack "$w" EpicMickey2_60FPS_Windows.zip

# Steam Deck / Linux
d="$WORK/steamdeck"
mkdir -p "$d/release"
cp "$ROOT/steamdeck/install.sh" "$ROOT/steamdeck/restore.sh" "$ROOT"/steamdeck/*.desktop "$d/"
cp "$ROOT/release/DEM2.exe" "$d/release/"
readme steamdeck.txt "$d/README.txt"
chmod 755 "$d/install.sh" "$d/restore.sh" "$d"/*.desktop
chmod 644 "$d/release/DEM2.exe" "$d/README.txt"
pack "$d" EpicMickey2_60FPS_SteamDeck.zip

# Manual
m="$WORK/manual"
mkdir -p "$m"
cp "$ROOT/release/DEM2.exe" "$m/"
sed 's/\r\{0,1\}$/\r/' "$ROOT/release/ConfigFiles.ini" > "$m/ConfigFiles.ini"
readme manual.txt "$m/README.txt"
sed -i 's/$/\r/' "$m/README.txt"
pack "$m" EpicMickey2_60FPS_Manual_Files.zip

(cd "$DIST" && sha256sum ./*.zip | sed 's| \./| |' > SHA256SUMS.txt)
echo "dist/SHA256SUMS.txt"
