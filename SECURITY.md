# SECURITY — Abdfaith Safe Agent

## Threat model (v0.1.0)

This agent runs on the user's own machine and talks to the user over a
terminal (later: Telegram / WhatsApp). We assume:

- The user is trusted; the **skill supply chain is not**. A malicious or
  buggy skill is the main risk — hence vetting, sandboxing, and narrow scope.
- The network is untrusted: web search sends only the query, over HTTPS,
  and never sends file contents, notes, or calendar data.
- The agent must never become a path to run shell commands, delete files in
  bulk, or exfiltrate data.

## Sandboxed-by-default guarantees

| Guarantee | Enforcement |
|---|---|
| No shell commands | `Sandbox` exposes no shell method; `allow_shell` is never honoured |
| Files confined to one folder | `Sandbox._resolve_inside()` rejects `../`, absolute paths, symlink escapes |
| File size capped | `max_file_size_kb` (default 512) enforced on every read |
| Network is read-only GET | `Sandbox.http_get()` only; no POST/upload helper exists |
| No secrets in the repo | `config.yaml` and `.env*` are gitignored; keys via env vars only |
| Skills cannot bypass the sandbox | Skills receive only a `Sandbox` + `PermissionStore`; no raw I/O imports in skill code |

## Skill vetting checklist

A skill may be marked `vetted=True` in `src/skills/registry.py` ONLY after
all of these pass:

- [ ] **1. Source reviewed** — every line read by a human reviewer; no
      obfuscated code, no hidden network calls, no `eval`/`exec`/`subprocess`.
- [ ] **2. Least privilege** — the skill uses only the sandbox methods it
      needs; it declares its permission level (`read-only` /
      `writes-local-data` / `sensitive`).
- [ ] **3. No exfiltration** — the skill sends no local data (files, notes,
      calendar, reminders) to any network endpoint. Web search sends the
      query text only.
- [ ] **4. Plain-language permission** — every write or sensitive read goes
      through a `PermissionRequest` (action / reason / scope / risk) in
      Arabic and English.
- [ ] **5. Bounded inputs** — file paths, sizes, and query lengths are
      validated; oversized or escaping inputs are denied, not truncated
      silently.
- [ ] **6. Tests** — happy path + denial path (permission refused, path
      escape, network failure) covered in `tests/`.
- [ ] **7. No new dependencies** without review — a new package must be
      justified and pinned in `requirements.txt`.

## Reporting a vulnerability

Open an issue in the repository (or contact the maintainer) with a minimal
reproduction. Do not publish exploit details before a fix is available.
Sensitive reports: please describe the impact first and share a proof of
concept privately.

## What this project does NOT do

- No shell execution, no package installation, no system modification.
- No bulk deletion, no sending files or messages to third parties.
- No credentials stored in code, config files, or logs.
- No telemetry or analytics of any kind.
