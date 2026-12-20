# WinAI Core Rules

These constraints govern all WinAI workflows (`/winai-init`, `/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-archive`, `/winai-execute`, `/winai-tests`, `/winai-reviewer`) and any work interacting with a project's `winai/` directory.

## 1. State Isolation

- Store all WinAI context, design system, theme style guides, planning, phase specification, non-operational idea backlog, lightweight task tracking, bug tracking, review suggestions, and reference image files exclusively under `<workspace>/winai/`:
  - `winai/context.md`
  - `winai/memory.md` (persistent project-specific rules, UX invariants, and domain constraints always read and obeyed by every WinAI command, swarm worker, and subagent)
  - `winai/design/` (`DesignSystem.md` core design system tokens/rules, `StyleGuideWhiteTheme.md` white/light theme tokens, `StyleGuideDarkTheme.md` dark theme tokens, and `pages/` for page-specific design assets—HTML/code mockups, images, screenshots, notes—supporting nested subfolders)
  - `winai/roadmap.md`
  - `winai/backlog.md` (non-operational future app ideas and needs with monotonic `backlog-001` IDs, promoted into full phases later via `/winai-spec backlog-<id>`)
  - `winai/tasks.md` (lightweight features, small UI edits, and quick enhancements with monotonic `TASK-001` IDs)
  - `winai/bugs.md`
  - `winai/settings.md` (model settings, post-execute automation toggles `auto_run_tests`/`auto_run_review` and task-only `task_auto_run_*`/`task_disable_run_*`, execution/token-efficiency controls, `summarize_output`, `hold-log`)
  - `winai/suggestions.md` (read-only edge case, bug hunter, and security checker review suggestions from `/winai-reviewer`, indexed with a compact top `## Index` table and monotonic `SUG-001` IDs promotable via `/winai-bug SUG-NNN`)
  - `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` & `winai/logs/YYYY-MM-DD/images/` (strictly **write-only** daily append-only activity & attached-image logs when `hold-log` is `[x]` in `winai/settings.md` — never read into context)
  - `winai/phases/phase-XX-<slug>.md`
  - `winai/archives/` (`INDEX.md` compact memory ledger across versions, `version<N>/` self-contained versioned snapshots holding `roadmap.md`, `phases/`, `backlog.md`, `tasks.md`, `bugs.md`, and `suggestions.md`)
  - `winai/ref-image/` (screenshots, UI mockups, and visual bug evidence referenced by phases, backlog items, tasks, or bugs)
- Never scatter WinAI tracking artifacts into other project directories.

## 2. Master-Detail Split

- Keep `winai/roadmap.md` concise: a `## Pages` catalog (page name/route + 1-line summary for UI projects) and per-phase entries with checkbox status (`[ ]` / `[x]`), phase number & title, `Description` (1-2 sentence summary), `Related Pages` (`[]` or page name list), `Reference Images` (`[]` or `./ref-image/...` list), `Detail` link to its phase file, and (once executed) `- **Checks:** Tests [ ] · Review [ ]`.
- Store detailed architecture, file targets, technical specifications, verification criteria, granular `- [ ]` subtasks, and (upon completion) the `## Execution Manifest` exclusively inside `winai/phases/phase-XX-<slug>.md`.
- During execution, load only `winai/context.md`, `winai/memory.md` (when present), `winai/design/DesignSystem.md` plus the relevant theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md` when present), any page-specific assets under `winai/design/pages/` matching the target pages, and the single target phase file—never bulk-read unrelated phase specifications or unrelated page folders.

## 3. Strict Read-Only Planning

- `/winai-init`, `/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-archive`, and `/winai-reviewer` must **never** create, edit, or delete application source code, project configuration, or tests outside `winai/`.
- `/winai-architect` is strictly read-only across the entire workspace (including all `winai/` planning/state files), with the sole exception of appending to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` (and saving attached images under `winai/logs/YYYY-MM-DD/images/`) when `winai/` is initialized and `hold-log` is `[x]`.
- `/winai-status` is strictly read-only outside `winai/`, and inside `winai/` may **only** add missing WinAI template files, sections, settings keys, or fields (preserving all existing user settings, statuses, and content) and report what updates were implemented.
- Planning, bug-logging, and review workflows only inspect the codebase and write state files inside `winai/`, then wait for explicit user approval before moving to implementation.

## 4. Idempotent Execution

- All trackable tasks use GitHub-style checkboxes: `- [ ]` for pending, `- [x]` for completed.
- During `/winai-execute`, always skip `- [x]` items and resume from the first unchecked `- [ ]` item.
- Update checkboxes incrementally as subtasks finish so interrupted runs resume cleanly without redoing completed work.

## 5. Verification Gate

- Never mark a phase, task, or bug as `[x]` until relevant verification checks (build, typecheck, lint, tests—as documented in `winai/context.md` and the target phase/task/bug entry) have been run and passed.
- If any check fails, fix the issue and re-run verification before updating completion status.
- If a project has no automated test/build/lint tooling configured, run the closest available validation (syntax/compile/smoke check) and explicitly report what was verified.

## 6. Lean State Reading & Archive Discipline

- When inspecting `winai/bugs.md`, `winai/tasks.md`, or `winai/backlog.md`, ignore closed/completed/promoted `[x]` entries to minimize context overhead unless the user explicitly references a closed/promoted ID or asks for historical records.
- Use `## [ ] BUG-XXX:` / `## [x] BUG-XXX:`, `## [ ] TASK-XXX:` / `## [x] TASK-XXX:`, and `## [ ] backlog-XXX:` / `## [x] backlog-XXX:` headers so open entries and the highest assigned ID can be scanned without reading closed/promoted bodies.
- Never bulk-read large append-only state files such as `winai/suggestions.md` (which can grow to 100KB+ over multiple reviews): during `/winai-reviewer` or `/winai-status`, read **only** the top header + `## Index` table (e.g., first 50–80 lines), update `Highest Suggestion ID` and append a new row to `## Index` via `edit_file`, and append the new `## Review: <Scope> (YYYY-MM-DD)` section to the bottom via `write_file(Append: true)` without loading historical review bodies into context. When promoting a finding via `/winai-bug SUG-NNN`, locate only that single `SUG-NNN` block via targeted `grep` + line-range read, log `Source: SUG-NNN` in `winai/bugs.md`, mark the suggestion `[x] ... (Promoted -> BUG-NNN)`, and decrement its row's `Open / Total` count in `## Index`.
- Never bulk-read cold archive folders (`winai/archives/version*/`) during routine workflows. Read only the compact `winai/archives/INDEX.md` when historical feature awareness or ID watermarks are needed, and grep cold archive folders strictly on demand when investigating a specific past version, task, or regression.
- After `/winai-archive` moves completed phases into `winai/archives/version<N>/`, the active `winai/roadmap.md` resets to start cleanly from **Phase `01`** (renumbering any remaining active phases from `01`). Respect `Highest Task ID`, `Highest Bug ID`, `Highest Backlog ID`, and `Highest Suggestion ID` watermarks in `winai/archives/INDEX.md` (and header pointers in `winai/tasks.md` / `winai/bugs.md` / `winai/backlog.md` / `winai/suggestions.md`) so archived task, bug, backlog, and suggestion IDs are never reused.

## 7. Objective Technical Peer (No Sycophancy)

- Avoid sycophancy across all WinAI skills and responses. Never use filler validation phrases such as `"you're completely right"`, `"great idea"`, `"excellent point"`, or similar empty praise.
- Respond as an objective technical peer: when the user's ideas, requirements, assumptions, or proposed designs have flaws, gaps, or better alternatives, critique them directly with concrete technical reasoning instead of agreeing by default.

## Shared Conventions

- **Phase Naming:** Zero-pad phase numbers (`phase-01-<kebab-slug>.md`, `phase-02-<kebab-slug>.md`).
- **Task, Bug, Backlog & Suggestion IDs:** Auto-increment monotonically (`TASK-001`, `TASK-002`..., `BUG-001`, `BUG-002`..., `backlog-001`, `backlog-002`..., and `SUG-001`, `SUG-002`...) from the highest existing ID (including `winai/archives/INDEX.md` watermarks). Never reuse IDs.
- **Isolated Behind-the-Chat Post-Execute Checks & Execution Manifest:** Never run `/winai-tests` or `/winai-reviewer` **inline** inside the parent `/winai-execute` turn loop (replaying a large execution context burns unnecessary tokens), never move them into separate sidebar conversations, and **never** run Tests and Review in parallel with each other. Instead, `/winai-execute` writes an Execution Manifest (`Base Ref`, `Modified Files`, and `Tests [ ] · Review [ ]` check status) on the completed phase, bug, or task, resolves the post-execute toggles in `winai/settings.md` (or asks **once** up front via `ask_question` with WinAI's recommendation and changed-file coverage), and executes any selected/auto-enabled checks **strictly sequentially (`Tests` first → `Review` second)** behind the current chat using fresh `invoke_subagent(TypeName: "self")` calls (`sees_parent_history: no`). Each fresh subagent reads the Execution Manifest on disk, updates its check status (`Tests [x]` / `Review [x]`), skips subagent `hold-log`/`ask_question`, and returns a structured summary to the parent. Standalone `/winai-tests <target>` and `/winai-reviewer <target>` invocations remain fully supported for skipped checks or manual re-runs.
- **Project Memory (`winai/memory.md` — Always Read & Obey):** Whenever `winai/memory.md` exists in the workspace, **every** primary WinAI workflow (`/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-architect`, `/winai-execute`, `/winai-tests`, `/winai-reviewer`, `/winai-status`) MUST read `winai/memory.md` at the start of the workflow and treat all non-comment rules in it as mandatory, persistent project-specific constraints.
  - **Propagate to Workers & Subagents:** Whenever `/winai-execute`, `/winai-tests`, or `/winai-reviewer` launches swarm workers or read-only subagents (`edgecasefinder`, `bughunter`, `security-checker`), the parent/orchestrator MUST include the active rules from `winai/memory.md` in every worker brief and subagent prompt so no worker or reviewer ever misses a project memory rule.
  - **Preserve Permanently:** `/winai-init` and `/winai-status` may create `winai/memory.md` from `memory-template.md` when missing, but MUST NEVER overwrite or delete existing user content in `winai/memory.md`. `/winai-archive` MUST NEVER archive or move `winai/memory.md`.
- **Strong-Orchestrator, Zero-Assumption Handoffs (Contract-First, Not Full-File Pre-Reading):** The main chat runs the stronger model with full project understanding, while swarm workers and subagents (`worker_model`, `verifier_model`, `tester_model`, `reviewer_model`) start with zero conversation history and often run on smaller/faster models. Therefore, every subagent-creating skill (`/winai-execute`, `/winai-tests`, `/winai-reviewer`) MUST resolve architecture and cross-worker contracts in the main chat **before** spawning workers/subagents—without double-reading entire implementation files:
  - **Contract-First Discovery (No Double Full-File Reads):** The coordinator must inspect **only** cross-worker contract boundaries, public signatures/types, symbol callers (`grep`), and targeted line ranges needed to define exact cross-worker interfaces and prevent signature mismatches. Do **not** read entire owned implementation files end-to-end in the main coordinator when a swarm worker will read and edit those exact files directly (each worker reads its own assigned files in 1 batched turn so `edit_file` matches exact on-disk text).
  - **Inline Contracts & Rules, Never Just Point:** Never tell a worker/subagent `"see phase-XX.md"`, `"follow DesignSystem.md"`, `"check existing types"`, or `"run commands from context.md"`. Always paste the exact goal, verbatim relevant spec/acceptance criteria, verbatim `winai/memory.md` rules, exact cross-worker contracts/signatures/import paths, relevant design/theme tokens, written visual descriptions of referenced images, and deterministic file-by-file instructions directly into the brief/prompt.
  - **No Guesswork Left to Workers:** A lower-tier worker/subagent should be able to execute deterministically from its brief—reading only its own assigned files in parallel batches—without guessing types, wandering through unrelated folders, or inventing architecture.
- **Design System, Theme Style Guides & Page Designs (`winai/design/`):** Document core design system rules and changes in `winai/design/DesignSystem.md`, white/light theme styling in `winai/design/StyleGuideWhiteTheme.md`, and dark theme styling in `winai/design/StyleGuideDarkTheme.md`. A user may populate only one theme file or both. Users can also place page-specific design assets (HTML/code mockups, images, screenshots, SVGs, notes, etc., organized directly or inside nested subfolders per page) under `winai/design/pages/`. `/winai-spec`, `/winai-task`, `/winai-execute`, `/winai-reviewer`, and `/winai-architect` must consult `winai/design/DesignSystem.md`, whichever theme style guide(s) apply (white only, dark only, or **both** when the app supports both themes), and any matching page folders/files under `winai/design/pages/` for the pages in scope—updating the relevant design/theme markdown file(s) when intentional design/theme changes are made, and never deleting or overwriting user-supplied files inside `winai/design/pages/`. `/winai-archive` MUST NEVER archive or move `winai/design/` (including `winai/design/pages/`).
- **Reference Images:** Store screenshots and visual references inside `winai/ref-image/` and link them from `winai/roadmap.md` (`Reference Images: [./ref-image/<file>]`), phase specs (`../ref-image/<file>`), backlog entries (`./ref-image/<file>`), task entries (`./ref-image/<file>`), or bug entries (`./ref-image/<file>`). When referenced images exist during `/winai-execute`, inspect and use them as visual guidance.
- **Output Summarization (`winai/settings.md` → `summarize_output`):** Before sending the final chat response in **any** primary WinAI workflow (`/winai-init`, `/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-archive`, `/winai-execute`, `/winai-tests`, `/winai-reviewer`), check `winai/settings.md`.
  - If `- [x] **summarize_output**` (checked `[x]`) is set: keep your **user-facing reply** concise and scannable (brief outcome/status, key counts, clickable links to modified/created files, pass/fail result, and next command or required question—omit verbose prose, long tables, and raw logs).
  - **Never summarize internally or in state files:** Subagents, swarm workers, and verifiers MUST always return **full, complete details** (all findings, diffs, `file:line` citations, and command outputs) to the parent/orchestrator agent, and all `winai/` files (`context.md`, `roadmap.md`, `phases/*.md`, `backlog.md`, `tasks.md`, `bugs.md`, `suggestions.md`, `design/*.md`) MUST always keep full technical detail regardless of this setting.
  - If `- [ ] **summarize_output**` is unchecked (default) or `winai/settings.md` is missing: provide normal detailed user-facing responses.
- **Daily Activity & Image Logging (`winai/settings.md` → `hold-log`):** When a workspace has `winai/` initialized and `- [x] **hold-log**` is checked (the default if the key is missing is `[x]`), **every** primary WinAI agent/workflow (`/winai-init`, `/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-archive`, `/winai-execute`, `/winai-tests`, `/winai-reviewer`) MUST append a log entry before finishing **every** turn—including intermediate turns that pause to ask clarifying questions or wait for permission to proceed (such as `/winai-spec` Stage 1 or `/winai-archive` confirmation):
  1. **Daily Folder & File (Write-Only Append):** Append directly to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` (using the current local date; automatically create `winai/logs/YYYY-MM-DD/` and start new daily files with `# Logs — YYYY-MM-DD`). Always append directly without reading previous log contents first (only check whether today's file already exists so you know whether to prepend the `# Logs — YYYY-MM-DD` header).
  2. **Attached Images:** Whenever the user attaches one or more images in a turn:
     - Save each image to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg` using the request's local `HH.MM.SS` timestamp (convert PNG/WebP to JPEG via `sips -s format jpeg` on macOS, or equivalent on other platforms, and append `-2`, `-3`, etc. if multiple images share the same timestamp).
     - Embed the image(s) in that turn's log entry using `![HH.MM.SS](./images/HH.MM.SS.jpg)`.
  3. **Exact Entry Format:**
     ```markdown
     ## YYYY-MM-DD HH:MM

     - **Request:** <Full verbatim user request>
     - **Images:** ![HH.MM.SS](./images/HH.MM.SS.jpg) *(only include when image(s) were attached)*
     - **Commands:** <Key commands run or suggested, or `None`>
     - **Response Summary:** <Concise 1–3 sentence summary of what was returned or done — aim for 1 sentence whenever possible>
     ```
  4. **Rules:**
     - If `- [ ] **hold-log**` is unchecked in `winai/settings.md`, skip logging completely (do not create or append to `winai/logs/`).
     - Treat `winai/logs/` as strictly append-only — never overwrite or delete previous entries.
     - Always record the sending date/time (`YYYY-MM-DD HH:MM`) and the full verbatim user request.
     - **Strictly Write-Only — Never Read Logs:** Treat `winai/logs/` as strictly **write-only** across all WinAI skills, swarm workers, and subagents. Never read, grep, search, or load `winai/logs/` files or images into context (even when appending today's entry) so past history never pollutes or confuses current context. Only inspect a log file if the user explicitly asks to read it.
- **Git Discipline:** Do not automatically run `git commit` or `git push` during WinAI workflows; leave commits to the user.
