<div align="center">

<img src="assets/banner.png" alt="Disney Epic Mickey 2 — 60 FPS Fix" width="920"/>

# Disney Epic Mickey 2 — 60 FPS Fix

**Disney Epic Mickey 2: The Power of Two в 60 кадрах в секунду, с исправленным броском Освальда**  
Windows и Steam Deck · Установка в 1 клик · Откат к 30 FPS в 1 клик

[![Русский](https://img.shields.io/badge/Язык-Русский-4da3ff?style=flat-square)](README.md)
[![English](https://img.shields.io/badge/Language-English-263049?style=flat-square)](README.en.md)
![Windows | Steam Deck](https://img.shields.io/badge/Windows%20%7C%20Steam%20Deck-x86%20%C2%B7%20Proton-5fdc9a?style=flat-square)
[![Steam AppID 245300](https://img.shields.io/badge/Steam-245300-1b2838?style=flat-square)](https://store.steampowered.com/app/245300/)
[![CI](https://img.shields.io/github/actions/workflow/status/Roskud/epic-mickey-2-60fps-unlock/ci.yml?branch=main&label=tests&style=flat-square)](https://github.com/Roskud/epic-mickey-2-60fps-unlock/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Roskud/epic-mickey-2-60fps-unlock?style=flat-square&color=7c5cff)](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-4f545c?style=flat-square)](LICENSE)

</div>

---

## Скачать

| Архив | Для чего | Что внутри |
|---|---|---|
| [**EpicMickey2_60FPS_Windows.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Windows.zip) | Windows 10 / 11 | `install.bat`, `restore.bat`, `patcher.ps1`, `release/DEM2.exe` |
| [**EpicMickey2_60FPS_SteamDeck.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_SteamDeck.zip) | Steam Deck, Linux | `install.sh`, `restore.sh`, ярлыки «Установить» и «Удалить», `release/DEM2.exe` |
| [**EpicMickey2_60FPS_Manual_Files.zip**](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Manual_Files.zip) | Ручная установка | готовые `DEM2.exe` и `ConfigFiles.ini` |

Все версии и контрольные суммы (`SHA256SUMS.txt`) — на [странице релизов](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases).

---

## Быстрая установка

### Windows — одной командой

Откройте **PowerShell** (Пуск → введите `PowerShell`) и выполните:

```powershell
irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex
```

Затем запускайте игру через Steam как обычно.

Что делает команда:
- находит игру во всех библиотеках Steam: по реестру и `libraryfolders.vdf`, на любом диске;
- проверяет, что `DEM2.exe` — именно Steam-версия игры, под которую сделан мод;
- скачивает `DEM2.exe` с 60 FPS (17 МБ) и сверяет его контрольную сумму SHA-256;
- делает резервные копии и ставит мод.

Если игра стоит в `Program Files`, Windows попросит права администратора. Если игра не нашлась, откроется окно выбора папки. Временные файлы удаляются, окно PowerShell остаётся открытым.

Вернуть 30 FPS (параметры `-Status`, `-Force`, `-GameDir "…"` передаются так же):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1))) -Restore
```

<details>
<summary>Без команды: установка из архива</summary>

1. Скачайте и **распакуйте целиком** [EpicMickey2_60FPS_Windows.zip](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_Windows.zip).
2. Запустите **`install.bat`**.

</details>

### Steam Deck — одной командой

Перейдите в **режим рабочего стола** (кнопка Steam → Питание → Переключиться на рабочий стол), откройте **Konsole** и выполните:

```bash
curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash
```

Вернитесь в игровой режим и играйте. Пароль `sudo` не нужен, скачивать ничего вручную тоже не нужно.

Что делает команда:
- находит игру на встроенной памяти, на карте microSD и во Flatpak-версии Steam;
- проверяет, что `DEM2.exe` — именно Steam-версия игры, под которую сделан мод;
- скачивает `DEM2.exe` с 60 FPS (17 МБ) и сверяет его контрольную сумму SHA-256;
- делает резервные копии и ставит мод;
- на Steam Deck выставляет в игре родное разрешение **1280×800** — без чёрных полос.

Вернуть 30 FPS — та же команда с `--restore`:

```bash
curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash -s -- --restore
```

<details>
<summary>Без команды: установка из архива</summary>

1. Скачайте и распакуйте [EpicMickey2_60FPS_SteamDeck.zip](https://github.com/Roskud/epic-mickey-2-60fps-unlock/releases/latest/download/EpicMickey2_60FPS_SteamDeck.zip).
2. Дважды щёлкните **«Установить (Install)»** или выполните в Konsole `./install.sh`.

</details>

<img src="assets/install-steamdeck.png" alt="Установка на Steam Deck одной командой: игра найдена на microSD" width="920"/>

> [!NOTE]
> Снимок отрисован из HTML в `docs/mockup` (`node scripts/render_assets.js`). Текст в окне — настоящий вывод установщика.

---

## Возможности

- **60 кадров в секунду (FPS)** вместо встроенного ограничения в 30.
- **Исправлен бросок Освальда.** При 60 FPS Освальд подбрасывает Микки ниже, и во 2-м эпизоде на некоторые уступы не допрыгнуть. Значение `Height=7.5` в `[DefaultAbilities_Toss]` возвращает нужную высоту.
- **Steam работает как обычно**: оверлей (`Shift+Tab`), статус «В игре», достижения и счётчик часов.
- **Резервные копии.** Перед изменениями сохраняются `DEM2.exe.bak` и `ConfigFiles.ini.bak`. Повторный запуск установщика их не затирает. Если Steam обновил или восстановил `DEM2.exe`, копия обновится.
- **Проверка файлов**: установщик ставит мод только поверх известной Steam-версии `DEM2.exe` (SHA-256 `aeb0f417…`). Контрольная сумма готового `DEM2.exe` сверяется до установки, изменения в `ConfigFiles.ini` — после записи.
- **Аккуратная правка конфига**: меняются только нужные строки. Окончания строк файла сохраняются, а уже существующий раздел `[DefaultAbilities_Toss]` исправляется, а не дублируется.
- **Защита от ошибок**: установщик не трогает файлы, пока игра запущена. При ошибке он выходит с понятным сообщением и кодом ≠ 0.
- **Русский и английский**: язык сообщений выбирается по языку системы.

---

## Удаление (возврат к 30 FPS)

- **Windows** — `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1))) -Restore` или `restore.bat`.
- **Steam Deck / Linux** — `curl -fsSL https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/steamdeck/install.sh | bash -s -- --restore`, ярлык «Удалить (Restore)» или `./restore.sh`. Удалится и `AppSettings.ini`, если его создал установщик; если файл был до установки, вернётся прежняя версия.

Оригинальные файлы возвращаются из резервных копий. Если копий нет, выберите в Steam: Свойства → Установленные файлы → **Проверить целостность файлов**.

---

## Параметры установщиков

<details>
<summary>Steam Deck / Linux — <code>install.sh</code></summary>

| Параметр | Что делает |
|---|---|
| `--status` | Показать, что установлено. Ничего не меняет |
| `--restore` | Вернуть оригинальные файлы (то же, что `restore.sh`) |
| `--game-dir ПАПКА` | Указать папку игры вручную |
| `--resolution auto` | По умолчанию: 1280×800 только на Steam Deck |
| `--resolution 1920x1080` | Задать своё разрешение (на любом устройстве) |
| `--resolution off` | Не трогать разрешение |
| `--yes` | Ничего не спрашивать (для скриптов) |
| `--force` | Ставить, даже если `DEM2.exe` не совпадает с известной Steam-версией |

Те же настройки задаются переменными окружения `EM2_GAME_DIR`, `EM2_RESOLUTION`, `EM2_NONINTERACTIVE=1`, `EM2_FORCE=1`, `EM2_LANG=ru|en`.

При запуске одной командой параметры передаются после `-s --`: `… | bash -s -- --resolution off`.

```bash
./install.sh --game-dir "/run/media/deck/SD/steamapps/common/Disney Epic Mickey 2" --resolution off
```

</details>

<details>
<summary>Windows — <code>patcher.ps1</code></summary>

`install.bat` и `restore.bat` передают свои аргументы в `patcher.ps1`:

```bat
install.bat -Status
install.bat -GameDir "D:\SteamLibrary\steamapps\common\Disney Epic Mickey 2" -NonInteractive
```

| Параметр | Что делает |
|---|---|
| `-Status` | Показать, что установлено |
| `-Restore` | Вернуть оригинальные файлы |
| `-GameDir ПАПКА` | Указать папку игры вручную |
| `-NonInteractive` | Ничего не спрашивать |
| `-Force` | Ставить, даже если `DEM2.exe` не совпадает с известной Steam-версией |
| `-Lang ru` / `-Lang en` | Язык сообщений |

</details>

<details>
<summary>Любая ОС — <code>patcher.py</code> (Python 3.8+)</summary>

```bash
python3 patcher.py                 # установить (игра ищется автоматически)
python3 patcher.py --status
python3 patcher.py --restore
python3 patcher.py --in-place      # пропатчить свой DEM2.exe, без готового release/DEM2.exe
```

С `--in-place` защита SteamStub снимается с вашей копии игры через `tools/Steamless`: на Windows напрямую, на Linux — через Wine. Затем в файле меняется одно число: ограничение 30.0 становится 60.0.

</details>

---

## Ручная установка

1. Откройте папку игры: Steam → Disney Epic Mickey 2 → Свойства → Установленные файлы → **Обзор**.
2. Сохраните копии `DEM2.exe` и `ConfigFiles.ini` (например, переименуйте в `*.bak`).
3. Скопируйте в папку игры `DEM2.exe` из [`release/`](release) с заменой.
4. Откройте `ConfigFiles.ini` в текстовом редакторе, измените строки:
   ```ini
   WaitForVSync=false
   LockedFrameRate=60.0
   LockedFrameRatePAL=60.0
   ```
   и добавьте в конец:
   ```ini
   [DefaultAbilities_Toss]
   Height=7.5
   ```
   Вместо правки можно скопировать готовый [`release/ConfigFiles.ini`](release/ConfigFiles.ini).

---

## Как это работает

**Почему не работает обычный hex-патч.** Steam-версия `DEM2.exe` упакована в SteamStub — защиту от копирования (DRM) от Valve, вариант 3.1 x86. SteamStub проверяет целостность файла, поэтому после правки `DEM2.exe` в hex-редакторе игра не запускается и выдаёт ошибку `Application load error 3:0000065432`.

**Решение.** [Steamless](https://github.com/atom0s/Steamless) снимает оболочку SteamStub, а связь со `steam_api.dll` остаётся. Поэтому оверлей, достижения и учёт времени работают. Затем в таблице констант (секция `.rdata`) меняется одно число с плавающей точкой:

| Смещение в файле | Адрес (VA) | Было | Стало |
|---|---|---|---|
| `0xE3F738` | `0x01241738` | `00 00 F0 41` (30.0) | `00 00 70 42` (60.0) |

Рядом лежат `-30.0` и `-90.0`. По этим трём числам `patcher.py` находит место патча и проверяет, что версия игры подходит.

**`ConfigFiles.ini`.** `LockedFrameRate` и `LockedFrameRatePAL` поднимаются до 60, `WaitForVSync=false` убирает ожидание вертикальной синхронизации. `[DefaultAbilities_Toss] Height=7.5` компенсирует более низкий бросок Освальда: физика игры привязана к частоте кадров.

**`AppSettings.ini` (Steam Deck).** Лежит в префиксе Proton: `compatdata/245300/pfx/.../Disney Interactive Studios/Epic Mickey 2/`. Установщик задаёт `WindowWidth=1280`, `WindowHeight=800` и полноэкранный режим. Папку `compatdata` он ищет в той же библиотеке, где стоит игра, — в том числе на microSD.

---

## Решение проблем

| Проблема | Что делать |
|---|---|
| «Игра не найдена» | Укажите папку: `install.sh --game-dir "…"` или выберите её в открывшемся окне (Windows) |
| «`DEM2.exe` не совпадает с известной Steam-версией» | Файл уже изменён другим модом. В Steam: Свойства → Установленные файлы → Проверить целостность файлов, затем повторите установку |
| «Игра запущена» | Закройте игру (на Steam Deck — и в игровом режиме), затем повторите |
| «Папка настроек игры в Proton ещё не создана» | Запустите игру один раз, закройте и снова запустите `install.sh` |
| Windows SmartScreen блокирует `install.bat` | «Подробнее» → «Выполнить в любом случае» |
| После обновления или проверки файлов в Steam снова 30 FPS | Запустите установщик ещё раз — он обновит резервную копию и патч |

---

## Структура репозитория

```
├── windows/            get.ps1 (установка одной командой), install.bat, restore.bat, patcher.ps1
├── steamdeck/          install.sh, restore.sh, ярлыки .desktop — Steam Deck и Linux
├── patcher.py          кроссплатформенный установщик на Python, патч на месте (--in-place)
├── release/            готовые DEM2.exe (60 FPS) и ConfigFiles.ini
├── tools/Steamless/    снятие SteamStub для patcher.py --in-place
├── tests/              тесты: patcher.py, install.sh, patcher.ps1 (PowerShell 5.1 и 7)
├── scripts/            package.sh — сборка архивов, render_assets.js — картинки для README
└── docs/               тексты для архивов, заметки к релизу, HTML-макеты картинок
```

**Разработка.** Тесты запускаются командой `python -m pytest`. Архивы собираются в `dist/` командой `scripts/package.sh`. Релиз выпускается так: обновите `VERSION` и `docs/RELEASE_NOTES.md`, затем отправьте тег `vX.Y.Z` — CI соберёт архивы и опубликует релиз.

---

## Лицензия

Скрипты — [MIT](LICENSE). Disney Epic Mickey 2 принадлежит Disney; для мода нужна купленная копия игры в Steam. [Steamless](https://github.com/atom0s/Steamless) распространяется на условиях его автора.

<sub>disney-epic-mickey-2 · epic-mickey-2 · 60fps · fps-unlock · steam-deck · steamos · proton · gamebryo · application-load-error-3:0000065432 · oswald-toss-fix</sub>
