<#
.SYNOPSIS
    Disney Epic Mickey 2: The Power of Two — 60 FPS & Oswald toss fix (Windows installer).

.EXAMPLE
    irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex
    one command, nothing to download by hand (get.ps1 downloads this script and runs it)
.EXAMPLE
    install.bat                                   install, the game folder is found automatically
.EXAMPLE
    restore.bat                                   put the original files back (30 FPS)
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File patcher.ps1 -Status
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File patcher.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Disney Epic Mickey 2" -NonInteractive
#>
[CmdletBinding()]
param(
    [switch]$Restore,
    [switch]$Status,
    [string]$GameDir = $env:EM2_GAME_DIR,
    [switch]$NonInteractive,
    [switch]$Force,
    [string]$Lang = $env:EM2_LANG,
    [switch]$Remote,      # started by get.ps1 (irm | iex): no restore.bat next to the script
    [switch]$Elevated
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$Version       = '1.1.0'
$GameName      = 'Disney Epic Mickey 2'
$ExeName       = 'DEM2.exe'
$ConfigName    = 'ConfigFiles.ini'
# DEM2.exe of the Steam release (SteamStub-protected) and the 60 FPS build made from it
$OriginalSha256 = 'AEB0F4173156378F4E05811B97C2AEA0B3783404A53EE770F43D66D25A80931D'
$PatchedSha256 = '5C476DA678B55B5F2736F57F17AEBA8916DB8F0A56E9698B1A9723F879D8D530'
$ScriptDir     = Split-Path -Parent $MyInvocation.MyCommand.Path
$Repo          = 'Roskud/epic-mickey-2-60fps-unlock'
# Where the 60 FPS DEM2.exe comes from when it is not next to the script (a URL or a local path)
$PayloadUrl    = if ($env:EM2_PAYLOAD_URL) { $env:EM2_PAYLOAD_URL } else { "https://raw.githubusercontent.com/$Repo/main/release/DEM2.exe" }
$OneLiner      = "irm https://raw.githubusercontent.com/$Repo/main/windows/get.ps1 | iex"
$RestoreLiner  = "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/$Repo/main/windows/get.ps1))) -Restore"
$script:TempDir = $null
$Latin1        = [System.Text.Encoding]::GetEncoding(28591)

if ($env:EM2_NONINTERACTIVE -eq '1') { $NonInteractive = $true }
if ($env:EM2_FORCE -eq '1') { $Force = $true }
if (-not $Lang) {
    $Lang = if ((Get-Culture).TwoLetterISOLanguageName -eq 'ru') { 'ru' } else { 'en' }
}

# ------------------------------------------------------------------ messages

function T([string]$Ru, [string]$En) { if ($Lang -eq 'ru') { $Ru } else { $En } }
function Ok([string]$Ru, [string]$En)   { Write-Host "[+] $(T $Ru $En)" -ForegroundColor Green }
function Info([string]$Ru, [string]$En) { Write-Host "[*] $(T $Ru $En)" }
function Warn([string]$Ru, [string]$En) { Write-Host "[!] $(T $Ru $En)" -ForegroundColor Yellow }
function Rule { Write-Host ('=' * 60) -ForegroundColor Cyan }

# Expected failures (shown without a stack trace)
function Fail([string]$Ru, [string]$En) { throw (New-Object System.ApplicationException (T $Ru $En)) }

# ------------------------------------------------------------------ helpers

function Get-Sha256([string]$Path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try { ([System.BitConverter]::ToString($sha.ComputeHash($stream))) -replace '-', '' }
    finally { $stream.Dispose(); $sha.Dispose() }
}

function Test-Patched([string]$Path) {
    (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-Sha256 $Path) -eq $PatchedSha256)
}

function Test-SameFile([string]$A, [string]$B) { (Get-Sha256 $A) -eq (Get-Sha256 $B) }

function Get-SteamLibraries {
    $roots = [System.Collections.Generic.List[string]]::new()
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam') {
        try {
            $item = Get-ItemProperty -Path $key -ErrorAction Stop
            foreach ($name in 'SteamPath', 'InstallPath') {
                if ($item.PSObject.Properties[$name] -and $item.$name) { $roots.Add(($item.$name -replace '/', '\')) }
            }
        } catch {}
    }
    foreach ($base in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
        if ($base) { $roots.Add((Join-Path $base 'Steam')) }
    }

    $libraries = [System.Collections.Generic.List[string]]::new()
    foreach ($root in ($roots | Select-Object -Unique)) {
        $libraries.Add($root)
        foreach ($vdf in (Join-Path $root 'steamapps\libraryfolders.vdf'), (Join-Path $root 'config\libraryfolders.vdf')) {
            if (-not (Test-Path -LiteralPath $vdf)) { continue }
            foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libraries.Add(($m.Groups[1].Value -replace '\\\\', '\'))
            }
        }
    }
    foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
        if ($drive.DriveType -notin 'Fixed', 'Removable' -or -not $drive.IsReady) { continue }
        foreach ($sub in 'SteamLibrary', 'Steam', 'Games\SteamLibrary', 'Games\Steam', 'Program Files (x86)\Steam', 'Program Files\Steam') {
            $libraries.Add((Join-Path $drive.RootDirectory.FullName $sub))
        }
    }
    $libraries | Select-Object -Unique
}

function Find-GameDir {
    foreach ($dir in $ScriptDir, (Split-Path -Parent $ScriptDir)) {
        if ((Test-Path -LiteralPath (Join-Path $dir $ExeName)) -and (Test-Path -LiteralPath (Join-Path $dir $ConfigName))) { return $dir }
    }
    foreach ($lib in Get-SteamLibraries) {
        $dir = Join-Path $lib "steamapps\common\$GameName"
        if (Test-Path -LiteralPath (Join-Path $dir $ExeName)) { return $dir }
    }
    $null
}

function Read-GameDir {
    if ($NonInteractive) { return $null }
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description = T "Выберите папку с игрой $GameName (где лежит $ExeName)" "Select the $GameName folder (the one with $ExeName)"
        $dialog.ShowNewFolderButton = $false
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $dialog.SelectedPath }
    } catch {}
    Read-Host (T 'Путь к папке игры' 'Game folder')
}

function Find-Payload {
    foreach ($p in (Join-Path $ScriptDir "release\$ExeName"), (Join-Path (Split-Path -Parent $ScriptDir) "release\$ExeName"), (Join-Path $ScriptDir $ExeName)) {
        if ((Test-Path -LiteralPath $p -PathType Leaf) -and ((Resolve-Path -LiteralPath $p).Path -ne (Join-Path $GameDir $ExeName))) { return $p }
    }
    $null
}

# Downloads the 60 FPS DEM2.exe into a temporary folder (removed on exit) and returns its path.
function Get-RemotePayload {
    $script:TempDir = Join-Path ([IO.Path]::GetTempPath()) ("em2-60fps-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $script:TempDir | Out-Null
    $target = Join-Path $script:TempDir $ExeName
    Info "Загружаю $ExeName (60 FPS, 17 МБ)..." "Downloading $ExeName (60 FPS, 17 MB)..."
    try {
        if ($PayloadUrl -match '^https?://') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads many times slower in PowerShell 5.1
            Invoke-WebRequest -Uri $PayloadUrl -OutFile $target -UseBasicParsing
        }
        else {
            $source = if ($PayloadUrl -match '^file:') { ([Uri]$PayloadUrl).LocalPath } else { $PayloadUrl }
            Copy-Item -LiteralPath $source -Destination $target
        }
    }
    catch {
        Fail "Не удалось скачать $PayloadUrl. Проверьте интернет или скачайте архив со страницы релизов. ($($_.Exception.Message))" "Could not download $PayloadUrl. Check the connection or download the archive from the releases page. ($($_.Exception.Message))"
    }
    $target
}

# 60 FPS limit, no VSync wait and [DefaultAbilities_Toss] Height=7.5.
# Keeps the file's line endings and every other line as it was.
function Update-ConfigText([string]$Text) {
    $newline = if ($Text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = $Text -split '\r?\n'
    if ($lines.Count -gt 0 -and $lines[-1] -eq '') { $lines = $lines[0..($lines.Count - 2)] }

    $out = [System.Collections.Generic.List[string]]::new()
    $inToss = $false
    $seen = $false
    foreach ($line in $lines) {
        if ($line -match '^\s*\[') {
            $inToss = $line -match '^\s*\[DefaultAbilities_Toss\]\s*$'
            $out.Add($line)
            if ($inToss) { $out.Add('Height=7.5'); $seen = $true }
        }
        elseif ($inToss -and $line -match '^\s*Height\s*=') { }
        elseif ($line -cmatch '^\s*LockedFrameRate\s*=') { $out.Add('LockedFrameRate=60.0') }
        elseif ($line -cmatch '^\s*LockedFrameRatePAL\s*=') { $out.Add('LockedFrameRatePAL=60.0') }
        elseif ($line -match '^\s*WaitForVSync\s*=') { $out.Add('WaitForVSync=false') }
        else { $out.Add($line) }
    }
    if (-not $seen) { $out.Add(''); $out.Add('[DefaultAbilities_Toss]'); $out.Add('Height=7.5') }
    ($out -join $newline) + $newline
}

function Test-ConfigOk([string]$Path) {
    $text = [System.IO.File]::ReadAllText($Path, $Latin1)
    ($text -cmatch '(?m)^LockedFrameRate=60\.0') -and ($text -cmatch '(?m)^\[DefaultAbilities_Toss\]') -and ($text -cmatch '(?m)^Height=7\.5')
}

function Test-GameRunning { [bool](Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($ExeName)) -ErrorAction SilentlyContinue) }

function Test-Writable([string]$Dir) {
    $probe = Join-Path $Dir ".em2-write-test-$PID"
    try { [IO.File]::WriteAllText($probe, ''); Remove-Item -LiteralPath $probe -Force; $true } catch { $false }
}

# ------------------------------------------------------------------ actions

function Install-Fix {
    $exe = Join-Path $GameDir $ExeName
    $cfg = Join-Path $GameDir $ConfigName
    if (-not (Test-Path -LiteralPath $cfg)) {
        Fail "В папке игры нет $ConfigName. Проверьте файлы игры в Steam." "$ConfigName is missing from the game folder. Verify the game files in Steam."
    }

    # The 60 FPS exe is built from one exact Steam build; refuse to replace anything else.
    $exeSha = Get-Sha256 $exe
    if ($exeSha -ne $PatchedSha256 -and $exeSha -ne $OriginalSha256) {
        if ($Force) {
            Warn "$ExeName не совпадает с известной Steam-версией — устанавливаю, потому что указан -Force." "$ExeName is not the known Steam build; installing anyway because of -Force."
        }
        else {
            Fail "$ExeName не совпадает с известной Steam-версией игры (уже изменён другим модом или другая версия). Проверьте целостность файлов в Steam и повторите, или запустите с -Force." "$ExeName is not the known Steam build (changed by another mod, or a different version). Verify the game files in Steam and try again, or run with -Force."
        }
    }

    # The 60 FPS exe: from the archive next to the script, otherwise downloaded (checksum-verified).
    $payload = Find-Payload
    if (-not $payload) { $payload = Get-RemotePayload }
    if ((Get-Sha256 $payload) -ne $PatchedSha256) {
        Fail "Файл $ExeName с 60 FPS повреждён (контрольная сумма не совпала). Запустите установку ещё раз." "The 60 FPS $ExeName is damaged (checksum mismatch). Run the installer again."
    }

    if (Test-Patched $exe) {
        Ok "$ExeName уже пропатчен (60 FPS)" "$ExeName is already patched (60 FPS)"
        if (-not (Test-Path -LiteralPath "$exe.bak")) {
            Warn "Резервной копии оригинального $ExeName нет — для отката используйте «Проверить целостность файлов» в Steam." "There is no backup of the original $ExeName; to undo, use Steam's ""Verify integrity of game files""."
        }
    }
    else {
        if ((Test-Path -LiteralPath "$exe.bak") -and -not (Test-SameFile $exe "$exe.bak")) {
            Info "Steam обновил $ExeName — обновляю резервную копию" "Steam has replaced $ExeName, refreshing the backup"
        }
        Copy-Item -LiteralPath $exe -Destination "$exe.bak" -Force
        Ok "Резервная копия: $ExeName.bak" "Backup: $ExeName.bak"
        Copy-Item -LiteralPath $payload -Destination $exe -Force
        if (-not (Test-Patched $exe)) { Fail "Не удалось записать $ExeName" "Could not write $ExeName" }
        Ok "Установлен $ExeName с лимитом 60 FPS" "Installed the 60 FPS $ExeName"
    }

    if (-not (Test-Path -LiteralPath "$cfg.bak")) {
        Copy-Item -LiteralPath $cfg -Destination "$cfg.bak"
        Ok "Резервная копия: $ConfigName.bak" "Backup: $ConfigName.bak"
    }
    $text = [System.IO.File]::ReadAllText($cfg, $Latin1)
    [System.IO.File]::WriteAllText($cfg, (Update-ConfigText $text), $Latin1)
    if (-not (Test-ConfigOk $cfg)) { Fail "Не удалось изменить $ConfigName" "Could not update $ConfigName" }
    Ok "${ConfigName}: LockedFrameRate=60.0, WaitForVSync=false, [DefaultAbilities_Toss] Height=7.5" "${ConfigName}: LockedFrameRate=60.0, WaitForVSync=false, [DefaultAbilities_Toss] Height=7.5"

    Write-Host ''
    Rule
    Ok 'Готово! Запускайте игру через Steam как обычно.' 'Done! Launch the game from Steam as usual.'
    if ($Remote -or -not (Test-Path -LiteralPath (Join-Path $ScriptDir 'restore.bat'))) {
        Info "Откат к 30 FPS: $RestoreLiner" "Back to 30 FPS: $RestoreLiner"
    }
    else {
        Info 'Откат к 30 FPS: restore.bat' 'Back to 30 FPS: restore.bat'
    }
    Rule
}

function Restore-Fix {
    $restored = $false
    foreach ($name in $ExeName, $ConfigName) {
        $target = Join-Path $GameDir $name
        if (Test-Path -LiteralPath "$target.bak") {
            Move-Item -LiteralPath "$target.bak" -Destination $target -Force
            Ok "Восстановлен $name" "Restored $name"
            $restored = $true
        }
    }
    if (-not $restored) {
        Warn 'Резервных копий нет — восстанавливать нечего. Если игра не запускается, выберите в Steam: Свойства → Установленные файлы → Проверить целостность файлов.' 'No backups found, nothing to restore. If the game does not start, use Steam: Properties → Installed Files → Verify integrity of game files.'
        return
    }
    Rule
    Ok 'Оригинальные файлы возвращены (30 FPS).' 'Original files are back (30 FPS).'
    Rule
}

function Show-Status {
    $exe = Join-Path $GameDir $ExeName
    $cfg = Join-Path $GameDir $ConfigName
    switch (Get-Sha256 $exe) {
        $PatchedSha256  { Ok "${ExeName}: пропатчен (60 FPS)" "${ExeName}: patched (60 FPS)" }
        $OriginalSha256 { Info "${ExeName}: оригинальный из Steam (30 FPS)" "${ExeName}: original Steam build (30 FPS)" }
        default         { Warn "${ExeName}: неизвестная версия" "${ExeName}: unknown build" }
    }
    if ((Test-Path -LiteralPath $cfg) -and (Test-ConfigOk $cfg)) { Ok "${ConfigName}: настройки 60 FPS и фикс подбрасывания на месте" "${ConfigName}: 60 FPS settings and toss fix are in place" }
    else { Info "${ConfigName}: без изменений мода" "${ConfigName}: no mod changes" }
    foreach ($name in $ExeName, $ConfigName) {
        if (Test-Path -LiteralPath (Join-Path $GameDir "$name.bak")) { Info "Резервная копия: $name.bak" "Backup: $name.bak" }
    }
}

# ------------------------------------------------------------------ main

$exitCode = 0
try {
    Rule
    Write-Host "  Disney Epic Mickey 2 — 60 FPS Fix $Version (Windows)" -ForegroundColor Cyan
    Rule

    if ($GameDir) {
        if (-not (Test-Path -LiteralPath (Join-Path $GameDir $ExeName))) { Fail "В папке «$GameDir» нет $ExeName" "$ExeName was not found in ""$GameDir""" }
    }
    else {
        $GameDir = Find-GameDir
        if (-not $GameDir) {
            Warn 'Игра не найдена в библиотеках Steam автоматически.' 'The game was not found in your Steam libraries.'
            $GameDir = Read-GameDir
            if (-not $GameDir -or -not (Test-Path -LiteralPath (Join-Path $GameDir $ExeName))) {
                Fail "$ExeName не найден. Укажите папку игры: patcher.ps1 -GameDir ""C:\путь\к\$GameName""" "$ExeName not found. Pass the game folder: patcher.ps1 -GameDir ""C:\path\to\$GameName"""
            }
        }
    }
    $GameDir = (Resolve-Path -LiteralPath $GameDir).Path
    Ok "Папка игры: $GameDir" "Game folder: $GameDir"

    if (-not $Status) {
        if (Test-GameRunning) { Fail 'Игра запущена — закройте её и запустите установщик снова.' 'The game is running. Close it and run the installer again.' }

        if (-not (Test-Writable $GameDir)) {
            if ($Elevated -or $NonInteractive) { Fail "Нет прав на запись в $GameDir" "No write permission for $GameDir" }
            Info 'Папка игры защищена — запрашиваю права администратора...' 'The game folder is protected, asking for administrator rights...'
            $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$($MyInvocation.MyCommand.Path)`"", '-GameDir', "`"$GameDir`"", '-Lang', $Lang, '-Elevated')
            if ($Restore) { $argList += '-Restore' }
            if ($Force) { $argList += '-Force' }
            if ($Remote) { $argList += '-Remote' }
            $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs -Wait -PassThru
            exit $proc.ExitCode
        }
    }

    if ($Status) { Show-Status }
    elseif ($Restore) { Restore-Fix }
    else { Install-Fix }
}
catch [System.ApplicationException] {
    Write-Host "[-] $($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 1
}
catch {
    Write-Host "[-] $(T 'Ошибка' 'Error'): $($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 2
}
finally {
    if ($script:TempDir) { Remove-Item -LiteralPath $script:TempDir -Recurse -Force -ErrorAction SilentlyContinue }
}

if ($Elevated) { Read-Host (T 'Нажмите Enter для выхода' 'Press Enter to exit') | Out-Null }
exit $exitCode
