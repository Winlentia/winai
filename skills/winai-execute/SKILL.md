---
name: winai-execute
description: >-
  Execute a planned WinAI phase (/winai-execute phase <N>), tracked bug (/winai-execute bug <ID>),
  or lightweight task (/winai-execute task <ID>) autonomously and idempotently in Antigravity,
  proactively parallelizing disjoint workstreams via Antigravity's swarm tool, enforcing the
  Verification Gate before updating winai/ state files, and handling post-execution /winai-tests
  and /winai-reviewer per winai/settings.md.
  Use when the user runs /winai-execute or asks to execute a WinAI phase, fix a tracked WinAI bug,
  or implement a tracked WinAI task.
---

# WinAI Execute (`/winai-execute <phase N | bug ID | task ID>`)

Route execution to a planned phase, tracked bug, or lightweight task, divide independent workstreams into an Antigravity **`swarm`** whenever 2+ disjoint streams exist (without creating unnecessary workers), pass the Verification Gate, synchronize `winai/` state files, and handle post-execution `/winai-tests` and `/winai-reviewer` per `winai/settings.md`.

## Constraints

- **Explicit Swarm Authorization:** This skill **explicitly instructs you to call Antigravity's `swarm` tool** whenever the target splits into 2+ disjoint workstreams. Do **not** skip `swarm` out of habit or assume "doing it directly feels faster"—if multiple independent streams exist, you MUST launch the swarm so parallel work appears and executes in the Swarm UI.
- **Right-Sized Parallel Division (`max_workers`):** Group unchecked tasks into **cohesive, non-overlapping workstreams** capped by `max_workers` from `winai/settings.md` (default `3` if missing). Bundle small files (e.g., `<300` lines), sibling helpers/types, or tightly coupled module + test pairs into 2–3 substantial streams rather than spawning 1 fresh worker per small file (which multiplies base prompt and context-reading overhead). Only spawn 4+ workers when `max_workers` is configured higher or the phase spans genuinely large, independent subsystems. Keep same-file or strictly sequential edits together, and never spawn narrator/manager workers or a worker for a trivial edit.
- **Workspace-Aware Worker Discipline (`swarm_workspace`):**
  - When `swarm_workspace` is `share` (default): use **write-first, verify-once**. Isolated git worktrees omit gitignored local dependency directories and build caches (such as `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, or `bin/`/`obj/`). Workers in `share` mode MUST NEVER install packages, symlink or copy gitignored dependency/cache directories, or run project-wide build/typecheck/lint/test suites inside isolated worktrees—they write complete, clean code strictly from the coordinator's blueprint and report back immediately so verification runs once in the main workspace after landing.
  - When `swarm_workspace` is `inherit`: workers edit strictly non-overlapping files directly in the main workspace (sharing existing local toolchains/dependencies with zero file-copy landing overhead).
- **Strong-Orchestrator, Fine-Tuned Worker Briefs (Inline, Never Just Point):** The main chat runs the stronger model with deep knowledge of the project, while fresh swarm workers see zero conversation history and often run on smaller/faster models (`worker_model`, `verifier_model`). Do **all** codebase discovery, contract design, and ambiguity resolution in the main chat **before** spawning workers. Every worker `brief` MUST be a fine-tuned, self-contained implementation blueprint using the mandatory 8-section template in Step 2—never a vague summary and **never** lazy file pointers like `"see phase-XX.md"`, `"follow DesignSystem.md"`, or `"check existing types"`. Paste exact goals, verbatim spec/acceptance criteria, exact inspected code snippets/signatures/import paths, shared cross-worker contracts, verbatim `winai/memory.md` rules, concrete design/theme tokens, written visual descriptions of referenced images, and file-by-file instructions directly into the brief.
- **Single Verification Gate (Zero Duplicate Runs):** Never run the full Verification Gate twice back-to-back across `verifier` and the coordinator. Respect `dedicated_verifier` (`auto` | `always` | `never`, default `auto`): in `auto`, spawn a dedicated `verifier` only when 4+ authoring workers were used (for 2–3 workers, the coordinator verifies directly once). Whenever `verifier` runs and passes on the integrated workspace, the coordinator does **not** re-run the same checks unless fixing reported failures.
- **Diff-First Landing (No Full-File Re-Reads):** When inspecting or landing worker outputs, check `git diff --stat` and targeted diff hunks at cross-worker contract boundaries—never re-read entire multi-hundred-line landed files end-to-end unless diagnosing a failure or conflict.
- **Idempotent Execution:** Always skip `- [x]` tasks and resume from the first unchecked `- [ ]` item. Mark each subtask `- [x]` as soon as its work is landed so interrupted runs resume cleanly.
- **Autonomous Pacing:** Complete all unchecked `- [ ]` subtasks in the target phase, bug, or task autonomously without pausing between subtasks. Only pause if genuinely blocked (missing credentials, irreconcilable ambiguity, or destructive irreversible action).
- **Verification Gate:** Never mark the phase, bug, or task as `[x]` until relevant verification checks (build, typecheck, lint, tests) pass on the final integrated workspace. Fix any failures and re-verify before closing.
- **Master-Detail Split & Lean Bug/Task Reading:** Load only `winai/context.md`, `winai/memory.md` (if present), `winai/design/DesignSystem.md` plus applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or both when the app supports both themes), relevant page-specific assets under `winai/design/pages/` for pages in scope, and the single target phase file, single target bug entry, or single target task entry. Never bulk-load unrelated phase files, unrelated page folders, or closed `[x]` bugs/tasks.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the coordinator nor in swarm workers)—only append new entries when `hold-log` is `[x]` so historical logs never confuse execution.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.
- **Git Discipline, Commit Reminder & Copyable Next Step:** Do not run `git commit` or `git push`; leave commits to the user. At the very end of every completed `/winai-execute` run (phase, bug, or task—after any post-execution `/winai-tests` and `/winai-reviewer` steps finish or are skipped), always end your final reply with:
  1. A brief commit reminder:
     > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
  2. A **Next Step** suggestion with the exact next WinAI command in its own fenced code block (so the user can one-click copy it directly from chat—for example, the next unchecked phase, open bug, or open task, or `/winai-status` if all items are complete):
     ```text
     /winai-execute phase <next>
     ```
- **Daily Log (`hold-log` — Write-Only):** Before ending every `/winai-execute` turn (Phase, Bug, or Task), if `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
- **Post-Execution Tests → Review Pipeline:**
  - **Phases & Bugs:** Check `winai/settings.md` for `auto_run_tests` and `auto_run_review`:
    - First handle `/winai-tests` (`[x]` runs it automatically without asking; `[ ]` or missing asks via `ask_question`).
    - Second (after `/winai-tests` completes or is skipped) handle `/winai-reviewer` (`[x]` runs it automatically without asking; `[ ]` or missing asks via `ask_question`).
  - **Tasks (`task <ID>` Only):** Ignore `auto_run_tests` / `auto_run_review` and use **only** the four task-specific toggles in `winai/settings.md`:
    - First handle `/winai-tests`: if `task_disable_run_tests` is `[x]`, skip silently without asking (takes precedence over `task_auto_run_tests`); else if `task_auto_run_tests` is `[x]`, run automatically without asking; else ask via `ask_question`.
    - Second handle `/winai-reviewer`: if `task_disable_run_review` is `[x]`, skip silently without asking (takes precedence over `task_auto_run_review`); else if `task_auto_run_review` is `[x]`, run automatically without asking; else ask via `ask_question`.
  - **Prompt Format (Required on Every `ask_question` for Tests / Review):** Always include a **very short 1-sentence detail** of what was just executed plus **`WinAI Suggestion: Yes` or `WinAI Suggestion: No`** (with a brief 2–5 word reason) directly in the question text, and place `(Recommended)` first on the option matching your suggestion (`Yes` for logic, APIs, auth/security, state, bug fixes, or non-trivial UI behavior; `No` for purely cosmetic/copy/CSS/doc tweaks or already-covered trivial edits).
    - **Code Coverage on `/winai-tests` Prompts:** On every `/winai-tests` prompt, also include the current **code coverage for the changes** (e.g., `Coverage: 90% of changed code is covered right now` if a coverage tool/flag reported it during the Verification Gate or can be read cheaply from the runner; otherwise a concise file-level ratio such as `Coverage: 2/4 changed files tested` or `Coverage: 0% (no tests for changed files yet)`). When changed code already has high passing coverage (e.g., `>= 85–90%`) with no major untested edge cases, set `WinAI Suggestion: No` and place `(Recommended)` on `"No — skip tests for now"`.

## Step 1: Parse & Route Target

Determine the target from the user's argument:
- **Phase route:** Matches `phase <N>`, `phase 0<N>`, or a phase number/filename (e.g., `phase 1`, `phase 02`, `phase-02-api`). Normalize `<N>` to two digits (`01`, `02`, ...).
- **Bug route:** Matches `bug <ID>` or `BUG-NNN` (e.g., `bug BUG-001`, `bug 1`, `BUG-003`). Normalize `<ID>` to `BUG-NNN` (zero-padded to 3 digits).
- **Task route:** Matches `task <ID>` or `TASK-NNN` (e.g., `task TASK-001`, `task 1`, `TASK-003`). Normalize `<ID>` to `TASK-NNN` (zero-padded to 3 digits).
- **Missing or ambiguous target:** Inspect `winai/roadmap.md` (find the first `[ ]` phase), open `## [ ] BUG-` headers in `winai/bugs.md`, and open `## [ ] TASK-` headers in `winai/tasks.md`, list the available open targets, and ask the user which one to execute.

---

## Step 2: Mandatory Workstream Decomposition & Swarm Launch

Immediately after loading minimal context (Route A Step 1, Route B Step 1, or Route C Step 1) and **before writing any application code**, partition all unchecked `- [ ]` subtasks by file/directory ownership and dependencies:

### Case A: 2+ Disjoint Workstreams Exist AND `swarm` Tool Is Available (MUST Use Swarm)

Whenever the unchecked tasks split into 2 or more non-overlapping file/directory ownership slices (for example: `backend/` vs. `frontend/` vs. `docker-compose.yml`; Router/Module A vs. Router/Module B vs. tests; Page/Component A vs. Page/Component B; schema/seeds vs. CLI tooling), **you MUST execute them via Antigravity `swarm`**:

1. **Read Execution Settings, Inspect Existing Source Code & Minimal Prerequisite Check:**
   - Read `winai/settings.md` (if present; parse the leading value before any `—` description and fall back to defaults when missing):
     - `max_workers`: default `3`
     - `swarm_workspace`: `share` | `inherit` (default `share`)
     - `dedicated_verifier`: `auto` | `always` | `never` (default `auto`)
     - `worker_model`: default `gemini-4-hydrogen-high` (if `inherit`, leave `model` unset)
     - `verifier_model`: default `gemini-4-hydrogen-medium` (if `inherit`, leave `model` unset)
   - **Mandatory Pre-Spawn Code Inspection (Strong-Model Discovery First):** Before calling `swarm(action: "add")`, inspect the existing source files that workers will modify, import from, or integrate with (existing types/interfaces, schemas, stores, API clients, routers, barrel exports, shared helpers, and 1–2 sibling pattern files). Do **not** push codebase discovery onto lower-tier workers—extract the exact import paths, signatures, types, and existing patterns now so you can paste them verbatim into each worker's brief.
   - Only run a tiny prerequisite step directly in your workspace if downstream workers literally cannot write code without a single shared contract/schema file. Do **not** absorb parallelizable work into a prerequisite step.
2. **Start the Swarm with Fine-Tuned, Self-Contained Briefs (Right-Sized Parallelism):**
   - Call `swarm(action: "title", title: "WinAI Phase <NN>: <Short Title>")` (or `"WinAI <BUG-ID> Fix"` / `"WinAI <TASK-ID>: <Short Title>"`).
   - Group disjoint subtasks into **2 to `max_workers` cohesive workstreams** (bundle sibling/small `<300`-line files or tightly coupled module + test pairs together; only exceed `max_workers` if the phase spans genuinely large, independent subsystems) and call `swarm(action: "add", ...)` **in parallel**:
     - Use concise lowercase worker names matching each cohesive slice (e.g., `backend-api`, `frontend-ui`, `cli-and-config`).
     - **Workspace (`swarm_workspace`):**
       - If `share`: pass `workspace: "share"` so each worker writes in an isolated working copy. **Fallback:** If `workspace: "share"` fails (for example, in a non-git folder), retry with `workspace: "inherit"` while enforcing strict disjoint file ownership.
       - If `inherit`: pass `workspace: "inherit"` so workers edit non-overlapping files directly in the main workspace with existing local toolchains/dependencies.
     - **Model:** pass `model: <worker_model>` (or omit if `inherit`). If the configured model is not found, deprecated, unavailable, or out of quota in Antigravity, automatically fall back to `inherit` (retry with `model` unset) and tell the user in one line.
   - **Mandatory Structured Worker `brief` Template (Required for Every Worker — Inline, Never Just Point):**
     Fresh workers see zero conversation history and may run on lower-tier models. Never write `"see phase-XX.md"` or `"follow DesignSystem.md"`—paste the concrete details directly into every brief using all 8 sections below:
     1. **`## 1. Overall Goal & Context`** — What the full phase/bug/task accomplishes, how this worker's slice fits into the whole feature, and any relevant non-goals.
     2. **`## 2. Assigned Subtasks (Verbatim)`** — Copy the exact `- [ ]` subtasks this worker owns verbatim.
     3. **`## 3. Owned Files & Hard Boundaries`** — Exact workspace-relative file paths to create or modify, plus explicit do-not-touch boundaries (strictly disjoint across workers; never edit sibling workers' files or anything inside `winai/`—the coordinator exclusively owns `winai/`—and never read or search `winai/logs/`).
     4. **`## 4. Verbatim Spec & Acceptance Criteria`** — Paste the relevant Technical Specification, behavior rules, and acceptance criteria from the phase/bug/task file verbatim (never compress complex requirements into a 1-line paraphrase).
     5. **`## 5. Existing Code Context & Shared Cross-Worker Contracts`** — Paste exact inspected code snippets, existing type/interface definitions, import paths, helper signatures, and router/store registration patterns this worker needs, PLUS exact cross-worker contracts (exported symbol names, route URLs, request/response payloads, prop types, DB/data fields) that parallel workers produce or consume so streams integrate with zero mismatches.
     6. **`## 6. File-by-File Implementation Blueprint`** — Concrete, deterministic instructions for **each** owned file: what to create/modify, exact exports, state transitions, loading/empty/error states, validation rules, and specific edge cases to handle so the worker never has to guess architecture.
     7. **`## 7. Mandatory Rules, Design Tokens & Visual Notes`** — Paste all active project rules from `winai/memory.md` verbatim (if present), relevant conventions from `winai/context.md`, exact styling/token values from `winai/design/DesignSystem.md` and the applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`, or both if dual-theme), plus exact `winai/design/pages/...` and `winai/ref-image/...` paths **alongside your written description of the exact layout, colors, spacing, and UI states shown in those visuals** (so even weaker vision/text models match them accurately).
     8. **`## 8. Execution & Reporting Rules`** — Include the exact workspace rule:
        - **When `workspace: "share"`:** *"Write-first mode in an isolated git worktree: gitignored local dependency/cache folders (e.g., `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, `bin/`/`obj/`) are intentionally absent. Do NOT install packages, create/symlink dependency or cache directories, or run project-wide build/typecheck/lint/test suites here. Write complete, clean code strictly matching the blueprint and report back immediately; the coordinator will land all files and run the Verification Gate once in the main workspace."*
        - **When `workspace: "inherit"`:** *"Touch ONLY your owned file paths. Do not run heavy project-wide test/build suites concurrently while sibling workers are mid-edit (at most a fast targeted file check if conflict-free), and report back once all owned files are complete."*
        - **Always include:** *"Return a full, detailed report (exact files changed, exported contracts implemented, edge cases handled, and any assumptions or caveats) to the coordinator—even if `summarize_output` is `[x]` in `winai/settings.md`."*
   - **Pre-Flight Completeness Check (Mandatory Before Calling `swarm(action: "add")`):** Before spawning, verify every worker brief has all 8 sections concretely filled, zero `"TBD"` placeholders, zero lazy `"see <doc>"` pointers without inlined content, and 100% disjoint file ownership across workers.
   - Immediately after `swarm(action: "add")` calls succeed, write `<appDataDir>/brain/<conversation-id>/.system_generated/swarm/plan.json` (containing `goal`, `tasks`, and `threads`) so the Swarm UI Overview renders cleanly.
3. **Wait Reactively, Diff-First Land Work, Update Checkboxes, and Clean Up:**
   - Stop calling tools after spawning authoring workers and writing `plan.json` so the system wakes you reactively as workers finish—never poll in a loop.
   - When each authoring worker completes:
     1. **Land & Inspect via Diff Only:**
        - If `workspace: "share"` was used: **land (merge/copy) its owned files into your main workspace FIRST**—never call `swarm(action: "kill")` before landing, because `kill` permanently deletes its worktree.
        - If `workspace: "inherit"` was used: files are already in your main workspace (no copy step needed).
        - Verify landed changes concisely with `git diff --stat` (and targeted `git diff` hunks only at cross-worker boundaries). Do **not** re-read entire multi-hundred-line files end-to-end unless diagnosing a conflict or failure.
     2. Immediately mark that worker's completed `- [ ]` subtasks as `- [x]` in `winai/phases/phase-<NN>-*.md`, `winai/bugs.md`, or `winai/tasks.md`.
     3. Call `swarm(action: "kill", name: "<worker>")` once its work is landed cleanly.
   - If a small cross-stream integration glue edit depends on multiple workers' outputs, apply it directly in the coordinator workspace now.
4. **Run the Consolidated Verification Gate Exactly Once (`dedicated_verifier`):**
   - **Coordinator Direct Verification (`dedicated_verifier: never`, or `auto` with 2–3 authoring workers):** Do **not** spawn a `verifier` worker. Run the Verification Gate **once** directly on the integrated main workspace (where local dependencies/caches already live).
   - **Dedicated `verifier` Worker (`dedicated_verifier: always`, or `auto` with 4+ authoring workers):** Spawn `swarm(action: "add", name: "verifier", model: <verifier_model>, workspace: "inherit", brief: "...")` **after** all authoring files are landed in the main workspace (if `<verifier_model>` is not found, deprecated, unavailable, or out of quota, automatically fall back to `inherit` with `model` unset and tell the user in one line). Because `verifier_model` is typically a smaller/faster model, its `brief` MUST be fully self-contained (never `"run commands from context.md"`):
     - **Hard Rule:** Strictly read-only—never edit, create, or delete any file, and never read or search `winai/logs/`.
     - **Exact Commands to Run (Copy-Pasted):** Paste the exact Build, Typecheck, Lint, Test, and Smoke shell commands from `winai/context.md` and the target phase/bug/task spec.
     - **Landed Files & Acceptance Criteria:** List every landed/modified file path, paste the exact acceptance criteria from the target phase/bug/task, and paste all active rules from `winai/memory.md` (if present) so `verifier` checks `git diff` against them.
     - **Required Report Format:** Return full, uncondensed results for every command (exact command, exit code, and full error/failure output if non-zero) plus a Pass/Fail checklist per acceptance criterion and `winai/memory.md` rule.
     Once `verifier` finishes, call `swarm(action: "kill", name: "verifier")`.
   - **Zero Duplicate Runs:** When `verifier` passes all checks, do **not** re-run the identical Verification Gate commands as coordinator. Only run fix + re-verify steps if a check fails.

### Case B: Single Non-Splittable Stream (Direct Execution — No Swarm)

Execute tasks directly without calling `swarm` **only** when:
- The `swarm` tool is unavailable in this session, OR
- All remaining unchecked tasks are genuinely non-splittable (only 1 small task remains, every remaining task edits the same file, or every task strictly depends on the previous task's output).

State in one brief sentence why execution is single-stream (e.g., *"Executing directly: all 3 subtasks edit `auth.py` sequentially"*), then implement each `- [ ]` task sequentially and mark each `- [x]` immediately upon completion.

---

## Route A: Execute Phase (`phase <N>`)

### 1. Load Minimal Context

- Read `winai/context.md` (if present) for stack, conventions, and verification commands.
- Read `winai/memory.md` (if present) and treat every non-comment rule in it as a mandatory, persistent constraint throughout implementation, worker briefs, and verification.
- Read `winai/design/DesignSystem.md` (if present) and the applicable theme style guide(s)—`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes—so all UI, styling, and theme work adheres to the documented design system.
- Check `winai/design/pages/` (including subfolders) for any page-specific design assets (HTML/code mockups, images, screenshots, notes) matching the target phase's `Related Pages` / UI scope, and inspect relevant files as design guidance (never modifying or deleting files in `winai/design/pages/`).
- Locate and read `winai/phases/phase-<NN>-*.md`. If the file does not exist, inform the user and suggest running `/winai-spec` first.
- Check **both** the target phase's `Reference Images` field in `winai/roadmap.md` and the `## Reference Images` section of `winai/phases/phase-<NN>-*.md` (verifying whether referenced files exist in `winai/ref-image/`). If any reference images exist there, open and inspect them before implementing and use them as visual/design guidance throughout execution and acceptance verification.
- Check `winai/roadmap.md` for phase status and prerequisites:
  - If the phase is already `[x]` and has no remaining `[ ]` subtasks, report that it is already complete and stop (unless the user explicitly asked to re-run specific tasks).
  - If prerequisite phases listed in the phase spec are still `[ ]`, warn the user and confirm before proceeding.

### 2. Implement Remaining Subtasks (Swarm-First Decomposition)

- Identify all unchecked `- [ ]` tasks in `winai/phases/phase-<NN>-*.md` (skip all `- [x]` tasks).
- Apply **Step 2 (Mandatory Workstream Decomposition & Swarm Launch)** to run disjoint streams in a `swarm` (or directly if genuinely single-stream).
- If implementation reveals a minor adjustment needed in the spec, note it briefly in the phase file's execution notes without expanding scope beyond the phase goals.

### 3. Run Verification Gate (Once — No Duplicate Runs)

- If a dedicated `verifier` worker already ran and passed all Verification Gate checks on the final integrated workspace in Step 2.4, record its results directly—do **not** re-run the same commands again.
- Otherwise, run all commands listed under the phase file's **Verification Criteria** plus applicable build, typecheck, lint, and test commands from `winai/context.md` once on the final integrated workspace.
- If any check fails:
  1. Diagnose and fix the failure.
  2. Re-run the checks until every applicable check passes.
- If no automated checks are configured in the project, run the closest available validation (compile/syntax/smoke check) and record exactly what was verified.

### 4. Close Phase, Sync State & Post-Execution Prompts (`/winai-tests` → `/winai-reviewer`)

Only after all subtasks are `- [x]` and the Verification Gate passes:
1. In `winai/phases/phase-<NN>-*.md`, set **Status** to `Completed` and append a brief `## Verification Results` summary (commands run + pass status).
2. In `winai/roadmap.md`, change the corresponding Phase `<NN>` checkbox from `- [ ]` to `- [x]`.
3. If the phase introduced or updated design system tokens, styling rules, or theme palettes, update `winai/design/DesignSystem.md` and/or the relevant theme style guide (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`) so all design system changes stay documented there.
4. If the phase changed core dependencies, folder structure, or verification commands, either update those lines in `winai/context.md` or recommend running `/winai-init`.
5. Summarize completion to the user (with links to the updated phase file, `winai/roadmap.md`, modified application files, execution mode used, and verification output).
6. **Step 6A — Run or Ask `/winai-tests` First:** Read `winai/settings.md` (if present):
   - If `- [x] **auto_run_tests**` is checked: tell the user in one line that `/winai-tests phase <NN>` is starting automatically per `winai/settings.md`, and immediately read and execute the `winai-tests` skill targeting Phase `<NN>` (Mode 2).
   - Otherwise (`[ ]` or missing): call `ask_question` with:
     - Question: `"Phase <NN>: <Very short 1-sentence detail of what was executed>. Coverage: <X% on changed files | N/M changed files tested>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-tests phase <NN> now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-tests phase <NN> now"`, `"No — skip tests for now"`
       - When `No`: `"(Recommended) No — skip tests for now"`, `"Yes — run /winai-tests phase <NN> now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-tests` skill targeting Phase `<NN>`.
7. **Step 6B — Run or Ask `/winai-reviewer` Second (after `/winai-tests` completes, or right away if tests were skipped):** Read `winai/settings.md` (if present):
   - If `- [x] **auto_run_review**` is checked: tell the user in one line that `/winai-reviewer` is starting automatically per `winai/settings.md`, and immediately read and execute the `winai-reviewer` skill targeting Phase `<NN>`'s modified files (plus any test/fix files modified during Step 6A), writing findings to `winai/suggestions.md` without modifying code.
   - Otherwise (`[ ]` or missing): call `ask_question` with:
     - Question: `"Phase <NN>: <Very short 1-sentence detail of what was executed>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-reviewer (Edge Case, Bug & Security) now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-reviewer now"`, `"No — skip review for now"`
       - When `No`: `"(Recommended) No — skip review for now"`, `"Yes — run /winai-reviewer now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-reviewer` skill targeting Phase `<NN>`'s modified files (plus any files changed during Step 6A), writing findings to `winai/suggestions.md` without modifying code.
8. **Final Commit Reminder & Copyable Next Step:** Once Steps 6A and 6B are finished (or skipped), check `winai/roadmap.md` for the next unchecked `[ ]` phase (e.g., Phase `<NN+1>`) and end your final response with:
   > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.

   Followed by a **Next Step** line and the exact next command in a fenced code block so the user can copy it with one click (e.g., `/winai-execute phase <next>`, or `/winai-status` / `/winai-spec` if all phases are complete):
   ```text
   /winai-execute phase <next>
   ```

---

## Route B: Execute Bug (`bug <ID>`)

### 1. Load Minimal Context

- Read `winai/context.md` (if present) for stack, conventions, and verification commands.
- Read `winai/memory.md` (if present) and treat every non-comment rule in it as a mandatory, persistent constraint throughout the fix, worker briefs, and verification.
- Read `winai/design/DesignSystem.md` (if present) and the applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes) when the bug touches UI, layout, or styling so the fix adheres to the design system (and update the relevant design/theme file if the fix intentionally modifies design rules). Also check `winai/design/pages/` (including subfolders) for any page-specific design assets matching affected pages.
- Locate the target `## [ ] BUG-<NNN>:` (or `## [x] BUG-<NNN>:`) section in `winai/bugs.md` without loading unrelated closed `[x]` bug entries.
- Check the bug entry's **Reference Images** field (and verify whether referenced files exist in `winai/ref-image/`). If any reference images exist there, open and inspect them before fixing so you understand the exact visual/UI symptom and verify the fix resolves what is shown.
- If the bug ID does not exist, report the error and list open bug IDs.
- If the bug is already marked `## [x]` and all Fix Tasks are `- [x]`, report that it is already resolved and stop (unless the user explicitly asks to reopen it).

### 2. Confirm Root Cause & Implement Fix Tasks

- Inspect the `Affected Files` and verify the `Root Cause Hypothesis` against the current code. If the actual root cause differs from the hypothesis, adapt the fix cleanly and document the actual root cause in `Resolution`.
- Apply **Step 2 (Mandatory Workstream Decomposition & Swarm Launch)**: localized single-area bugs run directly (Case B); multi-subsystem bugs spanning 2+ disjoint areas (e.g., independent backend fix + frontend fix) run via `swarm` (Case A).
- Mark each `- [ ]` Fix Task as `- [x]` in `winai/bugs.md` as it completes.
- Add or update a regression test covering the bug whenever the project has a test suite.

### 3. Run Verification Gate (Once — No Duplicate Runs)

- If a dedicated `verifier` worker already ran and passed all checks on the integrated workspace in Step 2.4, record its results directly without re-running them.
- Otherwise, run the bug's **Verification** check plus relevant build, typecheck, lint, and test commands from `winai/context.md` once on the integrated workspace.
- If any check fails, fix the issue and re-run until all checks pass.

### 4. Close Bug, Record Resolution & Post-Execution Prompts (`/winai-tests` → `/winai-reviewer`)

Only after all Fix Tasks are `- [x]` and the Verification Gate passes:
1. In `winai/bugs.md`, change the bug's heading from `## [ ] BUG-<NNN>:` to `## [x] BUG-<NNN>:`.
2. Replace `Resolution: Pending` with a concise structured resolution:
   - **Root Cause:** Confirmed root cause of the bug.
   - **Fix Summary:** Brief explanation of the fix applied.
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
3. Summarize completion to the user (with a link to `winai/bugs.md`, modified files, and verification summary).
4. **Step 4A — Run or Ask `/winai-tests` First:** Read `winai/settings.md` (if present):
   - If `- [x] **auto_run_tests**` is checked: tell the user in one line that `/winai-tests` is starting automatically per `winai/settings.md`, and immediately read and execute the `winai-tests` skill scoped to `BUG-<NNN>`'s modified files and fix behavior (Mode 2/3).
   - Otherwise (`[ ]` or missing): call `ask_question` with:
     - Question: `"BUG-<NNN>: <Very short 1-sentence detail of what was fixed>. Coverage: <X% on changed files | N/M changed files tested>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-tests now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-tests now"`, `"No — skip tests for now"`
       - When `No`: `"(Recommended) No — skip tests for now"`, `"Yes — run /winai-tests now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-tests` skill scoped to `BUG-<NNN>`'s modified files and fix behavior.
5. **Step 4B — Run or Ask `/winai-reviewer` Second (after `/winai-tests` completes, or right away if tests were skipped):** Read `winai/settings.md` (if present):
   - If `- [x] **auto_run_review**` is checked: tell the user in one line that `/winai-reviewer` is starting automatically per `winai/settings.md`, and immediately read and execute the `winai-reviewer` skill targeting `BUG-<NNN>`'s modified files (plus any test/fix files modified during Step 4A), writing findings to `winai/suggestions.md` without modifying code.
   - Otherwise (`[ ]` or missing): call `ask_question` with:
     - Question: `"BUG-<NNN>: <Very short 1-sentence detail of what was fixed>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-reviewer (Edge Case, Bug & Security) now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-reviewer now"`, `"No — skip review for now"`
       - When `No`: `"(Recommended) No — skip review for now"`, `"Yes — run /winai-reviewer now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-reviewer` skill targeting `BUG-<NNN>`'s modified files (plus any files changed during Step 4A), writing findings to `winai/suggestions.md` without modifying code.
6. **Final Commit Reminder & Copyable Next Step:** Once Steps 4A and 4B are finished (or skipped), scan open `## [ ] BUG-` headers in `winai/bugs.md` (or fall back to the next `[ ]` phase in `winai/roadmap.md` / `/winai-status` if no open bugs remain) and end your final response with:
   > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.

   Followed by a **Next Step** line and the exact next command in a fenced code block so the user can copy it with one click (e.g., `/winai-execute bug BUG-<next>`, `/winai-execute phase <next>`, or `/winai-status`):
   ```text
   /winai-execute bug BUG-<next>
   ```

---

## Route C: Execute Task (`task <ID>`)

### 1. Load Minimal Context

- Read `winai/context.md` (if present) for stack, conventions, and verification commands.
- Read `winai/memory.md` (if present) and treat every non-comment rule in it as a mandatory, persistent constraint throughout implementation, worker briefs, and verification.
- Read `winai/design/DesignSystem.md` (if present) and the applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes) when the task touches UI, layout, or styling so the change adheres to the design system (and update the relevant design/theme file if the task intentionally modifies design rules). Also check `winai/design/pages/` (including subfolders) for any page-specific design assets matching the task's `Related Pages`.
- Locate the target `## [ ] TASK-<NNN>:` (or `## [x] TASK-<NNN>:`) section in `winai/tasks.md` without loading unrelated completed `[x]` task entries.
- Check the task entry's **Reference Images** field (and verify whether referenced files exist in `winai/ref-image/`). If any reference images exist there, open and inspect them before implementing so you match the visual guidance accurately.
- If `winai/tasks.md` or the task ID does not exist, report the error and list open task IDs (or suggest running `/winai-task`).
- If the task is already marked `## [x]` and all Tasks are `- [x]`, report that it is already complete and stop (unless the user explicitly asks to reopen it).

### 2. Implement Task Subtasks

- Inspect the `Target Files` and apply **Step 2 (Mandatory Workstream Decomposition & Swarm Launch)**: localized small UI/feature tasks typically run directly (Case B); tasks spanning 2+ genuinely disjoint file/directory streams run via `swarm` (Case A).
- Mark each `- [ ]` subtask as `- [x]` in `winai/tasks.md` as it completes.

### 3. Run Verification Gate (Once — No Duplicate Runs)

- If a dedicated `verifier` worker already ran and passed all checks on the integrated workspace in Step 2.4, record its results directly without re-running them.
- Otherwise, run the task's **Verification** check plus relevant build, typecheck, lint, or smoke checks from `winai/context.md` once on the integrated workspace.
- If any check fails, fix the issue and re-run until all checks pass.

### 4. Close Task, Record Outcome & Task-Specific Post-Execution Controls

Only after all subtasks are `- [x]` and the Verification Gate passes:
1. In `winai/tasks.md`, change the task's heading from `## [ ] TASK-<NNN>:` to `## [x] TASK-<NNN>:`.
2. Replace `Outcome: Pending` with a concise structured summary:
   - **Summary:** Brief explanation of what was implemented.
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
3. If the task intentionally updated design system tokens, styling rules, or theme palettes, update `winai/design/DesignSystem.md` and/or `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`.
4. Summarize completion to the user (with a link to `winai/tasks.md`, modified files, and verification summary).
5. **Step 4A — Task Tests (`task_disable_run_tests` / `task_auto_run_tests` ONLY):** Read `winai/settings.md` (if present; do **not** read `auto_run_tests` here—only the task-specific toggles apply):
   - If `- [x] **task_disable_run_tests**` is checked: skip `/winai-tests` silently without asking (takes precedence even if `task_auto_run_tests` is also checked).
   - Else if `- [x] **task_auto_run_tests**` is checked: tell the user in one line that `/winai-tests` is starting automatically per `winai/settings.md` (`task_auto_run_tests`), and immediately read and execute the `winai-tests` skill scoped to `TASK-<NNN>`'s modified files and behavior (Mode 2/3).
   - Otherwise (both `[ ]` or missing): call `ask_question` with:
     - Question: `"TASK-<NNN>: <Very short 1-sentence detail of what was executed>. Coverage: <X% on changed files | N/M changed files tested>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-tests now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-tests now"`, `"No — skip tests for now"`
       - When `No`: `"(Recommended) No — skip tests for now"`, `"Yes — run /winai-tests now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-tests` skill scoped to `TASK-<NNN>`'s modified files and behavior.
6. **Step 4B — Task Review (`task_disable_run_review` / `task_auto_run_review` ONLY — after Step 4A completes or is skipped):** Read `winai/settings.md` (if present; do **not** read `auto_run_review` here—only the task-specific toggles apply):
   - If `- [x] **task_disable_run_review**` is checked: skip `/winai-reviewer` silently without asking (takes precedence even if `task_auto_run_review` is also checked).
   - Else if `- [x] **task_auto_run_review**` is checked: tell the user in one line that `/winai-reviewer` is starting automatically per `winai/settings.md` (`task_auto_run_review`), and immediately read and execute the `winai-reviewer` skill targeting `TASK-<NNN>`'s modified files (plus any test/fix files modified during Step 4A), writing findings to `winai/suggestions.md` without modifying code.
   - Otherwise (both `[ ]` or missing): call `ask_question` with:
     - Question: `"TASK-<NNN>: <Very short 1-sentence detail of what was executed>. WinAI Suggestion: <Yes | No> (<brief reason>). Run /winai-reviewer (Edge Case, Bug & Security) now?"`
     - Options (put `(Recommended)` first on the option matching `WinAI Suggestion: Yes` or `No`):
       - When `Yes`: `"(Recommended) Yes — run /winai-reviewer now"`, `"No — skip review for now"`
       - When `No`: `"(Recommended) No — skip review for now"`, `"Yes — run /winai-reviewer now"`
     - If the user chooses **Yes**, immediately read and execute the `winai-reviewer` skill targeting `TASK-<NNN>`'s modified files (plus any files changed during Step 4A), writing findings to `winai/suggestions.md` without modifying code.
7. **Final Commit Reminder & Copyable Next Step:** Once Steps 4A and 4B are finished (or skipped), scan open `## [ ] TASK-` headers in `winai/tasks.md` (or fall back to the next `[ ]` phase in `winai/roadmap.md` / `/winai-status` if no open tasks remain) and end your final response with:
   > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.

   Followed by a **Next Step** line and the exact next command in a fenced code block so the user can copy it with one click (e.g., `/winai-execute task TASK-<next>`, `/winai-execute phase <next>`, or `/winai-status`):
   ```text
   /winai-execute task TASK-<next>
   ```
