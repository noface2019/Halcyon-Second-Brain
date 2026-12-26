# Halcyon Lab Terminal // Second Brain

An interactive **3D neural command-vault desktop wallpaper & HUD** powered by **HTML5 Canvas**, **SQLite**, **Python**, and an optional **Windows PowerShell loopback bridge** for launching apps and controlling media.

**[Live Browser Demo](https://noface2019.github.io/Halcyon-Second-Brain/)** · **[Quick Start](#quick-start)** · **[SQLite Setup](#setting-up-your-own-second-brain-sqlite--python)**

![Halcyon Second Brain live preview](assets/preview.gif)

<details>
<summary>Full-resolution desktop screenshot</summary>

![Halcyon Second Brain full desktop HUD](assets/preview.png)

</details>

> Saw this on TikTok? Everything you need to run it—either as an interactive **Wallpaper Engine** background or directly in your **browser**—is in this repo, preloaded with a starter Second Brain dataset so it works immediately.

---

## Features

- **3D Interactive Second Brain Graph**
  - Force-directed 3D node web connecting **Projects** (green), **Commands** (violet), **Lessons Learned** (pink), and **Runbooks** (cyan).
  - Drag to orbit, scroll to zoom, hover nodes to lock rotation and inspect relationships, or click any node to jump straight to its command card.
  - **3 HUD Modes:** `WORKSPACE` (split HUD + brain), `ARCHIVE` (expanded 3D card wheel), and `BRAIN` (full-screen neural web).
- **3D Card-Wheel Archive**
  - Filter by `ALL`, `COMMANDS`, `PROJECTS`, `LESSONS`, `RUNBOOK`, shell type, or `★` favorites.
  - Click any card to view full commands, root causes/fixes, linked steps, tags, and one-click **COPY**.
- **Productivity & Audio HUD**
  - Live clock & greeting, daily checkable tasks, target event countdown, and a **Focus (Pomodoro) timer**.
  - **Audio reactivity** (Brain Pulse or Spectrum Ring) + Now Playing track/artwork via Wallpaper Engine.
  - **Nocturne Violet (Dark)**, **Light**, and **Auto (7am–7pm)** themes, plus film grain, chromatic aberration, vignette, and subtle mouse-tilt parallax.
- **Optional Windows Dock & Media Bridge (`HalcyonHelper.ps1`)**
  - Launch apps from the bottom dock (plus your pinned Windows taskbar shortcuts automatically).
  - Play/Pause, Next, Previous, and targeted **app mute** (e.g. mute only `Spotify` without muting your whole PC).

---

## Architecture (Full Stack)

```text
SQLite (Database1.db)
   │
   ▼  python build_vault.py  (Python 3 stdlib only)
vault.js  ──►  index.html + config.js + project.json  (Wallpaper Engine / Browser HUD)
                     ▲
                     │  http://127.0.0.1:39251?t=<64-char-token>  (Optional)
                     ▼
               HalcyonHelper.ps1  (Loopback-only Windows PowerShell bridge)
```

---

## Quick Start

### Option 1: Instant Browser Preview (No Wallpaper Engine Required)

1. Download or clone this repo.
2. Open `index.html` in any modern browser, or serve it locally:
   ```powershell
   python -m http.server 8080
   ```
   Then visit `http://localhost:8080`.

> **Tip:** You can also deploy this repo directly to **GitHub Pages**—`vault.js` is already included with demo data.

### Option 2: Wallpaper Engine (Full Desktop Setup)

1. **Copy into Wallpaper Engine's projects folder** so Wallpaper Engine loads `project.json` (which unlocks all 14 customizable properties like Accent Color, Theme, Login Name, Tasks, Event Countdown, Focus Timer, and Audio Mode):
   ```text
   C:\Program Files (x86)\Steam\steamapps\common\wallpaper_engine\projects\myprojects\halcyon\
   ```
   *(Or in Wallpaper Engine: **Open Wallpaper → Open from File → select `index.html`**).*
2. **Apply the wallpaper** in Wallpaper Engine.
3. *(Optional)* **Enable the Windows Dock & Spotify Mute Helper:**
   Open PowerShell inside your wallpaper folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Install-Helper.ps1
   ```
   Then reload / re-apply the wallpaper in Wallpaper Engine. The top-left status should change to `LNK ●`.

---

## Setting Up Your Own Second Brain (SQLite + Python)

`vault.js` comes pre-populated with a starter dataset. To create and manage your own database:

1. **Initialize your SQLite database** (requires Python 3—no extra packages needed):
   ```powershell
   python init_db.py
   ```
   This creates `Documents\DB_Vault\Database1.db` using `schema.sql` + `seed_demo.sql` and rebuilds `vault.js`.
   - Want an empty database with zero demo rows? Run `python init_db.py --blank`.
   - Want the DB stored inside this folder instead of `Documents\DB_Vault`? Run `python init_db.py --local`.
2. **Edit your brain** using [DB Browser for SQLite](https://sqlitebrowser.org/) (or any SQLite client):
   - `projects` — your projects/topics
   - `commands` — step-by-step commands (`step_num`, `shell`, `command_text`, `notes`)
   - `lessons_learned` — bugs you hit (`symptom`, `root_cause`, `fix_command`)
   - `tags` & `project_tags` — projects sharing 2+ tags automatically connect in the 3D brain
   - `runbooks` & `runbook_projects` — multi-step checklists linked to projects
3. **Rebuild `vault.js`** whenever you update the database:
   ```powershell
   python build_vault.py
   ```
   Then reload/re-apply the wallpaper in Wallpaper Engine.

---

## Customization

- **Wallpaper Engine UI Settings** (`project.json`): Accent color, Dark/Light/Auto theme, Login name, 3 Daily tasks, Event countdown name/date, Focus timer minutes, Music reaction style, Film grain, Chromatic aberration, Vignette, and Mouse tilt.
- **Dock Buttons** (`config.js` + `helper/HalcyonHelper.ps1`):
  - Edit `$Apps` in `helper/HalcyonHelper.ps1` to change what each button launches, and `window.DOCK_APPS` in `config.js` for the offline fallback labels.
  - Edit `$MuteApps = @('Spotify')` in `helper/HalcyonHelper.ps1` to choose which app(s) the Mute button toggles, then re-run `Install-Helper.ps1`.
  - Any app pinned to your Windows taskbar is automatically picked up by the helper dock.

---

## Helper Security & Uninstall

Because `Install-Helper.ps1` runs a local PowerShell script, here is exactly what it does:
- Copies `helper/HalcyonHelper.ps1` to `%LOCALAPPDATA%\Halcyon` and generates a random 64-character secret token (`token.txt` + `token.local.js`).
- Adds a Startup shortcut (`HalcyonHelper.lnk`) so the bridge starts automatically on login.
- **Loopback only:** Binds exclusively to `127.0.0.1:39251` (unreachable from other devices on your network) and rejects non-localhost `Host` headers.
- **Allowlist only:** No arbitrary command execution endpoint—it can only send 3 media keys, toggle audio session mute for `$MuteApps`, and launch fixed entries in `$Apps` or existing `.lnk` files in your Windows Taskbar pins folder.

To remove the helper completely at any time:
```powershell
powershell -ExecutionPolicy Bypass -File .\Uninstall-Helper.ps1
```

---

## Troubleshooting

- **`LNK ○` / `HELPER OFFLINE` / `RUN INSTALL-HELPER`:** You haven't run `Install-Helper.ps1` yet, or you need to reload the wallpaper after running it so it picks up `token.local.js`. (The 3D brain, archive, focus timer, and tasks all still work without the helper.)
- **Can't type into the wallpaper:** Wallpaper Engine intentionally blocks keyboard input on desktop HTML wallpapers as an anti-keylogger safeguard. Edit your commands in DB Browser for SQLite and run `python build_vault.py`, or click the **BRAIN DB** button on the dock.
- **`BRAIN DB` says `NOT FOUND`:** Install [DB Browser for SQLite](https://sqlitebrowser.org/) in the default `Program Files` path (or update the path in `helper/HalcyonHelper.ps1`).
- **Audio bars / media info show `AUD ○` / `MED ○`:** Make sure **Audio Processing** and **Media Integration** are enabled in Wallpaper Engine settings, and note that browser previews outside Wallpaper Engine don't have access to Wallpaper Engine's audio/media APIs.

---

## License

[MIT](LICENSE)
