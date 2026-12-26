-- Demo dataset for Halcyon Second Brain
-- Use this file as a template for adding your own projects, commands, lessons, and runbooks.
PRAGMA foreign_keys = ON;

-- Projects (hub nodes)
INSERT INTO projects (project_id, name, platform, summary, date_completed, repo_url, status) VALUES
(1, 'Halcyon Second Brain Setup', 'Windows / Wallpaper Engine', 'Interactive 3D neural command vault HUD backed by SQLite and a local PowerShell bridge', '2026-12-20', '', 'completed'),
(2, 'Git & SSH Key Workflow', 'Cross-Platform', 'Ed25519 SSH key generation, ssh-agent startup, and clean Git feature-branch commands', '2026-11-10', '', 'completed'),
(3, 'Windows Network & NIC Diagnostics', 'Windows (PowerShell)', 'Verify link negotiation, flush DNS, inspect open ports, and run quick latency checks', '2026-11-18', '', 'completed'),
(4, 'Docker Compose Local Dev Stack', 'Docker / Linux', 'Spin up, tail logs, exec into containers, and prune unused volumes safely', '2026-11-25', '', 'completed'),
(5, 'Linux Server SSH & UFW Baseline', 'Ubuntu LTS', 'Harden SSH, enable UFW firewall rules, and audit active listening sockets', '2026-12-02', '', 'completed'),
(6, 'Python Virtualenv & Tooling', 'Python 3', 'Isolated venv creation, requirements pinning, and quick local HTTP preview server', '2026-12-08', '', 'completed'),
(7, 'SQLite Command Vault Queries', 'SQLite', 'Inspect schema, export views, and run integrity checks with foreign keys enforced', '2026-12-14', '', 'completed');

-- Tags & Project-Tag associations (2+ shared tags link projects in the 3D brain)
INSERT INTO tags (tag_id, name) VALUES
(1, 'powershell'),
(2, 'windows'),
(3, 'git'),
(4, 'ssh'),
(5, 'networking'),
(6, 'linux'),
(7, 'docker'),
(8, 'python'),
(9, 'sqlite'),
(10, 'security');

INSERT INTO project_tags (project_id, tag_id) VALUES
(1, 1), (1, 2), (1, 8), (1, 9),
(2, 3), (2, 4), (2, 10),
(3, 1), (3, 2), (3, 5),
(4, 6), (4, 7),
(5, 4), (5, 5), (5, 6), (5, 10),
(6, 6), (6, 8),
(7, 8), (7, 9);

-- Step-by-step commands per project (shell determines filter chips in the Archive)
INSERT INTO commands (project_id, step_num, shell, command_text, notes) VALUES
(1, 1, 'python', 'python init_db.py', 'Create Documents\DB_Vault\Database1.db with starter schema and demo data'),
(1, 2, 'python', 'python build_vault.py', 'Rebuild vault.js from Database1.db after editing rows'),
(1, 3, 'powershell', 'powershell -ExecutionPolicy Bypass -File .\Install-Helper.ps1', 'Install local loopback bridge for dock launcher and media controls'),
(1, 4, 'powershell', 'powershell -ExecutionPolicy Bypass -File .\Uninstall-Helper.ps1', 'Stop helper and remove Startup shortcut'),

(2, 1, 'bash', 'ssh-keygen -t ed25519 -C "you@example.com"', 'Generate modern Ed25519 SSH keypair'),
(2, 2, 'bash', 'ssh -T git@github.com', 'Verify GitHub SSH authentication'),
(2, 3, 'bash', 'git switch -c feat/my-change', 'Create and switch to a new feature branch'),
(2, 4, 'bash', 'git log --oneline --graph --decorate -n 15', 'Compact visual commit history'),

(3, 1, 'powershell', 'Get-NetAdapter | Select-Object Name, InterfaceDescription, Status, LinkSpeed', 'Check negotiated Ethernet/Wi-Fi link speed'),
(3, 2, 'powershell', 'ipconfig /flushdns', 'Clear local Windows DNS resolver cache'),
(3, 3, 'powershell', 'Test-NetConnection github.com -Port 443', 'Verify TCP reachability on HTTPS port 443'),
(3, 4, 'powershell', 'Get-NetTCPConnection -State Listen | Sort-Object LocalPort | Select-Object LocalAddress, LocalPort, OwningProcess', 'List all listening TCP ports and owning PIDs'),

(4, 1, 'bash', 'docker compose up -d --build', 'Build images and start services in detached mode'),
(4, 2, 'bash', 'docker compose logs -f --tail=100', 'Stream recent logs from all compose services'),
(4, 3, 'bash', 'docker compose exec app sh', 'Open an interactive shell inside running container'),
(4, 4, 'bash', 'docker system df', 'Inspect disk usage across images, containers, and volumes'),

(5, 1, 'bash', 'sudo ufw default deny incoming && sudo ufw default allow outgoing', 'Set strict default UFW firewall policy'),
(5, 2, 'bash', 'sudo ufw allow OpenSSH && sudo ufw enable', 'Allow SSH before enabling UFW so you do not lock yourself out'),
(5, 3, 'bash', 'sudo ss -tulnp', 'Show active listening TCP/UDP sockets and processes'),
(5, 4, 'bash', 'sudo systemctl status ssh --no-pager', 'Confirm OpenSSH daemon is active'),

(6, 1, 'bash', 'python -m venv .venv', 'Create project-local Python virtual environment'),
(6, 2, 'powershell', '.\.venv\Scripts\Activate.ps1', 'Activate virtual environment in PowerShell'),
(6, 3, 'bash', 'python -m pip freeze > requirements.txt', 'Pin installed dependencies'),
(6, 4, 'python', 'python -m http.server 8080', 'Serve static folder locally for quick browser testing'),

(7, 1, 'sql', 'SELECT * FROM v_portfolio_overview;', 'View project counts, tags, and status'),
(7, 2, 'sql', 'PRAGMA foreign_key_check;', 'Verify zero broken foreign key references'),
(7, 3, 'sql', 'SELECT project, step_num, shell, command_text FROM v_runbook WHERE project_id = 1;', 'Inspect step-by-step commands for a single project');

-- Lessons learned (fix_command auto-links to matching commands in the 3D graph)
INSERT INTO lessons_learned (project_id, symptom, root_cause, fix_command) VALUES
(1, 'Wallpaper shows HELPER OFFLINE in audio panel and dock buttons fail', 'HalcyonHelper.ps1 is not running or token.local.js is stale', 'powershell -ExecutionPolicy Bypass -File .\Install-Helper.ps1'),
(1, 'Keyboard typing does not work inside Wallpaper Engine inputs', 'Wallpaper Engine intentionally blocks keyboard text input on desktop HTML wallpapers', 'Edit Database1.db in DB Browser for SQLite, then run python build_vault.py'),
(2, 'git push fails with Permission denied (publickey)', 'SSH agent does not have the new Ed25519 key loaded', 'ssh-add ~/.ssh/id_ed25519'),
(4, 'Container changes do not appear after editing Dockerfile', 'docker compose up reused cached image layer without rebuilding', 'docker compose up -d --build'),
(5, 'SSH connection times out after enabling UFW', 'UFW was enabled before adding an allow rule for port 22', 'sudo ufw allow OpenSSH && sudo ufw enable'),
(7, 'Deleting a project fails with FOREIGN KEY constraint failed', 'PRAGMA foreign_keys = ON blocked orphan rows where CASCADE was not enabled', 'PRAGMA foreign_key_check;');

-- Runbooks & linked project IDs
INSERT INTO runbooks (runbook_id, title, steps_text, notes) VALUES
(1, 'Update Second Brain Wallpaper', '1. Open Database1.db in DB Browser for SQLite
2. Add or edit rows in projects, commands, lessons_learned, or runbooks
3. Run: python build_vault.py
4. Re-apply or reload the wallpaper in Wallpaper Engine', 'Run any time your SQLite vault changes'),
(2, 'Quick Network Triage (Windows)', '1. Verify NIC link speed with Get-NetAdapter
2. Flush DNS with ipconfig /flushdns
3. Test TCP 443 reachability with Test-NetConnection
4. Audit listening ports with Get-NetTCPConnection', 'Fast Layer 1-4 sanity check'),
(3, 'New Linux VM Security Baseline', '1. Verify SSH service status
2. Set UFW defaults (deny incoming, allow outgoing)
3. Allow OpenSSH before enabling UFW
4. Audit open sockets with ss -tulnp', 'Run right after provisioning a fresh Ubuntu host');

INSERT INTO runbook_projects (runbook_id, project_id) VALUES
(1, 1), (1, 7),
(2, 3),
(3, 2), (3, 5);
