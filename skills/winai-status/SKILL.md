---
name: winai-status
description: >-
  Check and apply missing WinAI template/scaffold updates inside winai/ (additive-only,
  preserving all existing user settings and content), then summarize the whole project from
  winai/ files: general project structure, where the project stands right now, phase and subtask
  progress, open/resolved bugs, context findings, settings, suggestions, missing project pieces,
  git state, and what to do next.
  Use when the user runs /winai-status or asks for a project status or progress summary.
---

# WinAI Status (`/winai-status`)

Sync any missing WinAI updates into the workspace's `winai/` folder (additive-only, never touching anything outside `winai/`), report what updates were implemented, and deliver a complete picture of the project from its `winai/` state files: where we are right now, general project structure, gaps/missing pieces, and what to do next.

## Constraints

- **Strict Edit Boundary (`winai/` Template Sync Only):**
  - **Never** create, edit, or delete any file or folder outside `winai/`.
  - Inside `winai/`, you may **only** add missing WinAI files, sections, settings keys, or template fields so an existing `winai/` folder matches the latest WinAI templates/features.
  - **Never** overwrite, delete, or alter existing user values, model choices, `[ ]`/`[x]` statuses, notes, findings, or authored content. Do **not** create `winai/` from scratch if the project has not been initialized yet, and do **not** create `backlog.md`, `bugs.md`, `tasks.md`, or `suggestions.md` unless they already exist.
- **Master-Detail Split:** Never bulk-read every file in `winai/phases/`. Read `winai/roadmap.md` for overall phase status, check which phase files exist in `winai/phases/`, and read **only the first unchecked (active) phase file**.
- **Lean State Reading:** In `winai/bugs.md`, `winai/tasks.md`, and `winai/backlog.md`, scan headers (`## [ ] BUG-XXX:` / `## [x] BUG-XXX:`, `## [ ] TASK-XXX:` / `## [x] TASK-XXX:`, and `## [ ] backlog-XXX:` / `## [x] backlog-XXX:`) for counts (plus grep `- **Checks:**` lines on `[x]` entries for pending `Tests [ ]` / `Review [ ]`) and read only open `[ ]` entries—do not ingest or modify closed/promoted `[x]` bodies. In `winai/suggestions.md`, read **only** the top header + `## Index` table (never bulk-read the full file).
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load the contents of any file under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` (at most count filenames in `winai/logs/` without opening them) so historical logs never confuse current project context.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Check `winai/` Presence

Inspect the workspace's `winai/` directory:
- If `winai/` does not exist (or contains no WinAI state files), do not write any files—tell the user WinAI has not been initialized in this workspace yet and recommend running `/winai-init`.

### 2. Look & Add Missing WinAI Features/Updates Inside `winai/`

Compare the workspace's `winai/` directory against the latest WinAI plugin templates (check the sibling template files and `rules/AGENTS.md` for any newly added files, sections, or fields) and apply **only missing additive updates** while tracking every change made:

1. **`winai/settings.md` (compare with [settings-template.md](../winai-init/references/settings-template.md)):**
   - If `winai/settings.md` is missing: create it from `settings-template.md`.
   - If it exists, preserve all existing user values and model choices, and add only what is missing from `settings-template.md`:
     - Missing `## Output` section or `- [ ] **summarize_output**` toggle → add it (unchecked `- [ ]` by default).
     - Missing `## Logging` section or `- [x] **hold-log**` toggle → add it (checked `- [x]` by default, never overwriting an existing user choice).
     - Missing `## Post-Execute Automation` section or missing toggles (`auto_run_tests`, `auto_run_review`) or missing `### Task Execution` toggles (`task_auto_run_tests`, `task_auto_run_review`, `task_disable_run_tests`, `task_disable_run_review`) → add only the missing section/toggles unchecked (`- [ ]`) with their descriptions from `settings-template.md` (never overwrite existing user choices).
     - Missing `## Execution & Token Efficiency` section or missing keys (`max_workers`, `swarm_workspace`, `dedicated_verifier`, `max_task_timeout`) → add the missing section/keys with their inline descriptions and defaults (`max_task_timeout: 3m`) from `settings-template.md` (never overwrite existing user values).
     - Missing model keys (`worker_model`, `verifier_model`, `tester_model`, `reviewer_model`) or missing key descriptions under `## What Each Setting Controls` → add only the missing key(s)/descriptions with template defaults (never alter existing model values).
     - Missing or outdated `## Valid Models (Copy & Paste)` list → add/append any missing model IDs from `settings-template.md`.
2. **`winai/memory.md` (compare with [memory-template.md](../winai-init/references/memory-template.md)):**
   - If `winai/memory.md` is missing: create it from `memory-template.md` and record it under `WinAI updates implemented`. If it already exists, leave it completely untouched (never overwrite or edit user rules).
3. **`winai/design/` (Design System, Theme Style Guides & Page Designs) & `winai/ref-image/`:**
   - Ensure `winai/design/` exists.
   - If legacy `winai/DESIGN.md` or `winai/DesignSystem.md` exists at the root of `winai/` and `winai/design/DesignSystem.md` does **not** exist: move it into `winai/design/DesignSystem.md` (preserving all existing user content verbatim) and report the migration under `WinAI updates implemented`. Similarly, move any root-level `winai/StyleGuideWhiteTheme.md` or `winai/StyleGuideDarkTheme.md` into `winai/design/` if the target does not already exist.
   - If `winai/design/DesignSystem.md` is missing: create it with `> All design system rules and changes should be documented in this file.`. (If it exists, leave it untouched.)
   - If `winai/design/StyleGuideWhiteTheme.md` is missing: create it with `> White (light) theme style guide — document or paste light-theme colors, surfaces, borders, and styling tokens here (optional if the app is dark-only).`. (If it exists, leave it untouched.)
   - If `winai/design/StyleGuideDarkTheme.md` is missing: create it with `> Dark theme style guide — document or paste dark-theme colors, surfaces, borders, and styling tokens here (optional if the app is light-only).`. (If it exists, leave it untouched.)
   - If `winai/design/pages/` is missing: create `winai/design/pages/.gitkeep` and record it under `WinAI updates implemented`. (Never touch, move, or delete any existing files or subfolders inside `winai/design/pages/`.)
   - If `winai/ref-image/` is missing: create `winai/ref-image/.gitkeep`. (Never touch existing images.)
4. **`winai/context.md` (compare with [context-template.md](../winai-init/references/context-template.md)):**
   - If `winai/context.md` exists and lacks any canonical top-level section from `context-template.md` (e.g., `## Verification Commands`, `## Findings`, `## Notes & Decisions`), append the missing section header/placeholder cleanly at the end without altering existing content.
5. **`winai/roadmap.md` (compare with [roadmap-template.md](../winai-spec/references/roadmap-template.md)):**
   - If `winai/roadmap.md` exists:
     - If `## Pages` is missing, add a `## Pages` section above `## Phases` with `<!-- Added by WinAI template sync; populate via /winai-spec if applicable. -->`.
     - If any phase entry uses an older single-line format missing structured fields (`Description`, `Related Pages`, `Reference Images`, `Detail`), add the missing field lines (using `[]` for `Related Pages` / `Reference Images`) while preserving the exact checkbox (`[ ]`/`[x]`), phase number/title, summary text, and `Detail` link.
6. **Active Unchecked Phase, Open Bugs & Open Tasks (Additive Field Check Only):**
   - On the **first unchecked phase** file in `winai/phases/` (if one exists) missing `## Reference Images`, add `## Reference Images\n\nNone` right before `## Technical Specification` (matching [phase-template.md](../winai-spec/references/phase-template.md)).
   - On open `## [ ] BUG-XXX:` entries in `winai/bugs.md` (if `bugs.md` exists) missing `- **Reference Images:**`, add `- **Reference Images:** None` right after `- **Affected Files:**` (matching [bugs-template.md](../winai-bug/references/bugs-template.md)). Never edit closed `[x]` bugs.
   - On open `## [ ] TASK-XXX:` entries in `winai/tasks.md` (if `tasks.md` exists) missing `- **Reference Images:**`, add `- **Reference Images:** None` right after `- **Target Files:**` (matching [tasks-template.md](../winai-task/references/tasks-template.md)). Never edit completed `[x]` tasks.
7. **`winai/suggestions.md` (compare with [suggestions-template.md](../winai-reviewer/references/suggestions-template.md)):**
   - If `winai/suggestions.md` does **not** exist: do **not** create it.
   - If `winai/suggestions.md` **already exists** without `> Highest Suggestion ID:` or `## Index`: inspect only the review headings and finding bullet headers (e.g., via `grep` for `^## Review:`, `^### `, and `^- \[[ x]\]`), then prepend the canonical top header (`> Highest Suggestion ID: SUG-000` if no `SUG-` IDs exist yet, or the highest existing `SUG-NNN`) and compact `## Index` table summarizing existing `## Review:` sections (`Review Scope | Date | Security | Bug | Edge | Open / Total | IDs`) at the top of `winai/suggestions.md`—preserving all existing review bodies verbatim without rewriting historical bullets—and record the migration under `WinAI updates implemented`.
8. **Daily Logs (`winai/logs/` — Write-Only, Do Not Read):**
   - Do **not** read, parse, or load the contents of files inside `winai/logs/` during `/winai-status`. Treat `winai/logs/` strictly as write-only history so past logs never enter or confuse context.

Keep an exact list of every addition applied inside `winai/` (or note that everything is already up to date).

### 3. Collect Whole-Project State & Check for Missing Project Pieces

Gather the following read-only snapshots from `winai/` and a quick workspace check:
1. **Whole-Project Context & Structure (`winai/context.md`):**
   - Project `## Overview`, `Last updated` date, core `## Tech Stack`, and `## Verification Commands` (noting any checks marked `Not configured`).
   - General `## Folder Structure` from `winai/context.md` (plus check top-level workspace folders/manifests briefly to detect if major new folders exist that aren't in `context.md` yet).
   - Count and top highlights of `## Findings` (especially Critical/High items).
2. **Roadmap, Pages, Pending Checks & Active Phase (`winai/roadmap.md` + `winai/phases/`):**
   - Summary of `## Pages` (key routes/screens planned or built).
   - Total phases, completed (`[x]`), remaining (`[ ]`), and completion progress—noting any completed `[x]` phases that still have `Tests [ ]` or `Review [ ]` in their `- **Checks:**` line.
   - Check whether each `[ ]` phase in `winai/roadmap.md` has a matching `winai/phases/phase-XX-<slug>.md` file (flag any phases awaiting spec generation).
   - For the **first unchecked phase** whose spec file exists, read that single file to report subtask progress (`completed / total` `- [x]` vs `- [ ]` tasks) and current focus.
3. **Bug, Task & Backlog Trackers (`winai/bugs.md`, `winai/tasks.md` & `winai/backlog.md`):**
   - In `winai/bugs.md` (if present): count open (`## [ ] BUG-`) vs. resolved (`## [x] BUG-`) bugs. For open bugs only, extract ID, title, severity, affected files (brief), and remaining `[ ]` fix tasks count. Also cheaply scan `## [x] BUG-` entries for pending `Tests [ ]` or `Review [ ]` check lines (without reading full closed bodies).
   - In `winai/tasks.md` (if present): count open (`## [ ] TASK-`) vs. completed (`## [x] TASK-`) tasks. For open tasks only, extract ID, title, target files (brief), and remaining `[ ]` subtasks count. Also cheaply scan `## [x] TASK-` entries for pending `Tests [ ]` or `Review [ ]` check lines (without reading full completed bodies).
   - In `winai/backlog.md` (if present): count open (`## [ ] backlog-`) vs. promoted (`## [x] backlog-`) ideas. For open backlog items only, extract ID and title (keep it brief—these are non-operational ideas waiting for `/winai-spec backlog-<id>`).
4. **Settings, Project Memory, Design System, Suggestions & Reference Images:**
   - Report `summarize_output`, `hold-log` (and optionally count daily log filenames in `winai/logs/` if present, without ever reading any log file contents), post-execute automation toggles (`auto_run_tests`, `auto_run_review`, and task-only `task_auto_run_tests`, `task_auto_run_review`, `task_disable_run_tests`, `task_disable_run_review`), execution settings (`max_workers`, `swarm_workspace`, `dedicated_verifier`, `max_task_timeout`), and model settings (`worker_model`, `verifier_model`, `tester_model`, `reviewer_model`) from `winai/settings.md`.
   - Read `winai/memory.md` (if present) and report whether active project rules are configured (e.g., count of active rules, or template-only/empty).
   - **Token-Optimization Hint (Optional):** Note briefly if all models in `winai/settings.md` are still pinned to `xhigh` (suggesting `Gemini Helium (High)` / `Gemini Helium (Medium)` / `pro` defaults to cut token burn).
   - Check whether `winai/design/DesignSystem.md`, `winai/design/StyleGuideWhiteTheme.md`, and `winai/design/StyleGuideDarkTheme.md` have documented rules or are still blank/template-only (noting which theme style guides are populated).
   - Inspect `winai/design/pages/` recursively (ignoring `.gitkeep`): count page design assets (HTML/code, images, notes, etc.) and subfolders; list relative paths if 15 or fewer (or summarize counts per top-level subfolder if more than 15) without bulk-reading file contents.
   - Check whether `winai/suggestions.md` exists and read **only** its top header + `## Index` table (e.g., first 50–80 lines, never the full file) to summarize open/total findings and recent review scopes.
   - If `winai/archives/INDEX.md` exists, read only `INDEX.md` (never bulk-read `winai/archives/version*/`) to report archived version count (`Latest Version`) and `Highest Bug ID` / `Highest Task ID` / `Highest Backlog ID` / `Highest Suggestion ID` watermarks.
   - Count image files present in `winai/ref-image/` (ignoring `.gitkeep`) and list filenames if 10 or fewer.
5. **Project Gaps, Git Working Tree & Passive Sandbox Health Check:**
   - Check top-level test presence / `Verification Commands` (flag if tests are `Not configured` or key built phases appear untested).
   - If the workspace is a git repository, run a normal sandboxed `git status -sb` (`BypassSandbox: false`) to check branch and uncommitted modified/untracked files.
   - **Passive Sandbox Health Check (Zero Extra Host Permissions — Never Read Outside Workspace):** Inspect the output/error of that normal sandboxed `git status -sb` call without reading any host files or probing outside the workspace. If `run_command` returns a `sandbox configuration error:` (for example, unsupported globs in a path rule), capture the exact error message and surface a clear warning in the status report explaining which rule failed and telling the user how to fix or remove the invalid path pattern in **Antigravity Settings → File reads / Permission Grants** so commands stay safely sandboxed without wasting retry tokens.

### 4. Report Updates, Whole-Project Summary & Next Steps

Present a clear, scannable Markdown report with clickable file links (respecting `summarize_output` in `winai/settings.md` for conciseness—keeping prose short when `[x]` while still covering every core heading below):

1. **WinAI Updates Implemented:**
   - Whenever Step 2 added anything inside `winai/`, start with **`WinAI updates implemented:`** and list each added file/setting/section/field (with clickable links). If nothing was missing, state briefly: `WinAI updates: up to date`.
2. **Whole Project Summary & Where We Are Right Now:**
   - Concise summary of what the project is, current milestone/phase status (`X / Y` phases done, active phase & subtask progress, open bugs, pending review suggestions), configured settings, and git working-tree status.
3. **General Whole Project Structure (from `winai/`):**
   - The project's general folder/module structure from `winai/context.md`, `winai/` state inventory (`context.md`, `memory.md`, `design/` [`DesignSystem.md`, `StyleGuideWhiteTheme.md`, `StyleGuideDarkTheme.md`, `pages/`], `roadmap.md`, `backlog.md`, `tasks.md`, `bugs.md`, `settings.md`, `suggestions.md`, `ref-image/`, `phases/`), and key pages/routes from `winai/roadmap.md` `## Pages`.
4. **Phases, Tasks, Bugs & Backlog Breakdown:**
   - Compact status list of all phases (`[x]` / `[ ]`, active subtask counts, any un-specced phases, and any pending `Tests [ ]` / `Review [ ]` checks on completed `[x]` phases).
   - Compact list/table of open light tasks from `winai/tasks.md` (if `tasks.md` exists), plus note any completed `[x]` tasks with pending `Tests [ ]` / `Review [ ]` checks.
   - Compact severity-sorted table of open bugs (or brief confirmation of `0` open bugs), plus note any closed `[x]` bugs with pending `Tests [ ]` / `Review [ ]` checks.
   - Compact list of open non-operational ideas from `winai/backlog.md` (if `backlog.md` exists; promotable via `/winai-spec backlog-XXX`).
5. **Findings, Gaps & Missing Project Pieces:**
   - Any sandbox configuration warning detected passively during Step 3.5 (explaining the broken rule and how to fix it in **Antigravity Settings → File reads / Permission Grants**) or optional `winai/settings.md` token-efficiency hints from Step 3.4.
   - Notable `## Findings` from `winai/context.md`, unchecked items in `winai/suggestions.md`, plus any missing pieces spotted (e.g., stale `context.md` vs. new project directories, missing test suite/config, empty `winai/design/` files on a UI project, or phases missing spec files).
6. **What Should We Do Next:**
   - Give 1–3 prioritized, actionable next commands tailored to current state:
     - Missing `context.md` or stale structure → `/winai-init`
     - Missing `roadmap.md` or phases without specs → `/winai-spec` (or promote an open backlog idea via `/winai-spec backlog-XXX`)
     - Open `Critical` / `High` bug → `/winai-execute bug BUG-XXX`
     - Open lightweight task in `winai/tasks.md` → `/winai-execute task TASK-XXX`
     - In-progress or next pending phase → `/winai-execute phase <N>`
     - Completed `[x]` phases, bugs, or tasks with pending `Tests [ ]` or `Review [ ]` → surface them explicitly with exact copyable commands (e.g., `/winai-tests phase <NN>`, `/winai-reviewer phase <NN>`, `/winai-tests bug BUG-<NNN>`, `/winai-reviewer bug BUG-<NNN>`, `/winai-tests task TASK-<NNN>`, `/winai-reviewer task TASK-<NNN>`)
     - Missing test runner (`Not configured`) or untested legacy phases → `/winai-tests`
     - Unchecked items in `winai/suggestions.md` → promote confirmed findings via `/winai-bug SUG-NNN` or address selected suggestions
     - Accumulated completed phases (`>= 8` `[x]` phases in `winai/roadmap.md`), closed bugs (`>= 10` `[x]` bugs in `winai/bugs.md`), completed tasks (`>= 10` `[x]` tasks in `winai/tasks.md`), or completed suggestions (`>= 10` `[x]` items in `winai/suggestions.md`) → `/winai-archive` to keep active context lean while preserving history
     - All phases & bugs complete with uncommitted work → review & commit changes, or `/winai-spec` for the next milestone.
7. **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
