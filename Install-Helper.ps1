# Install-Helper.ps1 - run once from inside the wallpaper folder (no admin needed).
#   powershell -ExecutionPolicy Bypass -File .\Install-Helper.ps1
# Copies the helper to %LOCALAPPDATA%\Halcyon, makes a fresh secret token, writes token.local.js
# for the wallpaper, adds a hidden Startup shortcut, and starts the helper now.
$ErrorActionPreference = 'Stop'
$DataDir = Join-Path $env:LOCALAPPDATA 'Halcyon'
New-Item -ItemType Directory -Path $DataDir -Force | Out-Null

# Stop any existing HalcyonHelper instance before updating the script in %LOCALAPPDATA%\Halcyon.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*HalcyonHelper.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

Copy-Item (Join-Path $PSScriptRoot 'helper\HalcyonHelper.ps1') $DataDir -Force

# Generate a fresh 64-char random token shared between the helper (token.txt) and wallpaper (token.local.js).
$bytes = New-Object byte[] 32
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$token = -join ($bytes | ForEach-Object { $_.ToString('x2') })
Set-Content -Path (Join-Path $DataDir 'token.txt') -Value $token -NoNewline -Encoding ASCII
Set-Content -Path (Join-Path $PSScriptRoot 'token.local.js') -Value "window.HALCYON_TOKEN = `"$token`";" -Encoding ASCII

# Register a hidden Startup shortcut so the helper starts automatically when you sign in to Windows.
$helper = Join-Path $DataDir 'HalcyonHelper.ps1'
$args_  = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$helper`""
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'HalcyonHelper.lnk'
$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments = $args_; $s.WindowStyle = 7; $s.Description = 'Halcyon wallpaper helper'
$s.Save()

Start-Process -FilePath $s.TargetPath -ArgumentList $args_ -WindowStyle Hidden
Start-Sleep -Seconds 3
try {
  $r = Invoke-RestMethod "http://127.0.0.1:39251/ping?t=$token" -TimeoutSec 3
  Write-Host "Helper running. Reload the wallpaper (or re-apply it) so it picks up token.local.js." -ForegroundColor Green
} catch {
  Write-Host "Helper didn't answer. Run it visibly to see the error:" -ForegroundColor Yellow
  Write-Host "  powershell -ExecutionPolicy Bypass -File `"$helper`""
}
