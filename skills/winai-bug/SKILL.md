---
name: winai-bug
description: >-
  Investigate a reported bug read-only in the codebase and log it to winai/bugs.md with
  an auto-incremented ID (BUG-001, BUG-002...), severity, affected files, symptom,
  root cause hypothesis, fix tasks, and Resolution: Pending.
  Use when the user runs /winai-bug or asks to log or triage a bug in WinAI.
---

# WinAI Bug (`/winai-bug [SUG-NNN | description]`)

Inspect the codebase to diagnose a reported bug—or promote a specific review finding via `/winai-bug SUG-NNN`—and record a structured, actionable entry in `winai/bugs.md` without modifying application code.

## Constraints

- **Strict Read-Only Planning:** Never edit application source code, configs, or tests. Only create or update `winai/bugs.md`.
- **Lean Bug Reading:** When `winai/bugs.md` already exists, do **not** read the full bodies of closed `[x]` entries unless the user explicitly references a closed bug ID. Scan headers only to find the next ID and check open `[ ]` entries for duplicates.
- **Monotonic IDs:** Always assign `BUG-NNN` as `highest_existing_id + 1` (zero-padded to 3 digits, e.g., `BUG-001`, `BUG-002`). Never reuse IDs from closed or removed entries.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` so historical logs never confuse bug investigation.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Determine Next Bug ID & Check Open Entries

- If `winai/bugs.md` does **not** exist: create it using the header structure in [references/bugs-template.md](./references/bugs-template.md); check `winai/archives/INDEX.md` (if present) for `Highest Bug ID` and assign `max_id + 1` (or `BUG-001` if none).
- If `winai/bugs.md` **already exists**:
  - Scan only the `## [ ] BUG-XXX:` / `## [x] BUG-XXX:` headings, any `Highest Bug ID:` header watermark in `winai/bugs.md`, and `Highest Bug ID` in `winai/archives/INDEX.md` (if present) to find the highest numeric `BUG-NNN` ID and compute `next_id = max_id + 1` (never reuse archived bug IDs).
  - Review only open (`## [ ]`) entries briefly to check if the reported issue duplicates or relates to an existing open bug. If it is clearly a duplicate, point that out to the user before logging a duplicate entry.

### 2. Investigate the Bug (Read-Only)

- **Promoting a Suggestion (`/winai-bug SUG-NNN`):** If the user passes a `SUG-NNN` ID from `winai/suggestions.md`, do **not** bulk-read the whole `winai/suggestions.md` file—locate that single `SUG-NNN` entry via `grep` and read only the targeted line range around that finding, then verify the cited file/lines directly in the codebase (recording `Promoted from SUG-NNN` in the bug's Symptom or Root Cause Hypothesis).
- Read `winai/context.md` if present for stack, folder structure, and verification commands.
- Read `winai/memory.md` (if present) so root cause analysis, fix tasks, and verification strictly obey every applicable project memory rule (and note if the bug violates a rule in `winai/memory.md`).
- Check `winai/ref-image/` for any screenshots referenced by the user (and inspect them directly with the file reader) to capture visual symptoms, error dialogs, or layout defects accurately.
- Trace the reported symptom, error message, or stack trace through the relevant source files and tests.
- Identify:
  - **Severity:** `Critical` (data loss/security/crash blocking core usage), `High` (broken major feature with no easy workaround), `Medium` (degraded behavior or workaround exists), or `Low` (minor UI/edge-case polish).
  - **Affected Files:** Exact workspace-relative paths (and symbol/line references where helpful).
  - **Reference Images:** Relative links to screenshots inside `winai/ref-image/` (e.g., `./ref-image/<filename>.png` with a short description), or `None` if not applicable.
  - **Symptom:** Observed behavior vs. expected behavior, plus minimal reproduction steps if known.
  - **Root Cause Hypothesis:** Evidence-backed explanation citing specific files/functions/conditions. If the root cause cannot be confirmed statically without running reproduction steps, state the leading hypothesis and note what `/winai-execute` should confirm first.
  - **Fix Tasks:** Ordered, atomic `- [ ]` subtasks needed to fix the bug and add/update a regression test.
  - **Verification:** Exact command(s) or checks to prove the bug is fixed without regressions.

### 3. Append Entry to `winai/bugs.md`

Append the new entry using the canonical format in [references/bugs-template.md](./references/bugs-template.md):
- Header: `## [ ] BUG-XXX: <Concise Title>`
- Required fields: `Severity`, `Reported`, `Affected Files`, `Reference Images`, `Symptom`, `Root Cause Hypothesis`, `Fix Tasks` (`- [ ]` items), `Verification`, and `Resolution: Pending`.

### 4. Report & Wait for Approval

Present a concise summary to the user with:
- Assigned Bug ID (`BUG-XXX`), severity, and clickable link to `winai/bugs.md`.
- Summary of the root cause hypothesis and proposed fix tasks.
- Next step: tell the user they can refine the entry or execute it when ready, and print the exact execution command in its own fenced code block so it can be copied with one click:
  ```text
  /winai-execute bug BUG-XXX
  ```
- **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
