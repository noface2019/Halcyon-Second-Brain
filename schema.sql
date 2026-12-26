-- Halcyon Second Brain SQLite Schema
-- Run `python init_db.py` to create Database1.db from this file automatically.
PRAGMA foreign_keys = ON;

-- 1. Projects: hub nodes in the 3D brain (green).
CREATE TABLE IF NOT EXISTS projects (
    project_id     INTEGER PRIMARY KEY,
    name           TEXT NOT NULL UNIQUE,
    platform       TEXT,
    summary        TEXT,
    date_completed TEXT,
    repo_url       TEXT,
    status         TEXT DEFAULT 'completed'
);

-- 2. Commands: ordered step-by-step commands linked to a project (accent violet nodes).
CREATE TABLE IF NOT EXISTS commands (
    Command_id   INTEGER PRIMARY KEY,
    project_id   INTEGER NOT NULL,
    step_num     INTEGER NOT NULL,
    shell        TEXT NOT NULL,
    command_text TEXT NOT NULL,
    notes        TEXT,
    FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE
);

-- Prevents duplicate step numbers within the same project.
CREATE UNIQUE INDEX IF NOT EXISTS idx_commands_project_step
    ON commands(project_id, step_num);

-- Speeds up filtering by shell (powershell, bash, python, sql, etc.).
CREATE INDEX IF NOT EXISTS idx_commands_shell
    ON commands(shell);

-- 3. Tags & Project-Tag links: projects sharing 2+ tags automatically connect in the 3D graph.
CREATE TABLE IF NOT EXISTS tags (
    tag_id INTEGER PRIMARY KEY,
    name   TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS project_tags (
    project_id INTEGER NOT NULL,
    tag_id     INTEGER NOT NULL,
    PRIMARY KEY (project_id, tag_id),
    FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tags(tag_id) ON DELETE CASCADE
);

-- 4. Lessons Learned: troubleshooting notes (symptom -> root cause -> fix) shown in pink.
CREATE TABLE IF NOT EXISTS lessons_learned (
    lesson_id   INTEGER PRIMARY KEY,
    project_id  INTEGER NOT NULL,
    symptom     TEXT NOT NULL,
    root_cause  TEXT,
    fix_command TEXT,
    FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE
);

-- 5. Runbooks & Project links: multi-step checklists shown in cyan.
CREATE TABLE IF NOT EXISTS runbooks (
    runbook_id INTEGER PRIMARY KEY,
    title      TEXT NOT NULL UNIQUE,
    steps_text TEXT NOT NULL,
    notes      TEXT
);

CREATE TABLE IF NOT EXISTS runbook_projects (
    runbook_id INTEGER NOT NULL,
    project_id INTEGER NOT NULL,
    PRIMARY KEY (runbook_id, project_id),
    FOREIGN KEY (runbook_id) REFERENCES runbooks(runbook_id) ON DELETE CASCADE,
    FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE
);

-- Helper Views for querying in DB Browser for SQLite
-- Full step-by-step runbook view across all projects.
CREATE VIEW IF NOT EXISTS v_runbook AS
SELECT p.project_id,
       p.name AS project,
       p.platform,
       p.status,
       c.step_num,
       c.shell,
       c.command_text,
       COALESCE(c.notes, '') AS notes
FROM projects p
JOIN commands c ON p.project_id = c.project_id
ORDER BY p.project_id, c.step_num;

CREATE VIEW IF NOT EXISTS v_portfolio_overview AS
SELECT p.project_id,
       p.name,
       p.platform,
       p.date_completed,
       p.status,
       COUNT(DISTINCT c.Command_id) AS command_count,
       COUNT(DISTINCT l.lesson_id)  AS lesson_count,
       COALESCE(GROUP_CONCAT(DISTINCT t.name), '') AS tags,
       COALESCE(p.repo_url, '') AS repo_url
FROM projects p
LEFT JOIN commands c ON p.project_id = c.project_id
LEFT JOIN lessons_learned l ON p.project_id = l.project_id
LEFT JOIN project_tags pt ON p.project_id = pt.project_id
LEFT JOIN tags t ON pt.tag_id = t.tag_id
GROUP BY p.project_id, p.name, p.platform, p.date_completed, p.status, p.repo_url
ORDER BY p.project_id;

CREATE VIEW IF NOT EXISTS v_runbook_catalog AS
SELECT r.runbook_id,
       r.title,
       r.steps_text,
       COALESCE(r.notes, '') AS notes,
       COALESCE(GROUP_CONCAT(rp.project_id), '') AS linked_project_ids
FROM runbooks r
LEFT JOIN runbook_projects rp ON r.runbook_id = rp.runbook_id
GROUP BY r.runbook_id, r.title, r.steps_text, r.notes
ORDER BY r.runbook_id;
