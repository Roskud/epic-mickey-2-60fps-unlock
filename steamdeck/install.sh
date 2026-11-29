#!/usr/bin/env bash
# Disney Epic Mickey 2: The Power of Two — 60 FPS & Oswald toss fix
# Installer for Steam Deck (SteamOS) and desktop Linux (Steam + Proton).
#
#   ./install.sh                      install (finds the game automatically)
#   ./install.sh --restore            put the original files back (30 FPS)
#   ./install.sh --status             show what is installed, change nothing
#   ./install.sh --game-dir DIR       use this game folder
#   ./install.sh --resolution 1280x800|auto|off
#                                     in-game resolution (auto: 1280x800 on Steam Deck only)
#   ./install.sh --yes                never ask questions (also EM2_NONINTERACTIVE=1)
#
# The same settings can be given as environment variables:
#   EM2_GAME_DIR, EM2_RESOLUTION, EM2_NONINTERACTIVE=1, EM2_LANG=ru|en
set -euo pipefail

readonly VERSION="1.1.0"
readonly APP_ID="245300"
readonly GAME_NAME="Disney Epic Mickey 2"
readonly EXE="DEM2.exe"
readonly CONFIG="ConfigFiles.ini"
readonly PATCHED_SHA256="5c476da678b55b5f2736f57f17aeba8916db8f0a56e9698b1a9723f879d8d530"
readonly APPSETTINGS_REL="pfx/drive_c/users/steamuser/AppData/Roaming/Disney Interactive Studios/Epic Mickey 2"
readonly CREATED_MARK=".em2-60fps-created"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

action="install"
game_dir="${EM2_GAME_DIR:-}"
resolution="${EM2_RESOLUTION:-auto}"
noninteractive="${EM2_NONINTERACTIVE:-0}"

# ---------------------------------------------------------------- messages

lang="${EM2_LANG:-}"
if [ -z "$lang" ]; then
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
        ru*) lang="ru" ;;
        *) lang="en" ;;
    esac
fi

if [ -t 1 ]; then
    C_OK=$'\e[32m' C_WARN=$'\e[33m' C_ERR=$'\e[31m' C_HEAD=$'\e[36m' C_OFF=$'\e[0m'
else
    C_OK="" C_WARN="" C_ERR="" C_HEAD="" C_OFF=""
fi

# t RU EN — pick the line for the current language
t() { if [ "$lang" = "ru" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
ok()   { printf '%s[+]%s %s\n' "$C_OK" "$C_OFF" "$(t "$1" "$2")"; }
info() { printf '[*] %s\n' "$(t "$1" "$2")"; }
warn() { printf '%s[!]%s %s\n' "$C_WARN" "$C_OFF" "$(t "$1" "$2")" >&2; }
die()  { printf '%s[-]%s %s\n' "$C_ERR" "$C_OFF" "$(t "$1" "$2")" >&2; exit 1; }
rule() { printf '%s%s%s\n' "$C_HEAD" "============================================================" "$C_OFF"; }

usage() {
    sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

# ---------------------------------------------------------------- arguments

while [ $# -gt 0 ]; do
    case "$1" in
        --restore|--uninstall) action="restore" ;;
        --status) action="status" ;;
        --game-dir) [ $# -ge 2 ] || die "Не указана папка для --game-dir" "--game-dir needs a folder"; game_dir="$2"; shift ;;
        --game-dir=*) game_dir="${1#*=}" ;;
        --resolution) [ $# -ge 2 ] || die "Не указано значение для --resolution" "--resolution needs a value"; resolution="$2"; shift ;;
        --resolution=*) resolution="${1#*=}" ;;
        -y|--yes|--non-interactive) noninteractive=1 ;;
        -h|--help) usage; exit 0 ;;
        -V|--version) echo "$VERSION"; exit 0 ;;
        *)
            if [ -d "$1" ] && [ -z "$game_dir" ]; then
                game_dir="$1"
            else
                die "Неизвестный параметр: $1 (см. --help)" "Unknown option: $1 (see --help)"
            fi
            ;;
    esac
    shift
done

case "$resolution" in
    auto|off|[0-9]*x[0-9]*) ;;
    *) die "--resolution: нужно auto, off или ШИРИНАxВЫСОТА, например 1280x800" "--resolution: use auto, off or WIDTHxHEIGHT, e.g. 1280x800" ;;
esac

interactive() { [ "$noninteractive" != "1" ] && [ -t 0 ]; }

# ---------------------------------------------------------------- helpers

sha256() { sha256sum "$1" | cut -d' ' -f1; }
is_patched() { [ -f "$1" ] && [ "$(sha256 "$1")" = "$PATCHED_SHA256" ]; }

is_steam_deck() {
    local dmi="${EM2_DMI_DIR:-/sys/devices/virtual/dmi/id}" vendor="" product=""
    [ -r "$dmi/board_vendor" ] && vendor="$(cat "$dmi/board_vendor")"
    [ -r "$dmi/product_name" ] && product="$(cat "$dmi/product_name")"
    [ "$vendor" = "Valve" ] || [ "$product" = "Jupiter" ] || [ "$product" = "Galileo" ]
}

game_running() {
    command -v pgrep >/dev/null 2>&1 && pgrep -x "$EXE" >/dev/null 2>&1
}

steam_roots() {
    printf '%s\n' \
        "$HOME/.local/share/Steam" \
        "$HOME/.steam/steam" \
        "$HOME/.steam/root" \
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" \
        "$HOME/.var/app/com.valvesoftware.Steam/.steam/steam"
}

# Every Steam library folder: Steam roots, libraryfolders.vdf entries, SD cards and external drives.
steam_libraries() {
    local root vdf line path
    while IFS= read -r root; do
        [ -d "$root/steamapps" ] || continue
        printf '%s\n' "$root"
        for vdf in "$root/steamapps/libraryfolders.vdf" "$root/config/libraryfolders.vdf"; do
            [ -f "$vdf" ] || continue
            while IFS= read -r line; do
                if [[ "$line" =~ \"path\"[[:space:]]+\"([^\"]+)\" ]]; then
                    path="${BASH_REMATCH[1]//\\\\/\\}"
                    printf '%s\n' "$path"
                fi
            done < "$vdf"
        done
    done < <(steam_roots)
    for path in /run/media/*/* /run/media/* /media/*/* /mnt/*; do
        [ -d "$path/steamapps" ] && printf '%s\n' "$path"
    done
    return 0
}

find_game_dir() {
    local lib dir
    for dir in "$SCRIPT_DIR" "$(dirname "$SCRIPT_DIR")"; do
        if [ -f "$dir/$EXE" ] && [ -f "$dir/$CONFIG" ]; then printf '%s\n' "$dir"; return 0; fi
    done
    while IFS= read -r lib; do
        dir="$lib/steamapps/common/$GAME_NAME"
        if [ -f "$dir/$EXE" ]; then printf '%s\n' "$dir"; return 0; fi
    done < <(steam_libraries)
    return 1
}

ask_game_dir() {
    local selected=""
    local title
    title="$(t "Выберите папку с игрой $GAME_NAME (где лежит $EXE)" "Select the $GAME_NAME folder (the one with $EXE)")"
    if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        if command -v kdialog >/dev/null 2>&1; then
            selected="$(kdialog --title "$title" --getexistingdirectory "$HOME" 2>/dev/null || true)"
        elif command -v zenity >/dev/null 2>&1; then
            selected="$(zenity --file-selection --directory --title="$title" 2>/dev/null || true)"
        fi
    fi
    if [ -z "$selected" ] && interactive; then
        read -r -p "$(t "Путь к папке игры: " "Game folder: ")" selected
    fi
    printf '%s' "$selected"
}

payload_exe() {
    local p
    for p in "$SCRIPT_DIR/release/$EXE" "$SCRIPT_DIR/../release/$EXE" "$SCRIPT_DIR/$EXE"; do
        if [ -f "$p" ] && [ "$p" != "$game_dir/$EXE" ]; then printf '%s\n' "$p"; return 0; fi
    done
    return 1
}

# Rewrites ConfigFiles.ini: 60 FPS limit, no VSync wait, [DefaultAbilities_Toss] Height=7.5.
# Keeps the file's line endings and leaves every other line untouched.
patch_config() {
    local file="$1" tmp crlf=0
    if LC_ALL=C grep -q $'\r$' "$file"; then crlf=1; fi
    tmp="$(mktemp "$file.XXXXXX")"
    LC_ALL=C awk -v crlf="$crlf" '
        function out(s) { printf "%s%s", s, (crlf ? "\r\n" : "\n") }
        { sub(/\r$/, "") }
        /^[ \t]*\[/ {
            insec = ($0 ~ /^[ \t]*\[DefaultAbilities_Toss\][ \t]*$/)
            out($0)
            if (insec) { out("Height=7.5"); seen = 1 }
            next
        }
        insec && /^[ \t]*Height[ \t]*=/ { next }
        /^[ \t]*LockedFrameRate[ \t]*=/    { out("LockedFrameRate=60.0"); next }
        /^[ \t]*LockedFrameRatePAL[ \t]*=/ { out("LockedFrameRatePAL=60.0"); next }
        tolower($0) ~ /^[ \t]*waitforvsync[ \t]*=/ { out("WaitForVSync=false"); next }
        { out($0) }
        END { if (!seen) { out(""); out("[DefaultAbilities_Toss]"); out("Height=7.5") } }
    ' "$file" > "$tmp"
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

config_ok() {
    local file="$1"
    LC_ALL=C grep -q '^LockedFrameRate=60\.0' "$file" &&
        LC_ALL=C grep -q '^\[DefaultAbilities_Toss\]' "$file" &&
        LC_ALL=C grep -q '^Height=7\.5' "$file"
}

# Folders that may hold the game's AppSettings.ini inside the Proton prefix.
appsettings_dirs() {
    local root
    printf '%s\n' "$(dirname "$(dirname "$game_dir")")/compatdata/$APP_ID/$APPSETTINGS_REL"
    while IFS= read -r root; do
        printf '%s\n' "$root/steamapps/compatdata/$APP_ID/$APPSETTINGS_REL"
    done < <(steam_roots)
}

find_appsettings_dir() {
    local dir
    while IFS= read -r dir; do
        if [ -d "$dir" ]; then printf '%s\n' "$dir"; return 0; fi
    done < <(appsettings_dirs)
    return 1
}

# set_ini_value FILE KEY VALUE — set KEY in [Renderer] (or anywhere it already is), keeping CRLF/LF.
set_ini_value() {
    local file="$1" key="$2" value="$3" eol=""
    if LC_ALL=C grep -q $'\r$' "$file"; then eol=$'\r'; fi
    if LC_ALL=C grep -q "^$key=" "$file"; then
        LC_ALL=C sed -i -E "s/^$key=[^\r]*/$key=$value/" "$file"
    elif LC_ALL=C grep -q '^\[Renderer\]' "$file"; then
        LC_ALL=C sed -i -E "s/^\[Renderer\]\r?$/&\n$key=$value$eol/" "$file"
    else
        printf '%s\n[Renderer]%s\n%s=%s%s\n' "$eol" "$eol" "$key" "$value" "$eol" >> "$file"
    fi
}

apply_resolution() {
    local width height dir ini
    if [ "$resolution" = "off" ]; then return 0; fi
    if [ "$resolution" = "auto" ]; then
        is_steam_deck || return 0
        resolution="1280x800"
    fi
    width="${resolution%x*}"
    height="${resolution#*x}"

    if ! dir="$(find_appsettings_dir)"; then
        warn "Папка настроек игры в Proton ещё не создана — разрешение не задано. Запустите игру один раз и повторите установку." \
             "The game's Proton settings folder does not exist yet, resolution not set. Launch the game once and run the installer again."
        return 0
    fi
    ini="$dir/AppSettings.ini"
    if [ -f "$ini" ]; then
        [ -f "$ini.bak" ] || [ -f "$dir/$CREATED_MARK" ] || cp -p "$ini" "$ini.bak"
        set_ini_value "$ini" WindowWidth "$width"
        set_ini_value "$ini" WindowHeight "$height"
        set_ini_value "$ini" WindowDisplayMode 2
        set_ini_value "$ini" VSync 0
    else
        printf '[Renderer]\nWindowWidth=%s\nWindowHeight=%s\nWindowDisplayMode=2\nVSync=0\n' "$width" "$height" > "$ini"
        : > "$dir/$CREATED_MARK"
    fi
    ok "Разрешение игры: ${width}x${height}, полноэкранный режим (AppSettings.ini)" \
       "Game resolution: ${width}x${height}, fullscreen (AppSettings.ini)"
}

restore_resolution() {
    local dir ini
    dir="$(find_appsettings_dir)" || return 0
    ini="$dir/AppSettings.ini"
    if [ -f "$ini.bak" ]; then
        mv -f "$ini.bak" "$ini"
        ok "Восстановлен AppSettings.ini" "Restored AppSettings.ini"
    elif [ -f "$dir/$CREATED_MARK" ]; then
        rm -f "$ini" "$dir/$CREATED_MARK"
        ok "Удалён AppSettings.ini, созданный установщиком" "Removed the AppSettings.ini created by the installer"
    fi
}

# ---------------------------------------------------------------- actions

do_install() {
    local exe="$game_dir/$EXE" cfg="$game_dir/$CONFIG" payload
    payload="$(payload_exe)" || die "Не найден файл release/$EXE рядом с установщиком. Распакуйте архив целиком." \
                                   "release/$EXE was not found next to the installer. Extract the whole archive."
    [ "$(sha256 "$payload")" = "$PATCHED_SHA256" ] ||
        die "Файл $payload повреждён (контрольная сумма не совпала). Скачайте архив заново." \
            "$payload is damaged (checksum mismatch). Download the archive again."
    [ -f "$cfg" ] || die "В папке игры нет $CONFIG. Проверьте файлы игры в Steam." \
                         "$CONFIG is missing from the game folder. Verify the game files in Steam."

    # DEM2.exe: keep one backup of the original; refresh it if Steam has replaced the exe since.
    if is_patched "$exe"; then
        ok "$EXE уже пропатчен (60 FPS)" "$EXE is already patched (60 FPS)"
        [ -f "$exe.bak" ] || warn "Резервной копии оригинального $EXE нет — для отката используйте «Проверить целостность файлов» в Steam." \
                                  "There is no backup of the original $EXE; to undo, use Steam's \"Verify integrity of game files\"."
    else
        if [ -f "$exe.bak" ] && ! cmp -s "$exe" "$exe.bak"; then
            info "Steam обновил $EXE — обновляю резервную копию" "Steam has replaced $EXE, refreshing the backup"
        fi
        cp -p "$exe" "$exe.bak"
        ok "Резервная копия: $EXE.bak" "Backup: $EXE.bak"
        cp "$payload" "$exe"
        is_patched "$exe" || die "Не удалось записать $EXE" "Could not write $EXE"
        ok "Установлен $EXE с лимитом 60 FPS" "Installed the 60 FPS $EXE"
    fi

    # ConfigFiles.ini
    if [ ! -f "$cfg.bak" ]; then
        cp -p "$cfg" "$cfg.bak"
        ok "Резервная копия: $CONFIG.bak" "Backup: $CONFIG.bak"
    fi
    patch_config "$cfg"
    config_ok "$cfg" || die "Не удалось изменить $CONFIG" "Could not update $CONFIG"
    ok "$CONFIG: LockedFrameRate=60.0, WaitForVSync=false, [DefaultAbilities_Toss] Height=7.5" \
       "$CONFIG: LockedFrameRate=60.0, WaitForVSync=false, [DefaultAbilities_Toss] Height=7.5"

    apply_resolution

    echo
    rule
    ok "Готово! Запускайте игру через Steam как обычно." "Done! Launch the game from Steam as usual."
    if is_steam_deck; then
        info "Можно вернуться в игровой режим: значок «Вернуться в игровой режим» на рабочем столе." \
             "You can go back to Gaming Mode: the \"Return to Gaming Mode\" icon on the desktop."
    fi
    info "Откат к 30 FPS: restore.sh" "Back to 30 FPS: restore.sh"
    rule
}

do_restore() {
    local name restored=0
    for name in "$EXE" "$CONFIG"; do
        if [ -f "$game_dir/$name.bak" ]; then
            mv -f "$game_dir/$name.bak" "$game_dir/$name"
            ok "Восстановлен $name" "Restored $name"
            restored=1
        fi
    done
    restore_resolution
    if [ "$restored" = 0 ]; then
        warn "Резервных копий нет — восстанавливать нечего. Если игра не запускается, выберите в Steam: Свойства → Установленные файлы → Проверить целостность файлов." \
             "No backups found, nothing to restore. If the game does not start, use Steam: Properties → Installed Files → Verify integrity of game files."
        return 0
    fi
    rule
    ok "Оригинальные файлы возвращены (30 FPS)." "Original files are back (30 FPS)."
    rule
}

do_status() {
    local exe="$game_dir/$EXE" cfg="$game_dir/$CONFIG" dir name
    if is_patched "$exe"; then
        ok "$EXE: пропатчен (60 FPS)" "$EXE: patched (60 FPS)"
    else
        info "$EXE: оригинальный или другой версии" "$EXE: original or a different build"
    fi
    if config_ok "$cfg"; then
        ok "$CONFIG: настройки 60 FPS и фикс подбрасывания на месте" "$CONFIG: 60 FPS settings and toss fix are in place"
    else
        info "$CONFIG: без изменений мода" "$CONFIG: no mod changes"
    fi
    for name in "$EXE" "$CONFIG"; do
        [ -f "$game_dir/$name.bak" ] && info "Резервная копия: $name.bak" "Backup: $name.bak"
    done
    if dir="$(find_appsettings_dir)" && [ -f "$dir/AppSettings.ini" ]; then
        info "AppSettings.ini: $(grep -E '^Window(Width|Height)=' "$dir/AppSettings.ini" | tr -d '\r' | tr '\n' ' ')" \
             "AppSettings.ini: $(grep -E '^Window(Width|Height)=' "$dir/AppSettings.ini" | tr -d '\r' | tr '\n' ' ')"
    fi
    return 0
}

# ---------------------------------------------------------------- main

rule
printf '  Disney Epic Mickey 2 — 60 FPS Fix %s (%s)\n' "$VERSION" "$(t "Steam Deck / Linux" "Steam Deck / Linux")"
rule

if [ -n "$game_dir" ]; then
    [ -f "$game_dir/$EXE" ] || die "В папке «$game_dir» нет $EXE" "$EXE was not found in \"$game_dir\""
elif ! game_dir="$(find_game_dir)"; then
    warn "Игра не найдена в библиотеках Steam автоматически." "The game was not found in your Steam libraries."
    game_dir="$(ask_game_dir)"
    [ -n "$game_dir" ] && [ -f "$game_dir/$EXE" ] ||
        die "$EXE не найден. Укажите папку игры: ./install.sh --game-dir \"/путь/к/$GAME_NAME\"" \
            "$EXE not found. Pass the game folder: ./install.sh --game-dir \"/path/to/$GAME_NAME\""
fi
game_dir="$(cd "$game_dir" && pwd)"
ok "Папка игры: $game_dir" "Game folder: $game_dir"

if [ "$action" != "status" ] && game_running; then
    die "Игра запущена — закройте её и запустите установщик снова." "The game is running. Close it and run the installer again."
fi
[ "$action" = "status" ] || [ -w "$game_dir" ] ||
    die "Нет прав на запись в $game_dir" "No write permission for $game_dir"

case "$action" in
    install) do_install ;;
    restore) do_restore ;;
    status) do_status ;;
esac
