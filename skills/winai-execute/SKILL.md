---
name: winai-execute
description: >-
  Execute a planned WinAI phase (/winai-execute phase <N>), tracked bug (/winai-execute bug <ID>),
  or lightweight task (/winai-execute task <ID>) autonomously and idempotently in Antigravity,
  proactively parallelizing disjoint workstreams via Antigravity's swarm tool, enforcing the
  Verification Gate before updating winai/ state files, recording an Execution Manifest
  (Base Ref, Modified Files, Tests/Review check status), and running post-execute /winai-tests
  and /winai-reviewer strictly sequentially (Tests first, then Review) behind the current chat
  in fresh isolated self-subagent contexts per winai/settings.md.
  Use when the user runs /winai-execute or asks to execute a WinAI phase, fix a tracked WinAI bug,
  or implement a tracked WinAI task.
---

# WinAI Execute (`/winai-execute <phase N | bug ID | task ID>`)

Route execution to a planned phase, tracked bug, or lightweight task, divide independent workstreams into an Antigravity **`swarm`** whenever 2+ disjoint streams exist (without creating unnecessary workers), pass the Verification Gate, record the Execution Manifest in `winai/` state files, and run post-execute `/winai-tests` and `/winai-reviewer` **strictly sequentially (`Tests` → `Review`) behind the current chat** in fresh isolated `self` subagents per `winai/settings.md`.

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
- **Verification Gate:** Never mark the phase, bug, or task as `[x]` until relevant verification checks (build, typecheck, lint, tests) pass on the final integrated workspace. Fix any failures (or hung/timed-out checks) and re-verify before closing.
- **Execution & Task Timeout (`max_task_timeout`):** Read `max_task_timeout` from `winai/settings.md` (default `3m` = `180s`; strip trailing `—`, parse `<N>m`, `<N>s`, `1m30s`, or bare positive seconds). Pass non-interactive single-run flags (`--run`, `--watchAll=false`, `CI=true`, `--no-watch`) and `NotificationTimeoutSeconds: <timeout_seconds>` on every non-daemon `run_command` (preferring Antigravity's native `NotificationTimeoutSeconds` + `manage_task` over OS-dependent shell `timeout` wrappers). On command timeout: inspect via `manage_task(Action: "status")`, kill immediately via `manage_task(Action: "kill")`, allow **at most 1 smart retry** only if a concrete hang cause (e.g., watch mode or open handle) is fixed, and otherwise stop cleanly without marking `[x]`. For background `swarm` workers and behind-the-chat `invoke_subagent` runs, arm a one-shot `schedule(DurationSeconds: <timeout_seconds>, TimerCondition: "any", ...)` watchdog and inline `max_task_timeout` into child prompts/briefs per `rules/AGENTS.md`.
- **Master-Detail Split & Lean Bug/Task Reading:** Load only `winai/context.md`, `winai/memory.md` (if present), `winai/design/DesignSystem.md` plus applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or both when the app supports both themes), relevant page-specific assets under `winai/design/pages/` for pages in scope, and the single target phase file, single target bug entry, or single target task entry. Never bulk-load unrelated phase files, unrelated page folders, or closed `[x]` bugs/tasks.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the coordinator nor in swarm workers)—only append new entries when `hold-log` is `[x]` so historical logs never confuse execution.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.
- **Isolated Sequential Behind-the-Chat Post-Execute Checks & Execution Manifest:**
  - **Never Inline, Never Separate Sidebar Chats, Never Parallel Across Stages:** Context and token savings are top priority: **never** execute `/winai-tests` or `/winai-reviewer` inline inside the parent `/winai-execute` turn loop (replaying a large execution context burns unnecessary tokens), **never** spawn separate top-level sidebar conversations (`ConversationService`), and **never** run Tests and Review in parallel with each other.
  - **Always Fresh `self` Subagents, Strictly `Tests` → `Review`:** After writing the Execution Manifest (`Base Ref`, `Modified Files`, `Tests [ ] · Review [ ]`) to disk, follow **Step 3** below to resolve `winai/settings.md` toggles (or ask **once** up front via `ask_question` with WinAI's recommendation + changed-file test coverage ratio) and launch each selected/auto-enabled check in its own fresh `invoke_subagent(TypeName: "self")` context (`sees_parent_history: no`)—**Stage 1 (`Tests`) first**, waiting until it finishes and updates `Modified Files` + `Tests [x]`, and **only then Stage 2 (`Review`)** so Review also inspects newly added test files and any small app fixes applied during Tests.
  - **Capture `Base Ref` Before Editing Code:** At the start of `/winai-execute`, run `git rev-parse --short HEAD` (or record `None` if not a git repo) so the Execution Manifest captures an exact commit baseline even if the user commits before running or re-running `/winai-tests` or `/winai-reviewer`.
- **Git Discipline, Consolidated Handoff, Commit Reminder & Copyable Commands:** Do not run `git commit` or `git push`; leave commits to the user. At the very end of every completed `/winai-execute` run (after **Step 3** finishes or skips checks), end your final reply with:
  1. Execution summary + Stage 1 Tests result (if run) + Stage 2 Review result (if run), with clickable links.
  2. For any check that was **skipped** (or failed to launch as a subagent), include its exact copyable command in a fenced code block (`/winai-tests <target>` and/or `/winai-reviewer <target>`) so the user can run it anytime later.
  3. A brief commit reminder:
     > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
  4. Copyable next-step fenced command for the next open `/winai-execute ...` (or `/winai-status` if all items are complete).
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
     - `max_task_timeout`: default `3m` (`180s`; parse `<N>m` / `<N>s` / `1m30s` / bare positive seconds; invalid/missing falls back to `180s`)
     - `worker_model`: default `Gemini Helium (High)` (if `inherit`, leave `model` unset)
     - `verifier_model`: default `Gemini Helium (Medium)` (if `inherit`, leave `model` unset)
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
        - **When `workspace: "inherit"`:** *"Touch ONLY your owned file paths. Do not run heavy project-wide test/build suites concurrently while sibling workers are mid-edit (at most a fast targeted file check if conflict-free, using non-interactive flags and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` — resolved `max_task_timeout` is `<value>` = `<N>s`; if timed out, capture `manage_task(status)`, immediately `manage_task(kill)`, allow at most 1 smart retry if a clear hang cause like watch mode is fixed, otherwise report timeout), and report back once all owned files are complete."*
        - **Always include:** *"Return a full, detailed report (exact files changed, exported contracts implemented, edge cases handled, and any assumptions or caveats) to the coordinator—even if `summarize_output` is `[x]` in `winai/settings.md`."*
   - **Pre-Flight Completeness Check (Mandatory Before Calling `swarm(action: "add")`):** Before spawning, verify every worker brief has all 8 sections concretely filled, zero `"TBD"` placeholders, zero lazy `"see <doc>"` pointers without inlined content, and 100% disjoint file ownership across workers.
   - Immediately after `swarm(action: "add")` calls succeed, write `<appDataDir>/brain/<conversation-id>/.system_generated/swarm/plan.json` (containing `goal`, `tasks`, and `threads`) so the Swarm UI Overview renders cleanly.
3. **Wait Reactively (With Bounded Watchdog), Diff-First Land Work, Update Checkboxes, and Clean Up:**
   - Immediately after spawning authoring workers and writing `plan.json`, arm a one-shot watchdog timer in the same turn via `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for active WinAI swarm workers")`, then stop calling tools and wait reactively—never poll in a loop.
   - As each authoring worker completes (auto-cancelling the `"any"` timer early):
     1. **Land & Inspect via Diff Only:**
        - If `workspace: "share"` was used: **land (merge/copy) its owned files into your main workspace FIRST**—never call `swarm(action: "kill")` before landing, because `kill` permanently deletes its worktree.
        - If `workspace: "inherit"` was used: files are already in your main workspace (no copy step needed).
        - Verify landed changes concisely with `git diff --stat` (and targeted `git diff` hunks only at cross-worker boundaries). Do **not** re-read entire multi-hundred-line files end-to-end unless diagnosing a conflict or failure.
     2. Immediately mark that worker's completed `- [ ]` subtasks as `- [x]` in `winai/phases/phase-<NN>-*.md`, `winai/bugs.md`, or `winai/tasks.md`.
     3. Call `swarm(action: "kill", name: "<worker>")` once its work is landed cleanly.
     4. If sibling authoring workers are still running, re-arm a fresh `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", ...)` watchdog before stopping to wait again. Once all workers finish, cancel any leftover schedule via `manage_task(Action: "kill")`.
   - **If the Watchdog Timer Fires:** Inspect `swarm(action: "status")` (and `manage_task(Action: "list")` for stuck shell tasks). If any worker is `stopped`, errored, or `waiting` silently without reporting, land any complete files if safe (for `share`) and immediately `swarm(action: "kill", name: "<worker>")`. If a worker is actively `working` on a substantial slice and has not yet used a grace window, arm **at most 1 final grace timer** (`1 × max_task_timeout`); on a 2nd firing, unconditionally land safe work (if any), `swarm(action: "kill", name: "<worker>")`, and either finish the remaining slice directly or report blocked cleanly.
   - If a small cross-stream integration glue edit depends on multiple workers' outputs, apply it directly in the coordinator workspace now.
4. **Run the Consolidated Verification Gate Exactly Once (`dedicated_verifier`):**
   - **Coordinator Direct Verification (`dedicated_verifier: never`, or `auto` with 2–3 authoring workers):** Do **not** spawn a `verifier` worker. Run the Verification Gate **once** directly on the integrated main workspace (where local dependencies/caches already live), passing non-interactive single-run flags and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` on every verification `run_command` (on timeout: `manage_task(status)` → `manage_task(kill)` → at most 1 smart retry only if a clear hang cause like watch mode is fixed; otherwise fail cleanly without closing `[x]`).
   - **Dedicated `verifier` Worker (`dedicated_verifier: always`, or `auto` with 4+ authoring workers):** Spawn `swarm(action: "add", name: "verifier", model: <verifier_model>, workspace: "inherit", brief: "...")` **after** all authoring files are landed in the main workspace (if `<verifier_model>` is not found, deprecated, unavailable, or out of quota, automatically fall back to `inherit` with `model` unset and tell the user in one line) and arm `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for WinAI verifier")` in the same turn (using the same bounded 1-grace-window stall check if it fires). Because `verifier_model` is typically a smaller/faster model, its `brief` MUST be fully self-contained (never `"run commands from context.md"`):
     - **Hard Rule:** Strictly read-only—never edit, create, or delete any file, and never read or search `winai/logs/`.
     - **Exact Commands to Run (Copy-Pasted) & Timeout Rule:** Paste the exact Build, Typecheck, Lint, Test, and Smoke shell commands from `winai/context.md` and the target phase/bug/task spec, plus the resolved `max_task_timeout` (`<value>` = `<N>s`): pass non-interactive single-run flags (`--run`, `--watchAll=false`, `CI=true`, `--no-watch`) and `NotificationTimeoutSeconds: <N>` on every `run_command`; on timeout, capture `manage_task(Action: "status")`, immediately `manage_task(Action: "kill")`, allow at most 1 smart retry only if a watch-mode/interactive flag is added, otherwise report the timed-out command and tail output as FAILED.
     - **Landed Files & Acceptance Criteria:** List every landed/modified file path, paste the exact acceptance criteria from the target phase/bug/task, and paste all active rules from `winai/memory.md` (if present) so `verifier` checks `git diff` against them.
     - **Required Report Format:** Return full, uncondensed results for every command (exact command, exit code, and full error/failure output if non-zero) plus a Pass/Fail checklist per acceptance criterion and `winai/memory.md` rule.
     Once `verifier` finishes, call `swarm(action: "kill", name: "verifier")` and cancel any leftover watchdog timer.
   - **Zero Duplicate Runs:** When `verifier` passes all checks, do **not** re-run the identical Verification Gate commands as coordinator. Only run fix + re-verify steps if a check fails.

### Case B: Single Non-Splittable Stream (Direct Execution — No Swarm)

Execute tasks directly without calling `swarm` **only** when:
- The `swarm` tool is unavailable in this session, OR
- All remaining unchecked tasks are genuinely non-splittable (only 1 small task remains, every remaining task edits the same file, or every task strictly depends on the previous task's output).

State in one brief sentence why execution is single-stream (e.g., *"Executing directly: all 3 subtasks edit `auth.py` sequentially"*), then implement each `- [ ]` task sequentially and mark each `- [x]` immediately upon completion.

---

## Step 3: Sequential Behind-the-Chat Post-Execute Checks (Shared by Routes A, B, and C)

Run this exact step **immediately after** writing the Execution Manifest (`Base Ref`, `Modified Files`, `Tests [ ] · Review [ ]`) and closing the target phase, bug, or task. Denote `<TARGET>` as `phase <NN>`, `bug BUG-<NNN>`, or `task TASK-<NNN>`.

### 1. Resolve Policy from `winai/settings.md`

Read `winai/settings.md` (if present; missing keys default to unchecked `[ ]`):
- **For Phases (Route A) & Bugs (Route B)** — read `auto_run_tests` and `auto_run_review` ONLY (ignore `task_*` toggles):
  - `tests_policy`: `auto` if `- [x] **auto_run_tests**`, else `ask`.
  - `review_policy`: `auto` if `- [x] **auto_run_review**`, else `ask`.
- **For Tasks (Route C)** — read `task_disable_run_tests`, `task_auto_run_tests`, `task_disable_run_review`, `task_auto_run_review` ONLY (ignore `auto_run_tests` / `auto_run_review`):
  - `tests_policy`: `disabled` if `- [x] **task_disable_run_tests**` (takes precedence over `task_auto_run_tests`), else `auto` if `- [x] **task_auto_run_tests**`, else `ask`.
  - `review_policy`: `disabled` if `- [x] **task_disable_run_review**` (takes precedence over `task_auto_run_review`), else `auto` if `- [x] **task_auto_run_review**`, else `ask`.

### 2. Compute Recommendations & Ask Once Up Front (Only If Needed)

Whenever at least one of `tests_policy` or `review_policy` is `ask`, evaluate WinAI's concrete recommendation before prompting:
- **`tests_rec` (`Yes` | `No`):** `<brief 2–6 word reason>` + current changed-file test coverage ratio (e.g., `0/4 changed files tested`, `4/4 changed files tested`, or `90% covered`; recommend `No` if all changed files already have passing tests added/updated in this run or the change is purely docs/CSS/copy).
- **`review_rec` (`Yes` | `No`):** `<brief 2–6 word reason>` (`Yes` for logic, state, APIs, auth/security, bug fixes, or non-trivial UI behavior; `No` for purely cosmetic/copy/CSS/doc tweaks).

Then decide `run_tests` (`true`/`false`) and `run_review` (`true`/`false`):
- **Case 1 — Neither is `ask` (both are `auto` or `disabled`):**
  - Do **not** call `ask_question`.
  - Set `run_tests = (tests_policy == auto)` and `run_review = (review_policy == auto)`.
  - If at least one is `true`, briefly inform the user in one line what is starting automatically behind this chat per `winai/settings.md` (e.g., *"Starting Tests → Review sequentially behind this chat per `winai/settings.md`..."*).
- **Case 2 — Both are `ask`:**
  - Call `ask_question` **once** with a single concise question showing both recommendations:
    - **Question:** `"<TARGET>: <Very short 1-sentence summary of what was executed>. Tests: <Yes|No> (<brief reason>; <coverage ratio>). Review: <Yes|No> (<brief reason>). Run behind this chat?"`
    - **Options** (put `(Recommended)` first on the option matching `(tests_rec, review_rec)`):
      - `"Tests → Review (sequential behind this chat)"` *(recommended when `tests_rec=Yes, review_rec=Yes`)*
      - `"Tests only (behind this chat)"` *(recommended when `tests_rec=Yes, review_rec=No`)*
      - `"Review only (behind this chat)"` *(recommended when `tests_rec=No, review_rec=Yes`)*
      - `"Skip both for now"` *(recommended when `tests_rec=No, review_rec=No`)*
- **Case 3 — Exactly one is `ask` (the other is already `auto` or `disabled`):**
  - Call `ask_question` **once** asking only about the undecided check (noting in the question text if the other check will auto-run or is disabled per `winai/settings.md`), with `(Recommended)` on the option matching WinAI's recommendation (`Yes — run behind this chat` vs. `No — skip for now`).

### 3. Execute Selected Checks Strictly Sequentially (`Tests` First → `Review` Second)

> **Hard Rule:** Never launch Stage 1 (`Tests`) and Stage 2 (`Review`) in parallel. Never run either inline in this parent conversation. Never create separate top-level sidebar conversations via `ConversationService`.

- **Stage 1 — Tests (only if `run_tests` is `true`):**
  - Resolve `tester_model` from `winai/settings.md` (default `Gemini Helium (High)`). Pass `Model: <tester_model>` to `invoke_subagent` using a tier (`inherit`, `pro`, `flash`, `flash_lite`) or exact display name accepted by `invoke_subagent` (e.g., `Gemini Helium (High)`, `Gemini Neon (High)`, `Gemini Carbon (Medium)`). If the configured value is a slug ID or unavailable/rejected by `invoke_subagent`, map it to its matching display name when known or fall back to `Model: "inherit"` and note it in one line.
  - Call `invoke_subagent`:
    - `TypeName`: `"self"`
    - `Role`: `"WinAI Tests (<TARGET>)"`
    - `Model`: `<resolved tester_model>`
    - `Prompt`: Self-contained instruction telling the fresh `self` subagent:
      1. Read and execute the `winai-tests` skill (**Mode 2: Manifest-Scoped Tests**) for `<TARGET>`.
      2. Load `winai/context.md`, `winai/memory.md` (obey all active rules verbatim), `winai/settings.md` (use `tester_model`, `swarm_workspace`, `max_workers`, `max_task_timeout` — resolved `max_task_timeout` is `<value>` = `<N>s`), and ONLY `<TARGET>`'s Execution Manifest on disk. Enforce non-interactive runner flags and `NotificationTimeoutSeconds: <N>` on every test/build/lint/smoke `run_command` (on timeout: `manage_task(status)` → `manage_task(kill)` → max 1 smart retry only if a concrete hang cause like watch mode is fixed; never mark `Tests [x]` if timed out).
      3. Run the token-efficient write-then-run loop (launching a `swarm` inside your own subagent conversation if 2+ disjoint test streams exist, with a `schedule` watchdog of `<N>s`), verify project runnability, append any created/modified test or fix files to `<TARGET>`'s `Modified Files`, and **mandatorily** mark `Tests [x]` in **both** `winai/phases/phase-<NN>-*.md` (`- [x] **Tests**`) AND `winai/roadmap.md` (`- **Checks:** Tests [x] · Review [...]`) for phases—or in `winai/bugs.md` / `winai/tasks.md` for bugs/tasks—**even if existing passing tests already cover all changed files and zero new test files were added**.
      4. **Subagent Rules:** Do **not** call `ask_question`, do **not** run `git commit`/`git push`, do **not** read or write `winai/logs/` (parent handles the single daily log entry), and return a **full structured report** (test files created/updated, exact test command + pass/fail counts, any small app fixes applied or `BUG-NNN` logged, runnability confirmation, and `Checks Updated: <exact file path(s) updated>`) even if `summarize_output` is `[x]`.
  - In the same turn as `invoke_subagent`, arm `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for WinAI Tests (<TARGET>)")`, then **stop calling tools** and wait reactively for Stage 1 to finish.
  - **If Stage 1 Watchdog Fires:** Inspect `manage_subagents(Action: "list")`. If the subagent is `stopped`, errored, or stalled/idle, terminate it immediately via `manage_subagents(Action: "kill", ConversationIds: [...])`. If it is actively `working` on multi-step test execution and has not used a grace window, optionally send one `send_message` status nudge and arm **at most 1 final grace timer** (`1 × max_task_timeout`); on a 2nd firing, unconditionally `manage_subagents(Action: "kill", ...)`, leave `Tests [ ]` unchecked, and include copyable `/winai-tests <TARGET>` + a note about `max_task_timeout` in Step 3.4 before proceeding (or stopping cleanly).

- **Stage 2 — Review (only if `run_review` is `true` — launch ONLY AFTER Stage 1 finishes or was not selected):**
  - Resolve `reviewer_model` from `winai/settings.md` (default `pro`). Pass `Model: <reviewer_model>` to `invoke_subagent` using a tier (`pro`, `inherit`, `flash`, `flash_lite`) or exact display name accepted by `invoke_subagent` (e.g., `Gemini Helium (High)`, `Gemini Neon (High)`, `Gemini Carbon (Medium)`). If the configured value is a slug ID or unavailable/rejected by `invoke_subagent`, map it to its matching display name when known or fall back to `Model: "inherit"` and note it in one line.
  - Call `invoke_subagent`:
    - `TypeName`: `"self"`
    - `Role`: `"WinAI Reviewer (<TARGET>)"`
    - `Model`: `<resolved reviewer_model>`
    - `Prompt`: Self-contained instruction telling the fresh `self` subagent:
      1. Read and execute the `winai-reviewer` skill scoped strictly to `<TARGET>` using its **current** Execution Manifest on disk (`Base Ref` + `Modified Files`, which already includes any test files and small bug fixes added in Stage 1).
      2. Load `winai/context.md`, `winai/memory.md` (obey all active rules verbatim), `winai/settings.md` (`reviewer_model`, `max_task_timeout` — resolved `max_task_timeout` is `<value>` = `<N>s`), and applicable `winai/design/` files for UI scope. Enforce `NotificationTimeoutSeconds: <N>` on any `run_command` and a `<N>s` `schedule` watchdog on the 3 parallel reviewer subagents.
      3. Launch `edgecasefinder`, `bughunter`, and `security-checker` in parallel inside your subagent conversation (per `reviewer_model`), ensuring `bughunter` and `edgecasefinder` inspect both production diffs and newly added/modified test diffs while keeping unrelated test files excluded from `security-checker` by default.
      4. Write monotonic `SUG-NNN` findings + update `## Index` in `winai/suggestions.md` (never reading historical bodies), and **mandatorily** mark `Review [x]` in **both** `winai/phases/phase-<NN>-*.md` (`- [x] **Review**`) AND `winai/roadmap.md` (`- **Checks:** Tests [...] · Review [x]`) for phases—or in `winai/bugs.md` / `winai/tasks.md` for bugs/tasks—**even when 0 findings (`None found.`) are reported**.
      5. **Subagent Rules:** Strictly read-only outside `winai/suggestions.md` and the target's `Review [x]` status; do **not** call `ask_question`, do **not** read or write `winai/logs/`, and return a **full structured report** (finding counts by agent & severity, `SUG-NNN` range, top 1–3 highest-priority items, clickable link to `winai/suggestions.md`, and `Checks Updated: <exact file paths updated>`) even if `summarize_output` is `[x]`.
  - In the same turn as `invoke_subagent`, arm `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for WinAI Reviewer (<TARGET>)")`, then **stop calling tools** and wait reactively for Stage 2 to finish.
  - **If Stage 2 Watchdog Fires:** Apply the same bounded watchdog policy (`manage_subagents(Action: "list")` → kill immediately if stalled/stopped/errored, or allow at most 1 grace window with optional `send_message` nudge if actively `working`; on a 2nd firing, unconditionally `manage_subagents(Action: "kill", ...)`, leave `Review [ ]` unchecked, and include copyable `/winai-reviewer <TARGET>` + a note about `max_task_timeout` in Step 3.4).

- **Mandatory Parent Check-State Verification & Reconciliation (Before Step 3.4 Handoff):**
  - Right after Stage 1 and/or Stage 2 finish, **verify on disk** that the target's `Checks:` markers match what actually succeeded (check **both** `winai/roadmap.md` and `winai/phases/phase-<NN>-*.md` for phases; `winai/bugs.md` for bugs; `winai/tasks.md` for tasks):
    - If Stage 1 (`Tests`) succeeded (tests passed or existing passing coverage verified) and `Tests [ ]` or `- [ ] **Tests**` is still unchecked in any of those files, **update it to `[x]` directly now**.
    - If Stage 2 (`Review`) succeeded (review completed and recorded in `winai/suggestions.md`, including 0 findings) and `Review [ ]` or `- [ ] **Review**` is still unchecked in any of those files, **update it to `[x]` directly now**.
    - Leave a check `[ ]` **only** if that stage was skipped, disabled, or failed.

- **Fallback If `invoke_subagent` Fails or Is Unavailable:**
  - Do **not** fall back to running `/winai-tests` or `/winai-reviewer` inline in this execution chat. Report the failure briefly and include the exact copyable command(s) (`/winai-tests <TARGET>` and/or `/winai-reviewer <TARGET>`) in the final handoff so the user can run them cleanly.

### 4. Consolidated Final Handoff & Single Daily Log

After Stage 1 and Stage 2 complete (or are skipped), deliver the final reply (respecting `summarize_output` in `winai/settings.md` for conciseness):
1. Execution summary (with links to updated `winai/` files, modified application files, execution mode, and verification gate output).
2. Behind-the-chat check results:
   - **Tests:** summary of Stage 1 results (or `Skipped` / `Disabled` with copyable `/winai-tests <TARGET>` command if skipped by the user).
   - **Review:** summary of Stage 2 results including link to `winai/suggestions.md` and top findings (or `Skipped` / `Disabled` with copyable `/winai-reviewer <TARGET>` command if skipped by the user).
3. Commit reminder:
   > **Reminder:** Review your changes (`git status` / `git diff`) and commit when ready.
4. Copyable next-step command in a fenced code block (next open `/winai-execute ...`, or `/winai-status` if all items are complete).
5. Append **one** consolidated `hold-log` entry to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` (if `[x]`).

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
- Otherwise, run all commands listed under the phase file's **Verification Criteria** plus applicable build, typecheck, lint, and test commands from `winai/context.md` once on the final integrated workspace, passing non-interactive single-run flags and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` on every command (on timeout: `manage_task(status)` → `manage_task(kill)` → at most 1 smart retry only if a concrete hang cause like watch mode is fixed; never mark `[x]` if a check times out).
- If any check fails:
  1. Diagnose and fix the failure.
  2. Re-run the checks until every applicable check passes.
- If no automated checks are configured in the project, run the closest available validation (compile/syntax/smoke check) and record exactly what was verified.

### 4. Close Phase, Write Execution Manifest & Behind-the-Chat Post-Execute Checks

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
5. Run **Step 3 (Sequential Behind-the-Chat Post-Execute Checks)** for `phase <NN>` (using `auto_run_tests` and `auto_run_review`), then determine the next unchecked `[ ]` phase in `winai/roadmap.md` (or `/winai-status` if all items are complete) and deliver the consolidated final handoff from Step 3.4:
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
- Otherwise, run the bug's **Verification** check plus relevant build, typecheck, lint, and test commands from `winai/context.md` once on the integrated workspace, passing non-interactive single-run flags and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` on every command (on timeout: `manage_task(status)` → `manage_task(kill)` → at most 1 smart retry only if a concrete hang cause is fixed; never mark `[x]` if a check times out).
- If any check fails, fix the issue and re-run until all checks pass.

### 4. Close Bug, Record Resolution Manifest & Behind-the-Chat Post-Execute Checks

Only after all Fix Tasks are `- [x]` and the Verification Gate passes:
1. In `winai/bugs.md`, change the bug's heading from `## [ ] BUG-<NNN>:` to `## [x] BUG-<NNN>:`.
2. Replace `Resolution: Pending` with a concise structured resolution including the Execution Manifest fields (`Base Ref`, `Modified Files`, `Checks`):
   - **Root Cause:** Confirmed root cause of the bug.
   - **Fix Summary:** Brief explanation of the fix applied.
   - **Base Ref:** `<short-sha>`
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
   - **Checks:** Tests [ ] · Review [ ]
3. Run **Step 3 (Sequential Behind-the-Chat Post-Execute Checks)** for `bug BUG-<NNN>` (using `auto_run_tests` and `auto_run_review`), then scan open `## [ ] BUG-` headers in `winai/bugs.md` (falling back to the next `[ ]` phase in `winai/roadmap.md` or `/winai-status` if no open bugs remain) and deliver the consolidated final handoff from Step 3.4:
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
- Otherwise, run the task's **Verification** check plus relevant build, typecheck, lint, or smoke checks from `winai/context.md` once on the integrated workspace, passing non-interactive single-run flags and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` on every command (on timeout: `manage_task(status)` → `manage_task(kill)` → at most 1 smart retry only if a concrete hang cause is fixed; never mark `[x]` if a check times out).
- If any check fails, fix the issue and re-run until all checks pass.

### 4. Close Task, Record Outcome Manifest & Behind-the-Chat Post-Execute Checks

Only after all subtasks are `- [x]` and the Verification Gate passes:
1. In `winai/tasks.md`, change the task's heading from `## [ ] TASK-<NNN>:` to `## [x] TASK-<NNN>:`.
2. Replace `Outcome: Pending` with a concise structured summary including the Execution Manifest fields (`Base Ref`, `Modified Files`, `Checks`):
   - **Summary:** Brief explanation of what was implemented.
   - **Base Ref:** `<short-sha>`
   - **Modified Files:** Exact workspace-relative list of changed files.
   - **Verification:** Commands/checks run and results.
   - **Checks:** Tests [ ] · Review [ ]
3. If the task intentionally updated design system tokens, styling rules, or theme palettes, update `winai/design/DesignSystem.md` and/or `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`.
4. Run **Step 3 (Sequential Behind-the-Chat Post-Execute Checks)** for `task TASK-<NNN>` (using ONLY the 4 task-specific toggles `task_disable_run_tests`, `task_auto_run_tests`, `task_disable_run_review`, `task_auto_run_review`), then scan open `## [ ] TASK-` headers in `winai/tasks.md` (falling back to the next `[ ]` phase in `winai/roadmap.md` or `/winai-status` if no open tasks remain) and deliver the consolidated final handoff from Step 3.4:
   ```text
   /winai-execute task TASK-<next>
   ```
