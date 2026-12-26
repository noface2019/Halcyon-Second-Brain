# Uninstall-Helper.ps1 - stops the helper, removes the Startup shortcut and %LOCALAPPDATA%\Halcyon.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*HalcyonHelper.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'HalcyonHelper.lnk') -ErrorAction SilentlyContinue
Remove-Item (Join-Path $env:LOCALAPPDATA 'Halcyon') -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path $PSScriptRoot 'token.local.js') -ErrorAction SilentlyContinue
Write-Host 'Helper removed.'
