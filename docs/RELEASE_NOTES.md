## Disney Epic Mickey 2 — 60 FPS Fix

60 кадров в секунду (FPS) и исправленный бросок Освальда. 60 frames per second (FPS) and the Oswald toss fix.

### Установка одной командой / One-command install

**Windows** — PowerShell:

```powershell
irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex
```

**Steam Deck** — режим рабочего стола, Konsole / Desktop Mode, Konsole:

```bash
curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash
```

Вернуть 30 FPS / back to 30 FPS: `& ([scriptblock]::Create((irm …/windows/get.ps1))) -Restore` · `curl … | bash -s -- --restore`

### Архивы / Archives

| Архив / Archive | Для чего / For |
|---|---|
| `EpicMickey2_60FPS_Windows.zip` | Windows 10 / 11 — `install.bat` |
| `EpicMickey2_60FPS_SteamDeck.zip` | Steam Deck, Linux — «Установить (Install)» / `./install.sh` |
| `EpicMickey2_60FPS_Manual_Files.zip` | Готовые / ready-made `DEM2.exe` + `ConfigFiles.ini` |

Контрольные суммы / checksums: `SHA256SUMS.txt`. Инструкция / guide: [README](https://github.com/Roskud/epic-mickey-2-60fps-unlock#readme).

### Что нового в 1.1.0 / What's new in 1.1.0

- One-command install for Windows (`irm | iex`) and Steam Deck (`curl | bash`): the 60 FPS `DEM2.exe` is downloaded and checked against its SHA-256.
- The mod goes only over the known Steam `DEM2.exe` (SHA-256 `aeb0f417…`); anything else needs `--force` / `-Force`.
- New installers with the same options on both systems: `--status`, `--restore`, `--game-dir`, non-interactive mode, Russian and English messages.
- Windows: fixed garbled Cyrillic in Windows PowerShell 5.1, the broken `restore.bat` and a crash in the folder picker. The installer finds every Steam library on every drive, asks for administrator rights when the game is in `Program Files`, and no longer opens the Microsoft Store when Python is missing.
- Steam Deck: 1280×800 is now set for games on microSD too, and only on Steam Deck (`--resolution`). `restore.sh` finds every library and reverts `AppSettings.ini`. New "Удалить (Restore)" launcher.
- Backups are never overwritten with patched files and are refreshed after a Steam update.
- `ConfigFiles.ini`: an existing `[DefaultAbilities_Toss]` section is fixed, not duplicated; line endings are kept.
- `patcher.py` detects SteamStub by its `.bind` section. It used to patch the still-protected exe, which ends in `Application load error 3:0000065432`. New `--status` and `--in-place`.
- Tests and CI for every installer (bash, Windows PowerShell 5.1, PowerShell 7, Python); the archives are built by CI.
