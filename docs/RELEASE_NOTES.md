## Disney Epic Mickey 2 — 60 FPS Fix

| Архив / Archive | Для чего / For |
|---|---|
| `EpicMickey2_60FPS_Windows.zip` | Windows 10 / 11 — запустите / run `install.bat` |
| `EpicMickey2_60FPS_SteamDeck.zip` | Steam Deck, Linux — «Установить (Install)» или / or `./install.sh` |
| `EpicMickey2_60FPS_Manual_Files.zip` | Готовые / ready-made `DEM2.exe` + `ConfigFiles.ini` |

Контрольные суммы / checksums: `SHA256SUMS.txt`. Инструкция / guide: [README](https://github.com/Roskud/epic-mickey-2-60fps-unlock#readme).

### 1.1.0

- Steam Deck: install with one command, nothing to download by hand:
  `curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash`
- Windows: install with one command in PowerShell:
  `irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex`
- The installers only replace the known Steam `DEM2.exe` (SHA-256 `aeb0f417…`); anything else needs `--force`.

- New installers for Windows and Steam Deck with one shared behaviour: `--status`, `--restore`, `--game-dir`, non-interactive mode, Russian and English messages.
- Windows: fixed garbled Cyrillic in Windows PowerShell 5.1, a broken `restore.bat`, a crash in the folder picker; finds every Steam library on every drive; asks for administrator rights when the game is in `Program Files`; no longer starts the Microsoft Store when Python is missing.
- Steam Deck: the resolution is set for games on microSD too and only on Steam Deck (`--resolution`); `restore.sh` finds every library and reverts `AppSettings.ini`; new "Удалить (Restore)" launcher.
- Backups are never overwritten with already-patched files and are refreshed after a Steam update; the ready-made `DEM2.exe` is checked against its SHA-256 before installing.
- `ConfigFiles.ini`: an existing `[DefaultAbilities_Toss]` section is fixed instead of duplicated; line endings are kept.
- `patcher.py`: SteamStub is detected by its `.bind` section (it used to patch the still-protected exe, which ends in `Application load error 3:0000065432`); new `--status` and `--in-place`.
- Tests and CI for every installer (bash, Windows PowerShell 5.1, PowerShell 7, Python); archives are built by CI.
