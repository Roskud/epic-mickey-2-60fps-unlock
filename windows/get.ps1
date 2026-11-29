# Disney Epic Mickey 2: The Power of Two - 60 FPS Fix. One-command install for Windows:
#
#   irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1 | iex
#
# With options (-Restore, -Status, -Force, -GameDir "D:\...\Disney Epic Mickey 2"):
#
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows/get.ps1))) -Restore
#
# This file is only a loader (ASCII, no exit, nothing left behind): it downloads windows/patcher.ps1
# into a temporary folder and runs it as a separate PowerShell process. patcher.ps1 finds the game,
# downloads the 60 FPS DEM2.exe, checks its SHA-256 and asks for administrator rights when needed.
param(
    [switch]$Restore,
    [switch]$Status,
    [switch]$Force,
    [string]$GameDir
)

function Invoke-Em2Installer([string[]]$Arguments) {
    $base = if ($env:EM2_BASE_URL) { $env:EM2_BASE_URL } else { 'https://raw.githubusercontent.com/Roskud/epic-mickey-2-60fps-unlock/main/windows' }
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('em2-60fps-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir | Out-Null
    try {
        $scriptPath = Join-Path $dir 'patcher.ps1'
        if ($base -match '^https?://') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $oldProgress = $ProgressPreference
            $ProgressPreference = 'SilentlyContinue'
            try { Invoke-WebRequest -Uri "$base/patcher.ps1" -OutFile $scriptPath -UseBasicParsing -ErrorAction Stop }
            finally { $ProgressPreference = $oldProgress }
        }
        else {
            Copy-Item -LiteralPath (Join-Path $base 'patcher.ps1') -Destination $scriptPath -ErrorAction Stop
        }

        # Run with the same PowerShell (5.1 or 7) as a separate process, so its "exit" cannot close this window.
        $shell = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        if ([IO.Path]::GetFileNameWithoutExtension($shell) -notin 'powershell', 'pwsh') { $shell = 'powershell.exe' }
        & $shell -NoProfile -ExecutionPolicy Bypass -File $scriptPath -Remote @Arguments
    }
    catch {
        Write-Host "[-] Disney Epic Mickey 2 - 60 FPS Fix: $($_.Exception.Message)" -ForegroundColor Red
    }
    finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

$em2Arguments = @()
if ($Restore) { $em2Arguments += '-Restore' }
if ($Status) { $em2Arguments += '-Status' }
if ($Force) { $em2Arguments += '-Force' }
if ($GameDir) { $em2Arguments += @('-GameDir', $GameDir) }
Invoke-Em2Installer $em2Arguments
