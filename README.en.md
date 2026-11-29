<div align="center">

<img src="assets/banner.png" alt="Disney Epic Mickey 2 — 60 FPS Fix" width="920"/>

# Disney Epic Mickey 2 — 60 FPS Fix

**Disney Epic Mickey 2: The Power of Two at 60 frames per second, with the Oswald toss fixed**  
Windows and Steam Deck · 1-click install · 1-click back to 30 FPS

[![Русский](https://img.shields.io/badge/Язык-Русский-263049?style=flat-square)](README.md)
[![English](https://img.shields.io/badge/Language-English-4da3ff?style=flat-square)](README.en.md)
![Windows | Steam Deck](https://img.shields.io/badge/Windows%20%7C%20Steam%20Deck-x86%20%C2%B7%20Proton-5fdc9a?style=flat-square)
[![Steam AppID 245300](https://img.shields.io/badge/Steam-245300-1b2838?style=flat-square)](https://store.steampowered.com/app/245300/)
[![CI](https://img.shields.io/github/actions/workflow/status/Roskud/epic-mickey-2-60fps-unlock/ci.yml?branch=main&label=tests&style=flat-square)](https://github.com/Roskud/epic-mickey-2-60fps-unlock/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Roskud/epic-mickey-2-60fps-unlock?style=flat-square&color=7c5cff)](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-4f545c?style=flat-square)](LICENSE)

</div>

---

## Download

| Archive | For | Contents |
|---|---|---|
| [**EpicMickey2_60FPS_Windows.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Windows.zip) | Windows 10 / 11 | `install.bat`, `restore.bat`, `patcher.ps1`, `release/DEM2.exe` |
| [**EpicMickey2_60FPS_SteamDeck.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_SteamDeck.zip) | Steam Deck, Linux | `install.sh`, `restore.sh`, Install/Restore launchers, `release/DEM2.exe` |
| [**EpicMickey2_60FPS_Manual_Files.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Manual_Files.zip) | Manual install | ready-made `DEM2.exe` and `ConfigFiles.ini` |

Every version and the checksums (`SHA256SUMS.txt`) are on the [releases page](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases).

---

## Quick install

### Windows — one command

Open **PowerShell** (Start → type `PowerShell`) and run:

```powershell
irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex
```

Then launch the game from Steam as usual.

What the command does:
- finds the game in every Steam library, on any drive (it reads the registry and `libraryfolders.vdf`);
- checks that `DEM2.exe` is the exact Steam build the mod is made for;
- downloads the 60 FPS `DEM2.exe` (17 MB) and verifies its SHA-256 checksum;
- makes backups and installs the mod.

If the game is in `Program Files`, Windows asks for administrator rights. If the game is not found, a folder picker opens. Temporary files are removed, and the PowerShell window stays open.

Back to 30 FPS (`-Status`, `-Force` and `-GameDir "…"` are passed the same way):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1))) -Restore
```

<details>
<summary>Without the command: install from the archive</summary>

1. Download and **extract the whole** [EpicMickey2_60FPS_Windows.zip](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Windows.zip).
2. Run **`install.bat`**.

</details>

### Steam Deck — one command

Switch to **Desktop Mode** (Steam button → Power → Switch to Desktop), open **Konsole** and run:

```bash
curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash
```

Go back to Gaming Mode and play. No `sudo` password and nothing to download by hand.

What the command does:
- finds the game on internal storage, on microSD cards and in Flatpak Steam;
- checks that `DEM2.exe` is the exact Steam build the mod is made for;
- downloads the 60 FPS `DEM2.exe` (17 MB) and verifies its SHA-256 checksum;
- makes backups and installs the mod;
- on Steam Deck, sets the game to the native **1280×800**, so there are no black bars.

Back to 30 FPS: the same command with `--restore`:

```bash
curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash -s -- --restore
```

<details>
<summary>Without the command: install from the archive</summary>

1. Download and extract [EpicMickey2_60FPS_SteamDeck.zip](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_SteamDeck.zip).
2. Double-click **"Установить (Install)"**, or run `./install.sh` in Konsole.

</details>

<img src="assets/install-steamdeck.png" alt="One-command install on Steam Deck: the game found on microSD" width="920"/>

> [!NOTE]
> The image is rendered from HTML in `docs/mockup` (`node scripts/render_assets.js`). The text in it is real installer output (Russian system language).

---

## Features

- **60 frames per second (FPS)** instead of the built-in 30 cap.
- **Oswald toss fixed.** At 60 FPS Oswald throws Mickey lower, and in Episode 2 some ledges become unreachable. `Height=7.5` in `[DefaultAbilities_Toss]` restores the height the game needs.
- **Steam works as usual**: overlay (`Shift+Tab`), "In-Game" status, achievements and playtime.
- **Backups.** `DEM2.exe.bak` and `ConfigFiles.ini.bak` are saved before any change. Running the installer again does not overwrite them; if Steam updates or repairs `DEM2.exe`, the backup is refreshed.
- **File checks**: the mod goes only over the known Steam `DEM2.exe` (SHA-256 `aeb0f417…`). The ready-made `DEM2.exe` is checked before installing, and `ConfigFiles.ini` after writing.
- **Careful config edits**: only the needed lines change. The file keeps its line endings, and an existing `[DefaultAbilities_Toss]` section is fixed, not duplicated.
- **Safe by default**: the installer refuses to touch files while the game is running. On failure it exits with a clear message and a non-zero code.
- **Russian and English** messages, picked from the system language.

---

## Uninstall (back to 30 FPS)

- **Windows**: `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1))) -Restore`, or `restore.bat`.
- **Steam Deck / Linux**: `curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash -s -- --restore`, the "Удалить (Restore)" launcher, or `./restore.sh`. If the installer created `AppSettings.ini`, restore removes it; if the file existed before, the old version comes back.

The original files come back from the backups. Without backups, use Steam: Properties → Installed Files → **Verify integrity of game files**.

---

## Installer options

<details>
<summary>Steam Deck / Linux — <code>install.sh</code></summary>

| Option | What it does |
|---|---|
| `--status` | Show what is installed, change nothing |
| `--restore` | Put the original files back (same as `restore.sh`) |
| `--game-dir DIR` | Use this game folder |
| `--resolution auto` | Default: 1280×800 on Steam Deck only |
| `--resolution 1920x1080` | Set your own resolution (on any device) |
| `--resolution off` | Leave the resolution alone |
| `--yes` | Never ask questions (for scripts) |
| `--force` | Install even if `DEM2.exe` is not the known Steam build |

The same settings can be given as `EM2_GAME_DIR`, `EM2_RESOLUTION`, `EM2_NONINTERACTIVE=1`, `EM2_FORCE=1`, `EM2_LANG=ru|en`.

With the one-line install, pass options after `-s --`: `… | bash -s -- --resolution off`.

```bash
./install.sh --game-dir "/run/media/deck/SD/steamapps/common/Disney Epic Mickey 2" --resolution off
```

</details>

<details>
<summary>Windows — <code>patcher.ps1</code></summary>

`install.bat` and `restore.bat` pass their arguments to `patcher.ps1`:

```bat
install.bat -Status
install.bat -GameDir "D:\SteamLibrary\steamapps\common\Disney Epic Mickey 2" -NonInteractive
```

| Option | What it does |
|---|---|
| `-Status` | Show what is installed |
| `-Restore` | Put the original files back |
| `-GameDir DIR` | Use this game folder |
| `-NonInteractive` | Never ask questions |
| `-Force` | Install even if `DEM2.exe` is not the known Steam build |
| `-Lang ru` / `-Lang en` | Message language |

</details>

<details>
<summary>Any OS — <code>patcher.py</code> (Python 3.8+)</summary>

```bash
python3 patcher.py                 # install (the game is found automatically)
python3 patcher.py --status
python3 patcher.py --restore
python3 patcher.py --in-place      # patch your own DEM2.exe instead of using release/DEM2.exe
```

With `--in-place`, SteamStub is removed from your copy of the game with `tools/Steamless`: directly on Windows, through Wine on Linux. Then one number in the file changes: the 30.0 limit becomes 60.0.

</details>

---

## Manual install

1. Open the game folder: Steam → Disney Epic Mickey 2 → Properties → Installed Files → **Browse**.
2. Keep copies of `DEM2.exe` and `ConfigFiles.ini` (for example, rename them to `*.bak`).
3. Copy `DEM2.exe` from [`release/`](release) into the game folder, replacing the old one.
4. Open `ConfigFiles.ini` in a text editor and change:
   ```ini
   WaitForVSync=false
   LockedFrameRate=60.0
   LockedFrameRatePAL=60.0
   ```
   then add at the end:
   ```ini
   [DefaultAbilities_Toss]
   Height=7.5
   ```
   Instead of editing, you can copy the ready-made [`release/ConfigFiles.ini`](release/ConfigFiles.ini).

---

## How it works

**Why a plain hex patch fails.** The Steam `DEM2.exe` is wrapped in SteamStub, Valve's copy protection (DRM), variant 3.1 x86. SteamStub checks the file's integrity, so after a hex edit of `DEM2.exe` the game does not start and shows `Application load error 3:0000065432`.

**The fix.** [Steamless](https://github.com/atom0s/Steamless) removes the SteamStub wrapper and keeps the link to `steam_api.dll`, so the overlay, achievements and playtime keep working. Then one floating-point constant changes in the `.rdata` section:

| File offset | Address (VA) | Before | After |
|---|---|---|---|
| `0xE3F738` | `0x01241738` | `00 00 F0 41` (30.0) | `00 00 70 42` (60.0) |

It sits between `-30.0` and `-90.0`. `patcher.py` uses these three numbers to find the spot and to check that the game build is supported.

**`ConfigFiles.ini`.** `LockedFrameRate` and `LockedFrameRatePAL` go up to 60, and `WaitForVSync=false` drops the wait for vertical sync. `[DefaultAbilities_Toss] Height=7.5` makes up for Oswald's lower toss, because the game's physics are tied to the frame rate.

**`AppSettings.ini` (Steam Deck).** It lives in the Proton prefix: `compatdata/245300/pfx/.../Disney Interactive Studios/Epic Mickey 2/`. The installer sets `WindowWidth=1280`, `WindowHeight=800` and fullscreen. It looks for `compatdata` in the same library as the game, microSD included.

---

## Troubleshooting

| Problem | What to do |
|---|---|
| "The game was not found" | Pass the folder: `install.sh --game-dir "…"`, or pick it in the folder dialog (Windows) |
| "`DEM2.exe` is not the known Steam build" | Another mod changed it. In Steam: Properties → Installed Files → Verify integrity of game files, then install again |
| "The game is running" | Close the game (on Steam Deck, in Gaming Mode too) and try again |
| "The game's Proton settings folder does not exist yet" | Launch the game once, close it and run `install.sh` again |
| Windows SmartScreen blocks `install.bat` | "More info" → "Run anyway" |
| Back at 30 FPS after a Steam update or file check | Run the installer again: it refreshes the backup and the patch |

---

## Repository layout

```
├── windows/            get.ps1 (one-command install), install.bat, restore.bat, patcher.ps1
├── steamdeck/          install.sh, restore.sh, .desktop launchers — Steam Deck and Linux
├── patcher.py          cross-platform Python installer, in-place patching (--in-place)
├── release/            ready-made DEM2.exe (60 FPS) and ConfigFiles.ini
├── tools/Steamless/    SteamStub removal for patcher.py --in-place
├── tests/              tests: patcher.py, install.sh, patcher.ps1 (PowerShell 5.1 and 7)
├── scripts/            package.sh builds the archives, render_assets.js the README images
└── docs/               archive readmes, release notes, HTML mockups for the images
```

**Development.** Run the tests with `python -m pytest`. `scripts/package.sh` builds the archives into `dist/`. To release, update `VERSION` and `docs/RELEASE_NOTES.md`, then push a `vX.Y.Z` tag: CI builds the archives and publishes the release.

---

## License

Scripts: [MIT](LICENSE). Disney Epic Mickey 2 belongs to Disney; the mod needs a purchased Steam copy of the game. [Steamless](https://github.com/atom0s/Steamless) is under its author's terms.

<sub>disney-epic-mickey-2 · epic-mickey-2 · 60fps · fps-unlock · steam-deck · steamos · proton · gamebryo · application-load-error-3:0000065432 · oswald-toss-fix</sub>
