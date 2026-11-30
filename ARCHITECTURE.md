# ARCHITECTURE — Abdfaith Safe Agent (v0.1.0)

## Overview

```
User (terminal today; Telegram / WhatsApp in v0.2.0)
   │
   ▼
src/main.py          CLI entry point: parses args, loads config, starts loop
   │
   ▼
src/agent.py         SafeAgent: routes plain text → one vetted skill
   │                   (keyword routing in v0.1; replaceable router later)
   ├──► src/permissions.py   Plain-language permission model + local grants
   │
   ▼
src/skills/registry.py   Vetted registry: only listed + vetted skills load
   ├── calendar.py    local events (data/calendar.json)
   ├── files.py       read-only, one allowed folder
   ├── web_search.py  read-only search (query only, no personal data)
   ├── notes.py       local notes (data/notes.json)
   └── reminders.py   local reminders (data/reminders.json)
   │
   ▼ (all I/O goes through here — skills get nothing else)
src/sandbox.py       Sandbox: path confinement, size caps, read-only HTTP,
                     per-skill JSON storage, NO shell access
```

## Key design decisions

1. **The sandbox is the only I/O boundary.** Skills receive a `Sandbox`
   object and a `PermissionStore`. They never import `os.system`, `subprocess`,
   `open()` on arbitrary paths, or `requests` directly. If a skill needs a new
   capability, it is added to `Sandbox` deliberately — never bypassed.
2. **Registry as a gate.** `SkillRegistry` loads only skills that are (a) listed
   in `registry.py`, (b) marked `vetted=True`, and (c) enabled in `config.yaml`.
   An unvetted or unlisted skill cannot run even if its file exists.
3. **Permissions are data, not strings.** A `PermissionRequest` carries
   action / reason / scope / risk, rendered in Arabic (or English) before the
   user answers. "Always allow" grants are stored locally in
   `data/grants.json` and revocable by deleting that file.
4. **Local-first storage.** Calendar, notes, and reminders live in JSON files
   under `data/` on the user's own machine. No server, no sync, no telemetry.
5. **Narrow scope first.** v0.1 has exactly 5 skills. Messaging channels,
   skill signing, and an audit log are separate, later milestones (see README
   roadmap) so each can be reviewed on its own.

## Configuration

`config.example.yaml` → copy to `config.yaml` (gitignored). It sets the UI
language, timezone, the single allowed files folder, network on/off, the
enabled skill list, and the local data directory. Secrets (e.g. a future
Telegram token) go in environment variables, never in config files.

## Testing

```bash
python -m pytest tests/ -q
```

Tests cover: sandbox path escape, permission grant/deny flow, registry
rejecting unvetted skills, and each skill's happy path with a fake sandbox.
