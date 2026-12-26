# HalcyonHelper.ps1 - tiny local bridge so the wallpaper can launch dock apps and control music.
#
# Safety design:
#  - Listens ONLY on the loopback interface (127.0.0.1). Other machines can't reach it at all.
#  - Every request must carry a random 64-char token that only the wallpaper and this script know.
#  - Rejects any Host header other than localhost/127.0.0.1 (blocks DNS-rebinding tricks).
#  - No "run this command" endpoint. It can only: press 3 media keys, mute/unmute the apps
#    listed in $MuteApps, and open the fixed entries in $Apps below or existing taskbar pins.
#    Nothing from the request is ever executed or used as a path.

$ErrorActionPreference = 'Stop'
$Port     = 39251
$DataDir  = Join-Path $env:LOCALAPPDATA 'Halcyon'
$Token    = (Get-Content (Join-Path $DataDir 'token.txt') -Raw).Trim()

# Process names whose audio the MUTE button toggles (no .exe). Add e.g. 'chrome' or 'msedge'
# if you play music in a browser (that mutes the whole browser, though).
$MuteApps = @('Spotify')

# Default path to your SQLite Second Brain database (used by the BRAIN DB button).
$DefaultVaultDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'DB_Vault'
$DefaultDbFile   = Join-Path $DefaultVaultDir 'Database1.db'
$DefaultSqbFile  = Join-Path $DefaultVaultDir 'Database1.sqbpro'
$DbTarget = if (Test-Path -LiteralPath $DefaultSqbFile) { $DefaultSqbFile } elseif (Test-Path -LiteralPath $DefaultDbFile) { $DefaultDbFile } else { $null }

# Fixed dock buttons, in order: key -> label + candidates (first existing exe path, or any URI, wins).
# 'match' = words that identify the same app among your taskbar pins, so it isn't shown twice.
# To add your own web link or app:
#   portfolio = @{ label='PORTFOLIO'; targets=@('https://example.com') }
$Apps = [ordered]@{
  braindb = @{
    label   = 'BRAIN DB'
    targets = @("$env:ProgramFiles\DB Browser for SQLite\DB Browser for SQLite.exe", "${env:ProgramFiles(x86)}\DB Browser for SQLite\DB Browser for SQLite.exe")
    args    = if ($DbTarget) { "`"$DbTarget`"" } else { $null }
    cwd     = if (Test-Path -LiteralPath $DefaultVaultDir) { $DefaultVaultDir } else { $null }
  }
  github  = @{ label='GITHUB';  targets=@('https://github.com') }
  chrome  = @{ label='CHROME';  targets=@("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"); match=@('chrome') }
  vscode  = @{ label='VS CODE'; targets=@("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe", 'vscode://'); match=@('visualstudiocode','vscode') }
  notion  = @{ label='NOTION';  targets=@("$env:LOCALAPPDATA\Programs\Notion\Notion.exe", 'notion://'); match=@('notion') }
  discord = @{ label='DISCORD'; targets=@('discord://'); match=@('discord') }
  spotify = @{ label='SPOTIFY'; targets=@("$env:APPDATA\Spotify\Spotify.exe", 'spotify:'); match=@('spotify') }
  steam   = @{ label='STEAM';   targets=@('steam://open/main'); match=@('steam') }
}

# Taskbar pins are read live from this folder, so pinning/unpinning updates the dock on its own.
# Only shortcuts that sit in this exact folder can ever be launched.
$PinDir = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
function Get-Slug([string]$s) { ($s.ToLower() -replace '[^a-z0-9]', '') }
function Get-Pins {
  $taken = @($Apps.Values | ForEach-Object { $_.match } | Where-Object { $_ })
  $out = @()
  if (Test-Path -LiteralPath $PinDir) {
    foreach ($f in Get-ChildItem -LiteralPath $PinDir -Filter *.lnk -File) {
      $slug = Get-Slug $f.BaseName
      if (-not $slug -or $Apps.Contains($slug)) { continue }
      if ($taken | Where-Object { $slug.Contains($_) }) { continue }
      $out += [pscustomobject]@{ key = "pin$slug"; label = $f.BaseName.ToUpper(); path = $f.FullName }
    }
  }
  return $out
}
function ConvertTo-JsonStr([string]$s) { '"' + ($s -replace '\\','\\' -replace '"','\"') + '"' }

# --- single instance ---
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\HalcyonHelper', [ref]$created)
if (-not $created) { exit }

# --- Win32 media keys + Windows Core Audio (WASAPI) per-app mute control ---
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class HalcyonKeys {
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  public static void Press(byte vk) { keybd_event(vk, 0, 1, UIntPtr.Zero); keybd_event(vk, 0, 3, UIntPtr.Zero); }
}

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCom {}

[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDeviceEnumerator {
  int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
  int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice device);
}
[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDevice {
  int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
}
[ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAudioSessionManager2 {
  int GetAudioSessionControl(IntPtr guid, int flags, out IntPtr ctl);
  int GetSimpleAudioVolume(IntPtr guid, int flags, out IntPtr vol);
  int GetSessionEnumerator(out IAudioSessionEnumerator e);
}
[ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAudioSessionEnumerator {
  int GetCount(out int count);
  int GetSession(int index, out IAudioSessionControl2 session);
}
[ComImport, Guid("bfb7ff88-7239-4fc9-8fa2-07c950be9c6d"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAudioSessionControl2 {
  int GetState(out int s); int GetDisplayName(out IntPtr n); int SetDisplayName(IntPtr n, IntPtr g);
  int GetIconPath(out IntPtr p); int SetIconPath(IntPtr p, IntPtr g); int GetGroupingParam(out Guid g);
  int SetGroupingParam(IntPtr g, IntPtr c); int RegisterAudioSessionNotification(IntPtr n);
  int UnregisterAudioSessionNotification(IntPtr n); int GetSessionIdentifier(out IntPtr id);
  int GetSessionInstanceIdentifier(out IntPtr id); int GetProcessId(out uint pid);
}
[ComImport, Guid("87CE5498-68D6-44E5-9215-6DA47EF883D8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface ISimpleAudioVolume {
  int SetMasterVolume(float level, ref Guid ctx); int GetMasterVolume(out float level);
  int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid ctx);
  int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
}

public static class HalcyonAudio {
  // mode: 0 = read state, 1 = toggle. Returns -1 none found, 0 unmuted, 1 muted.
  public static int Mute(string[] names, int mode) {
    var en = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCom());
    IMMDevice dev; en.GetDefaultAudioEndpoint(0, 1, out dev);
    Guid iid = typeof(IAudioSessionManager2).GUID; object o;
    dev.Activate(ref iid, 23, IntPtr.Zero, out o);
    IAudioSessionEnumerator se; ((IAudioSessionManager2)o).GetSessionEnumerator(out se);
    int n; se.GetCount(out n);
    var hits = new System.Collections.Generic.List<ISimpleAudioVolume>();
    bool anyUnmuted = false;
    for (int i = 0; i < n; i++) {
      IAudioSessionControl2 s; se.GetSession(i, out s); uint pid; s.GetProcessId(out pid);
      if (pid == 0) continue;
      string pname;
      try { pname = System.Diagnostics.Process.GetProcessById((int)pid).ProcessName; } catch { continue; }
      foreach (var want in names) {
        if (string.Equals(pname, want, StringComparison.OrdinalIgnoreCase)) {
          var v = (ISimpleAudioVolume)s; bool m; v.GetMute(out m);
          if (!m) anyUnmuted = true; hits.Add(v); break;
        }
      }
    }
    if (hits.Count == 0) return -1;
    if (mode == 0) return anyUnmuted ? 0 : 1;
    Guid ctx = Guid.Empty;
    foreach (var v in hits) v.SetMute(anyUnmuted, ref ctx);
    return anyUnmuted ? 1 : 0;
  }
}
'@

function Send-Reply($stream, [int]$code, [string]$json) {
  $body = [Text.Encoding]::UTF8.GetBytes($json)
  $status = @{200='OK';204='No Content';400='Bad Request';403='Forbidden';404='Not Found'}[$code]
  $head = "HTTP/1.1 $code $status`r`nContent-Type: application/json`r`nContent-Length: $($body.Length)`r`n" +
          "Access-Control-Allow-Origin: *`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
  $h = [Text.Encoding]::ASCII.GetBytes($head)
  $stream.Write($h, 0, $h.Length); if ($body.Length) { $stream.Write($body, 0, $body.Length) }
}

function Same-Token([string]$a, [string]$b) {   # constant-time compare
  if ($null -eq $a -or $a.Length -ne $b.Length) { return $false }
  $d = 0; for ($i = 0; $i -lt $a.Length; $i++) { $d = $d -bor ([int]$a[$i] -bxor [int]$b[$i]) }
  return $d -eq 0
}

# --- HTTP route dispatcher (only allowlisted endpoints; no arbitrary command execution) ---
function Handle([string]$path) {
  switch -Regex ($path) {
    '^/ping$'        { return '{"ok":true}' }
    '^/media/play$'  { [HalcyonKeys]::Press(0xB3); return '{"ok":true}' }
    '^/media/next$'  { [HalcyonKeys]::Press(0xB0); return '{"ok":true}' }
    '^/media/prev$'  { [HalcyonKeys]::Press(0xB1); return '{"ok":true}' }
    '^/mute/(toggle|state)$' {
      $r = [HalcyonAudio]::Mute([string[]]$MuteApps, $(if ($Matches[1] -eq 'toggle') { 1 } else { 0 }))
      $m = if ($r -lt 0) { 'null' } elseif ($r -eq 1) { 'true' } else { 'false' }
      return "{`"ok`":true,`"muted`":$m}"
    }
    '^/apps$' {
      $list = @($Apps.Keys | ForEach-Object { "{`"key`":$(ConvertTo-JsonStr $_),`"label`":$(ConvertTo-JsonStr $Apps[$_].label)}" })
      $list += @(Get-Pins | ForEach-Object { "{`"key`":$(ConvertTo-JsonStr $_.key),`"label`":$(ConvertTo-JsonStr $_.label),`"pin`":true}" })
      return '{"ok":true,"apps":[' + ($list -join ',') + ']}'
    }
    '^/launch/([a-z0-9]+)$' {
      $key = $Matches[1]
      if ($key.StartsWith('pin')) {
        $p = Get-Pins | Where-Object { $_.key -eq $key } | Select-Object -First 1
        if (-not $p) { return $null }
        Start-Process -FilePath $p.path; return '{"ok":true}'
      }
      if (-not $Apps.Contains($key)) { return $null }
      $app = $Apps[$key]
      foreach ($c in $app.targets) {
        if ($c -match '^[a-z]+:' -and $c -notmatch '^[a-z]:\\') { Start-Process $c; return '{"ok":true}' }
        if (Test-Path -LiteralPath $c) {
          $sp = @{ FilePath = $c }
          if ($app.args) { $sp.ArgumentList = $app.args }
          if ($app.cwd) { $sp.WorkingDirectory = $app.cwd }
          Start-Process @sp; return '{"ok":true}'
        }
      }
      return '{"ok":false,"error":"app not found"}'
    }
  }
  return $null
}

# --- Loopback HTTP server loop (127.0.0.1 only) ---
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
$listener.Start()
while ($true) {
  $client = $listener.AcceptTcpClient()
  try {
    $client.ReceiveTimeout = 2000
    $stream = $client.GetStream()
    $reader = New-Object System.IO.StreamReader($stream, [Text.Encoding]::ASCII, $false, 4096, $true)
    $line = $reader.ReadLine()
    $hostHdr = ''
    for ($i = 0; $i -lt 50; $i++) {
      $h = $reader.ReadLine(); if ([string]::IsNullOrEmpty($h)) { break }
      if ($h -match '^Host:\s*(.+)$') { $hostHdr = $Matches[1].Trim() }
    }
    if ($line -notmatch '^(GET|OPTIONS) (/[^ ?]*)(\?[^ ]*)? HTTP/1\.[01]$') { Send-Reply $stream 400 '{"ok":false}'; continue }
    $method = $Matches[1]; $path = $Matches[2]; $query = $Matches[3]
    if ($hostHdr -notmatch "^(127\.0\.0\.1|localhost):$Port$") { Send-Reply $stream 403 '{"ok":false}'; continue }
    if ($method -eq 'OPTIONS') { Send-Reply $stream 204 ''; continue }
    $t = $null
    if ($query -match '[?&]t=([A-Fa-f0-9]+)(&|$)') { $t = $Matches[1] }
    if (-not (Same-Token $t $Token)) { Send-Reply $stream 403 '{"ok":false}'; continue }
    $out = Handle $path
    if ($null -eq $out) { Send-Reply $stream 404 '{"ok":false}' } else { Send-Reply $stream 200 $out }
  } catch {
  } finally {
    $client.Close()
  }
}
