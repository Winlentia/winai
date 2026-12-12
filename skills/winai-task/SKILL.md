---
name: winai-task
description: >-
  Plan a lightweight feature, small UI edit, or quick enhancement read-only and log it to
  winai/tasks.md with an auto-incremented ID (TASK-001, TASK-002...), related pages, target files,
  optional screenshots from winai/ref-image/, concise subtasks, and verification checks—without
  creating a full /winai-spec phase.
  Use when the user runs /winai-task or asks to log or plan a small feature or UI change in WinAI.
---

# WinAI Task (`/winai-task`)

Capture lightweight features, small UI edits, copy/layout tweaks, and quick enhancements in a single flat file (`winai/tasks.md`) without the ceremony of a full `winai/roadmap.md` + `winai/phases/phase-XX-*.md` spec.

## Constraints

- **Strict Read-Only Planning:** Never edit application source code, configs, or tests. Only create or update `winai/tasks.md`.
- **Lean Task Reading:** When `winai/tasks.md` already exists, do **not** read the full bodies of completed `[x]` entries unless the user explicitly references a completed task ID. Scan headers only to find the next ID and check open `[ ]` entries for duplicates or overlap.
- **Monotonic IDs:** Always assign `TASK-NNN` as `highest_existing_id + 1` (zero-padded to 3 digits, e.g., `TASK-001`, `TASK-002`). Never reuse IDs from completed, archived, or removed entries.
- **Keep It Lightweight:** Do **not** create `winai/phases/` files or modify `winai/roadmap.md`. If a request clearly requires multi-subsystem architecture, new data models, or a multi-phase rollout, briefly mention that `/winai-spec` may be a better fit and let the user decide.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` so historical logs never confuse task planning.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Determine Next Task ID & Check Open Entries

- If `winai/tasks.md` does **not** exist: create it using the header structure in [references/tasks-template.md](./references/tasks-template.md); check `winai/archives/INDEX.md` (if present) for `Highest Task ID` and assign `max_id + 1` (or `TASK-001` if none).
- If `winai/tasks.md` **already exists**:
  - Scan only the `## [ ] TASK-XXX:` / `## [x] TASK-XXX:` headings, any `Highest Task ID:` header watermark in `winai/tasks.md`, and `Highest Task ID` in `winai/archives/INDEX.md` (if present) to find the highest numeric `TASK-NNN` ID and compute `next_id = max_id + 1` (never reuse archived task IDs).
  - Briefly review open (`## [ ]`) entries to check if the request duplicates or directly extends an existing open task.

### 2. Inspect Context, Design System & Screenshots (Read-Only)

- Read `winai/context.md` (if present) for stack, folder structure, conventions, and verification commands.
- Read `winai/memory.md` (if present) and ensure the planned task, subtasks, and verification strictly follow every applicable project memory rule.
- Read `winai/design/DesignSystem.md` (if present) and whichever theme style guide(s) apply (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes) when the task involves UI, layout, or styling so planned changes stay aligned with the project design system and theme rules.
- Check `winai/design/pages/` (including subfolders) for any page-specific design assets (HTML/code mockups, images, screenshots, notes) matching the task's `Related Pages` and inspect relevant files so planned edits match the page design.
- Read `## Pages` in `winai/roadmap.md` (if present) to use consistent page names under `Related Pages`.
- Check `winai/ref-image/` for any screenshots or mockups referenced by the user (and inspect them directly with the file reader) to capture visual details accurately.
- Inspect the relevant source files briefly to confirm exact `Target Files` and existing patterns.
- **Lightweight Clarification:** Only ask 1–2 concise clarifying questions if a key visual or behavioral detail is genuinely ambiguous; avoid heavy multi-round interviews for small tasks.

### 3. Append Entry to `winai/tasks.md`

Append the new entry using the canonical format in [references/tasks-template.md](./references/tasks-template.md):
- Header: `## [ ] TASK-XXX: <Concise Title>`
- Required fields:
  - `Created`: `YYYY-MM-DD`
  - `Related Pages`: `[]` or page name list matching `winai/roadmap.md` `## Pages`
  - `Target Files`: Exact workspace-relative paths to create or edit
  - `Reference Images`: Relative links to screenshots inside `winai/ref-image/` (e.g., `./ref-image/<filename>.png` — brief caption), or `None`
  - `Summary`: Concise 1–3 sentence description of the change and expected behavior/look
  - `Tasks`: Small, ordered, atomic `- [ ]` subtasks
  - `Verification`: Exact command(s) or visual/smoke check(s) to confirm the change
  - `Outcome`: `Pending`

### 4. Report & Wait for Approval

Respect `summarize_output` in `winai/settings.md`, and present a concise summary to the user with:
- Assigned Task ID (`TASK-XXX`), target files, and clickable link to `winai/tasks.md`.
- Brief summary of the planned subtasks (and any linked reference images).
- Next step: tell the user they can refine the entry or execute it when ready, and print the exact execution command in its own fenced code block so it can be copied with one click:
  ```text
  /winai-execute task TASK-XXX
  ```
- **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
