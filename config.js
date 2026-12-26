// Hand-edited settings (vault.js is generated from Database1.db; this file is not).

// Runbooks are stored in Database1.db (runbooks + runbook_projects) and emitted into vault.js.
// To append extra ad-hoc runbooks without editing the DB, push onto window.RUNBOOK here:
// Example:
// window.RUNBOOK.push({
//   uid: "R99", kind: "RUNBOOK", shell: "RUNBOOK", links: [1],
//   title: "Custom Checklist", cmd: "1. Step one\n2. Step two", note: "Optional note"
// });
window.RUNBOOK = window.RUNBOOK || [];

// Dock fallback buttons shown while the local PowerShell helper is offline.
// When HalcyonHelper.ps1 is running, the dock comes from $Apps in HalcyonHelper.ps1 + your taskbar pins.
// Keep each `key` matching a key inside $Apps in helper/HalcyonHelper.ps1.
window.DOCK_APPS = [
  { label: "BRAIN DB", key: "braindb" },
  { label: "GITHUB",   key: "github" },
  { label: "CHROME",   key: "chrome" },
  { label: "VS CODE",  key: "vscode" },
  { label: "NOTION",   key: "notion" },
  { label: "DISCORD",  key: "discord" },
  { label: "SPOTIFY",  key: "spotify" },
  { label: "STEAM",    key: "steam" }
];

// Loopback port used by helper/HalcyonHelper.ps1 (must match $Port in HalcyonHelper.ps1).
window.HELPER_PORT = 39251;
