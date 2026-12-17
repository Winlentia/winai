---
name: winai-execute
description: >-
  Execute a planned WinAI phase (/winai-execute phase <N>), tracked bug (/winai-execute bug <ID>),
  or lightweight task (/winai-execute task <ID>) autonomously and idempotently in Antigravity,
  proactively parallelizing disjoint workstreams via Antigravity's swarm tool, enforcing the
  Verification Gate before updating winai/ state files, recording an Execution Manifest
  (Base Ref, Modified Files, Tests/Review check status), and providing copyable fresh-chat
  /winai-tests and /winai-reviewer commands without in-chat chaining.
  Use when the user runs /winai-execute or asks to execute a WinAI phase, fix a tracked WinAI bug,
  or implement a tracked WinAI task.
---

# WinAI Execute (`/winai-execute <phase N | bug ID | task ID>`)

Route execution to a planned phase, tracked bug, or lightweight task, divide independent workstreams into an Antigravity **`swarm`** whenever 2+ disjoint streams exist (without creating unnecessary workers), pass the Verification Gate, record the Execution Manifest in `winai/` state files, and end cleanly with copyable fresh-chat `/winai-tests`, `/winai-reviewer`, and next-step commands.

## Constraints

- **Explicit Swarm Authorization:** This skill **explicitly instructs you to call Antigravity's `swarm` tool** whenever the target splits into 2+ disjoint workstreams. Do **not** skip `swarm` out of habit or assume "doing it directly feels faster"—if multiple independent streams exist, you MUST launch the swarm so parallel work appears and executes in the Swarm UI.
- **Right-Sized Parallel Division (`max_workers`):** Group unchecked tasks into **cohesive, non-overlapping workstreams** capped by `max_workers` from `winai/settings.md` (default `3` if missing). Bundle small files (e.g., `<300` lines), sibling helpers/types, or tightly coupled module + test pairs into 2–3 substantial streams rather than spawning 1 fresh worker per small file (which multiplies base prompt and context-reading overhead). Only spawn 4+ workers when `max_workers` is configured higher or the phase spans genuinely large, independent subsystems. Keep same-file or strictly sequential edits together, and never spawn narrator/manager workers or a worker for a trivial edit.
- **Workspace-Aware Worker Discipline (`swarm_workspace`):**
  - When `swarm_workspace` is `share` (default): use **write-first, verify-once**. Isolated git worktrees omit gitignored local dependency directories and build caches (such as `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, or `bin/`/`obj/`). Workers in `share` mode MUST NEVER install packages, symlink or copy gitignored dependency/cache directories, invoke compilers or interpreters (`swift -e`, `node`, `python`, `xcodebuild`, `swift test`, etc.), or run project-wide build/typecheck/lint/test suites inside isolated worktrees—they write complete, clean code strictly from the coordinator's blueprint and report back immediately so verification runs once in the main workspace after landing.
  - When `swarm_workspace` is `inherit`: workers edit strictly non-overlapping files directly in the main workspace (sharing existing local toolchains/dependencies with zero file-copy landing overhead).
- **Strong-Orchestrator, Fine-Tuned Worker Briefs (Contract-First, Not Full-File Pre-Reading):** The main chat runs the stronger model with deep knowledge of the project, while fresh swarm workers see zero conversation history and often run on smaller/faster models (`worker_model`, `verifier_model`). Resolve architecture, cross-worker contracts, and ambiguities in the main chat **before** spawning workers—inspecting **only** cross-worker contract boundaries, public signatures/types, symbol callers (`grep`), and targeted line ranges rather than reading entire owned implementation files end-to-end (each worker reads its own assigned files directly in 1 batched turn so `edit_file` matches exact on-disk text). Every worker `brief` MUST be a fine-tuned, self-contained implementation blueprint using the mandatory 8-section template in Step 2—never a vague summary and **never** lazy file pointers like `"see phase-XX.md"`, `"follow DesignSystem.md"`, or `"check existing types"`. Paste exact goals, verbatim spec/acceptance criteria, exact cross-worker contracts/signatures/import paths, verbatim `winai/memory.md` rules, concrete design/theme tokens, written visual descriptions of referenced images, and deterministic file-by-file blueprints directly into the brief.
- **Single Verification Gate (Zero Duplicate Runs):** Never run the full Verification Gate twice back-to-back across `verifier` and the coordinator. Respect `dedicated_verifier` (`auto` | `always` | `never`, default `auto`): in `auto`, spawn a dedicated `verifier` only when 4+ authoring workers were used (for 2–3 workers, the coordinator verifies directly once). Whenever `verifier` runs and passes on the integrated workspace, the coordinator does **not** re-run the same checks unless fixing reported failures.
- **Diff-First Landing (No Full-File Re-Reads):** When inspecting or landing worker outputs, check `git diff --stat` and targeted diff hunks at cross-worker contract boundaries—never re-read entire multi-hundred-line landed files end-to-end unless diagnosing a failure or conflict.
- **Idempotent Execution:** Always skip `- [x]` tasks and resume from the first unchecked `- [ ]` item. Mark each subtask `- [x]` as soon as its work is landed so interrupted runs resume cleanly.
- **Autonomous Pacing:** Complete all unchecked `- [ ]` subtasks in the target phase, bug, or task autonomously without pausing between subtasks. Only pause if genuinely blocked (missing credentials, irreconcilable ambiguity, or destructive irreversible action).
- **Verification Gate:** Never mark the phase, bug, or task as `[x]` until relevant verification checks (build, typecheck, lint, tests) pass on the final integrated workspace. Fix any failures and re-verify before closing.
- **Master-Detail Split & Lean Bug/Task Reading:** Load only `winai/context.md`, `winai/memory.md` (if present), `winai/design/DesignSystem.md` plus applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or both when the app supports both themes), relevant page-specific assets under `winai/design/pages/` for pages in scope, and the single target phase file, single target bug entry, or single target task entry. Never bulk-load unrelated phase files, unrelated page folders, or closed `[x]` bugs/tasks.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the coordinator nor in swarm workers)—only append new entries when `hold-log` is `[x]` so historical logs never confuse execution.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.
- **Decoupled Fresh-Chat Checks & Execution Manifest (No In-Chat Chaining):**
  - Context and token savings are top priority: **never** chain `/winai-tests` or `/winai-reviewer` inside the same `/winai-execute` conversation, and **never** prompt via `ask_question` to run them in-session.
  - Keep `winai/settings.md` parsing resilient: if an older project's `winai/settings.md` still contains legacy post-execute checkboxes (`auto_run_tests`, `auto_run_review`, `task_auto_run_tests`, `task_auto_run_review`, `task_disable_run_tests`, `task_disable_run_review`), ignore them silently without error.
  - **Capture `Base Ref` Before Editing Code:** At the start of `/winai-execute`, run `git rev-parse --short HEAD` (or record `None` if not a git repo) so the Execution Manifest captures an exact commit baseline even if the user commits before running `/winai-tests` or `/winai-reviewer`.
- **Git Discipline, Uniform Fresh-Chat Checks, Commit Reminder & Copyable Commands:** Do not run `git commit` or `git push`; leave commits to the user. At the very end of every completed `/winai-execute` run (Phase, Bug, or Task — identically across Routes A, B, and C), stop cleanly and end your final reply with:
  1. **Recommended Fresh-Chat Checks** (exact uniform block for Phases, Bugs, and Tasks):
     - **`Tests:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` + current coverage ratio on changed files (e.g., `0/2 changed files tested`, `2/2 changed files tested`, or `90% covered`; mark `Optional` when the executed phase/bug/task already included passing tests covering all changed files), followed by its copyable fenced command (`/winai-tests phase <NN>`, `/winai-tests bug BUG-<NNN>`, or `/winai-tests task TASK-<NNN>`).
     - **`Review:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`Recommended` for logic, state, APIs, auth/security, bug fixes, or non-trivial UI behavior; `Optional` for purely cosmetic/copy/CSS/doc tweaks), followed by its copyable fenced command (`/winai-reviewer phase <NN>`, `/winai-reviewer bug BUG-<NNN>`, or `/winai-reviewer task TASK-<NNN>`).
  2. A brief commit reminder:
     > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
  3. Copyable next-step fenced command for the next open `/winai-execute ...` (or `/winai-status` if all items are complete).
- **Daily Log (`hold-log` — Write-Only):** Before ending every `/winai-execute` turn (Phase, Bug, or Task), if `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.

## Step 1: Parse Target & Capture Base Ref

Determine the target from the user's argument:
- **Phase route:** Matches `phase <N>`, `phase 0<N>`, or a phase number/filename (e.g., `phase 1`, `phase 02`, `phase-02-api`). Normalize `<N>` to two digits (`01`, `02`, ...).
- **Bug route:** Matches `bug <ID>` or `BUG-NNN` (e.g., `bug BUG-001`, `bug 1`, `BUG-003`). Normalize `<ID>` to `BUG-NNN` (zero-padded to 3 digits).
- **Task route:** Matches `task <ID>` or `TASK-NNN` (e.g., `task TASK-001`, `task 1`, `TASK-003`). Normalize `<ID>` to `TASK-NNN` (zero-padded to 3 digits).
- **Missing or ambiguous target:** Inspect `winai/roadmap.md` (find the first `[ ]` phase), open `## [ ] BUG-` headers in `winai/bugs.md`, and open `## [ ] TASK-` headers in `winai/tasks.md`, list the available open targets, and ask the user which one to execute.
- **Capture `Base Ref` (Mandatory Before Any Code Edits):** Run `git rev-parse --short HEAD` (or record `None` if the workspace is not a git repository) before editing any application code, and retain that `<short-sha>` to write into the Execution Manifest when closing the phase, bug, or task.

---

## Step 2: Mandatory Workstream Decomposition & Swarm Launch

Immediately after loading minimal context (Route A Step 1, Route B Step 1, or Route C Step 1) and **before writing any application code**, partition all unchecked `- [ ]` subtasks by file/directory ownership and dependencies:

### Case A: 2+ Disjoint Workstreams Exist AND `swarm` Tool Is Available (MUST Use Swarm)

Whenever the unchecked tasks split into 2 or more non-overlapping file/directory ownership slices (for example: `backend/` vs. `frontend/` vs. `docker-compose.yml`; Router/Module A vs. Router/Module B vs. tests; Page/Component A vs. Page/Component B; schema/seeds vs. CLI tooling), **you MUST execute them via Antigravity `swarm`**:

1. **Read Execution Settings, Contract-First Code Inspection & Minimal Prerequisite Check:**
   - Read `winai/settings.md` (if present; parse the leading value before any `—` description and fall back to defaults when missing):
     - `max_workers`: default `3`
     - `swarm_workspace`: `share` | `inherit` (default `share`)
     - `dedicated_verifier`: `auto` | `always` | `never` (default `auto`)
     - `worker_model`: default `gemini-4-hydrogen-high` (if `inherit`, leave `model` unset)
     - `verifier_model`: default `gemini-4-hydrogen-medium` (if `inherit`, leave `model` unset)
   - **Contract-First Pre-Spawn Inspection (No Double Full-File Reads):** Before calling `swarm(action: "add")`, inspect **only** cross-worker contract boundaries, public signatures/types/interfaces, shared schemas/stores/routers/barrel exports, symbol callers (`grep`), and targeted line ranges needed to define exact cross-worker interfaces and prevent signature mismatches. Do **not** read entire owned implementation files end-to-end in the main coordinator when a swarm worker will read and edit those exact files directly—each worker reads its own assigned files in 1 batched turn so `edit_file` matches exact verbatim text on disk without paying double full-file read cost.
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
     5. **`## 5. Existing Code Context & Shared Cross-Worker Contracts`** — Paste exact cross-worker contracts (exported symbol names, public signatures/types, route URLs, request/response payloads, prop types, DB/data fields), exact import paths, helper signatures, and targeted reference snippets needed for clean integration—without dumping full bodies of owned files that this worker will read directly.
     6. **`## 6. File-by-File Implementation Blueprint`** — Concrete, deterministic instructions for **each** owned file: what to create/modify, exact exports, state transitions, loading/empty/error states, validation rules, and specific edge cases to handle so the worker never has to guess architecture.
     7. **`## 7. Mandatory Rules, Design Tokens & Visual Notes`** — Paste all active project rules from `winai/memory.md` verbatim (if present), relevant conventions from `winai/context.md`, exact styling/token values from `winai/design/DesignSystem.md` and the applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`, or both if dual-theme), plus exact `winai/design/pages/...` and `winai/ref-image/...` paths **alongside your written description of the exact layout, colors, spacing, and UI states shown in those visuals** (so even weaker vision/text models match them accurately).
     8. **`## 8. Execution & Reporting Rules`** — Include the **Batching & Zero-Wandering Rule** plus the exact workspace rule:
        - **Batching & Zero-Wandering Rule (Mandatory):**
          - *"Read all of your owned target files in **parallel batches** (1–2 turns max) instead of reading 1 file per turn."*
          - *"Do **not** run repo-wide discovery commands (`ls -la`, `find`, `rg`, `grep` sweeps across unrelated folders) — all exact owned file paths and cross-worker contracts are already provided in this brief."*
          - *"Prefer batched `edit_file(Edits: [...])` calls per file and edit multiple independent owned files in parallel in the same turn when practical."*
        - **When `workspace: "share"`:** *"Write-first mode in an isolated git worktree: gitignored local dependency/cache folders (e.g., `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, `bin/`/`obj/`) are intentionally absent. Do NOT install packages, create/symlink dependency or cache directories, invoke compilers or interpreters (`swift -e`, `node`, `python`, `xcodebuild`, `swift test`, etc.), or run project-wide build/typecheck/lint/test suites here. Write complete, clean code strictly matching the blueprint and report back immediately; the coordinator will land all files and run the Verification Gate once in the main workspace."*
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

### 4. Close Phase, Write Execution Manifest & Fresh-Chat Handoff

Only after all subtasks are `- [x]` and the Verification Gate passes:
1. In `winai/phases/phase-<NN>-*.md`, set **Status** to `Completed`, append a brief `## Verification Results` summary (commands run + pass status), and append `## Execution Manifest` with the captured `Base Ref` and exact workspace-relative modified/created files:
   ```markdown
   ## Execution Manifest

   - **Base Ref:** `<short-sha>`
   - **Executed:** YYYY-MM-DD
   - **Modified Files:**
     - `<exact workspace-relative path>`
   - **Post-Execute Checks:**
     - [ ] **Tests** (`/winai-tests phase <NN>`)
     - [ ] **Review** (`/winai-reviewer phase <NN>`)
   ```
2. In `winai/roadmap.md`, change the corresponding Phase `<NN>` checkbox from `- [ ]` to `- [x]` and add/update a single compact check line on that phase entry:
   ```markdown
     - **Checks:** Tests [ ] · Review [ ]
   ```
3. If the phase introduced or updated design system tokens, styling rules, or theme palettes, update `winai/design/DesignSystem.md` and/or the relevant theme style guide (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`) so all design system changes stay documented there.
4. If the phase changed core dependencies, folder structure, or verification commands, either update those lines in `winai/context.md` or recommend running `/winai-init`.
5. Summarize completion to the user (with links to the updated phase file, `winai/roadmap.md`, modified application files, execution mode used, and verification output).
6. **Fresh-Chat Checks, Commit Reminder & Copyable Commands (Do NOT chain `/winai-tests` or `/winai-reviewer` here):** Check `winai/roadmap.md` for the next unchecked `[ ]` phase (or `/winai-status` if all items are complete) and end your final response cleanly with the uniform handoff block:
   1. **Recommended Fresh-Chat Checks:**
      - **`Tests:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`<coverage ratio on changed files, e.g., 0/4 changed files tested or 4/4 changed files tested>`; mark `Optional` if Phase `<NN>` already included a passing test subtask covering all changed files):
        ```text
        /winai-tests phase <NN>
        ```
      - **`Review:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`Recommended` for logic, state, APIs, auth/security, or non-trivial UI behavior; `Optional` for purely cosmetic/copy/CSS/doc tweaks):
        ```text
        /winai-reviewer phase <NN>
        ```
   2. Commit reminder:
      > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
   3. Next-step copyable command:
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

### 4. Close Bug, Record Resolution Manifest & Fresh-Chat Handoff

Only after all Fix Tasks are `- [x]` and the Verification Gate passes:
1. In `winai/bugs.md`, change the bug's heading from `## [ ] BUG-<NNN>:` to `## [x] BUG-<NNN>:`.
2. Replace `Resolution: Pending` with a concise structured resolution including the Execution Manifest fields (`Base Ref`, `Modified Files`, `Checks`):
   - **Root Cause:** Confirmed root cause of the bug.
   - **Fix Summary:** Brief explanation of the fix applied.
   - **Base Ref:** `<short-sha>`
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
   - **Checks:** Tests [ ] · Review [ ]
3. Summarize completion to the user (with a link to `winai/bugs.md`, modified files, and verification summary).
4. **Fresh-Chat Checks, Commit Reminder & Copyable Commands (Do NOT chain `/winai-tests` or `/winai-reviewer` here):** Scan open `## [ ] BUG-` headers in `winai/bugs.md` (falling back to the next `[ ]` phase in `winai/roadmap.md` or `/winai-status` if no open bugs remain) and end your final response cleanly with the exact same uniform handoff block:
   1. **Recommended Fresh-Chat Checks:**
      - **`Tests:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`<coverage ratio on changed files, e.g., 0/2 changed files tested or 2/2 changed files tested>`):
        ```text
        /winai-tests bug BUG-<NNN>
        ```
      - **`Review:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`Recommended` for logic, state, APIs, auth/security, bug fixes, or non-trivial UI behavior; `Optional` for purely cosmetic/copy/CSS/doc tweaks):
        ```text
        /winai-reviewer bug BUG-<NNN>
        ```
   2. Commit reminder:
      > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
   3. Next-step copyable command:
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

### 4. Close Task, Record Outcome Manifest & Fresh-Chat Handoff

Only after all subtasks are `- [x]` and the Verification Gate passes:
1. In `winai/tasks.md`, change the task's heading from `## [ ] TASK-<NNN>:` to `## [x] TASK-<NNN>:`.
2. Replace `Outcome: Pending` with a concise structured summary including the Execution Manifest fields (`Base Ref`, `Modified Files`, `Checks`):
   - **Summary:** Brief explanation of what was implemented.
   - **Base Ref:** `<short-sha>`
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
   - **Checks:** Tests [ ] · Review [ ]
3. If the task intentionally updated design system tokens, styling rules, or theme palettes, update `winai/design/DesignSystem.md` and/or `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`.
4. Summarize completion to the user (with a link to `winai/tasks.md`, modified files, and verification summary).
5. **Fresh-Chat Checks, Commit Reminder & Copyable Commands (Do NOT chain `/winai-tests` or `/winai-reviewer` here — identical to Routes A & B):** Scan open `## [ ] TASK-` headers in `winai/tasks.md` (falling back to the next `[ ]` phase in `winai/roadmap.md` or `/winai-status` if no open tasks remain) and end your final response cleanly with the exact same uniform handoff block:
   1. **Recommended Fresh-Chat Checks:**
      - **`Tests:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`<coverage ratio on changed files, e.g., 0/2 changed files tested or 2/2 changed files tested>`):
        ```text
        /winai-tests task TASK-<NNN>
        ```
      - **`Review:`** `Recommended` or `Optional` — `<brief 2–6 word reason>` (`Recommended` for logic, state, APIs, auth/security, or non-trivial UI behavior; `Optional` for purely cosmetic/copy/CSS/doc tweaks):
        ```text
        /winai-reviewer task TASK-<NNN>
        ```
   2. Commit reminder:
      > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
   3. Next-step copyable command:
      ```text
      /winai-execute task TASK-<next>
      ```
