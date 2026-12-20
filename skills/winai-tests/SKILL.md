---
name: winai-tests
description: >-
  Write and run automated tests in Antigravity with token-efficient swarm parallelization:
  /winai-tests (whole-project coverage scan that proposes a detailed test phase),
  /winai-tests phase <X> | bug <ID> | task <ID> (manifest-scoped tests for an executed phase, bug,
  or task, updating its Modified Files and Tests [x] check status), or
  /winai-tests <specified> (write & run user-specified test scenarios).
  Use when the user runs /winai-tests directly, when /winai-execute launches a behind-the-chat
  self subagent for manifest-scoped tests, or when automated test coverage is requested.
---

# WinAI Tests (`/winai-tests [phase <X> | bug <ID> | task <ID> | <specified>]`)

Audit test coverage or write and verify automated tests using a token-efficient **write-first, then run-and-fix** workflow powered by Antigravity `swarm` (configured via `tester_model` in `winai/settings.md`), while guaranteeing the project remains runnable.

## Constraints

- **Explicit Swarm Authorization & Settings:** This skill **explicitly instructs you to call Antigravity's `swarm` tool** whenever writing 2+ independent test streams in parallel. Read `tester_model` (default: `Gemini Helium (High)`; if `inherit`, leave `model` unset; if the configured model is not found, deprecated, unavailable, or out of quota in Antigravity, automatically fall back to `inherit` and note it in one line), `swarm_workspace` (`share` | `inherit`, default: `share`), `max_workers` (default: `3`), and `max_task_timeout` (default: `3m` = `180s`; parse `<N>m` / `<N>s` / `1m30s` / bare positive seconds) from `winai/settings.md` (stripping any trailing `—` description).
- **Command Timeout & Anti-Hang Rule (`max_task_timeout`):** Prevent stuck test runners and infinite waits on every test, build, typecheck, lint, or smoke command:
  - Always pass non-interactive single-run flags when supported (e.g., `vitest run` / `--run`, `jest --watchAll=false`, `CI=true`, `--no-watch`) and prefer Antigravity's native `NotificationTimeoutSeconds` + `manage_task` over OS-dependent shell `timeout` wrappers.
  - Always set `NotificationTimeoutSeconds: <max_task_timeout_seconds>` (default `180`, or `max(1, timeout_seconds - ceil(WaitMsBeforeAsync / 1000))`) on every non-daemon `run_command`.
  - When notified that a command exceeded `max_task_timeout`: inspect tail logs via `manage_task(Action: "status", TaskId: "<id>")`, immediately terminate via `manage_task(Action: "kill", TaskId: "<id>")`, and allow **at most 1 smart retry** ONLY if the captured output reveals a concrete, immediately fixable hang cause (e.g., test runner entered watch mode → add `--run` / `--watchAll=false` / `CI=true`; unclosed handle/timer fixed in test or app code). If no clear fix exists or the retry also times out, stop immediately, keep `Tests [ ]` unchecked, and report the timed-out command, captured tail output, suspected cause, and that `max_task_timeout` can be adjusted in `winai/settings.md`.
- **Behind-the-Chat Subagent Invocation Mode:** When invoked as a fresh `self` subagent from `/winai-execute` (Mode 2), operate completely non-interactively (never call `ask_question`), skip appending to `winai/logs/` (the parent `/winai-execute` writes one consolidated daily log entry), update `Modified Files` and `Tests [x]` on disk, and return a **full structured report** (test files created/updated, test command & pass/fail counts, any small app fixes applied or `BUG-NNN` logged, and runnability status) to the parent regardless of `summarize_output`.
- **Default Test Layers (Fast & Token-Efficient):** Target **Unit + Integration/API tests** by default. Only write E2E/browser tests if an E2E runner (such as Playwright or Cypress) is already configured in the project or the user explicitly requests them.
- **Token-Efficient Write-Then-Run Loop:** Group related or small test files into `2` to `max_workers` cohesive streams rather than spawning 1 worker per small test file. Never run the test runner or invoke compilers/interpreters (`swift -e`, `node`, `python`, `xcodebuild`, `swift test`, etc.) inside `share` worktrees (where gitignored local dependency/cache folders like `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, or `bin/`/`obj/` are absent) or after every individual assertion—write all planned test files first, land them if `share` was used, run the test suite **once** in the main workspace, batch-diagnose failures, fix them in tight iterations (max 2–3 fix cycles), and re-run until green.
- **Handling Test Failures & App Bugs:**
  - Fix test-code issues (mocks, fixtures, imports, assertions) directly.
  - If a test uncovers a **small, obvious application bug**, fix it directly so the app stays runnable and tests pass.
  - If a test uncovers a **larger or architectural application bug**, do **not** refactor major app code mid-test-run—log it to `winai/bugs.md` (next monotonic `BUG-NNN` ID, following Lean Bug Reading) and report it clearly.
- **Project Runnability Gate (Mandatory):** Before finishing, verify the project still compiles/builds/typechecks/runs cleanly (using `Build` / `Typecheck` / `Lint` commands from `winai/context.md` or a quick smoke check) so test dependencies or configs never break the app.
- **Git Discipline:** Never run `git commit` or `git push`; leave commits to the user.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the coordinator nor in test swarm workers)—only append new entries when `hold-log` is `[x]` so historical logs never confuse test planning or execution.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Step 1: Parse Arguments & Route Mode

Inspect the user's invocation and load `winai/context.md`, `winai/memory.md`, and `winai/settings.md` (if present). Treat any active rules in `winai/memory.md` as mandatory project invariants to cover when planning and writing tests:

---

### Mode 1: Direct Call with No Arguments (`/winai-tests`) — Whole-Project Audit & Test Phase

1. **Scan Project Test State:**
   - Check `winai/context.md`, `winai/roadmap.md`, and the codebase to identify:
     - Existing test frameworks/runners (e.g., `pytest`, `vitest`, `jest`, `go test`, `cargo test`) or whether none are configured yet.
     - Existing test files vs. untested or under-tested modules, routers, services, utilities, and UI components (focusing on Unit + Integration/API layers; E2E only if already configured).
2. **If Tests Are Already Comprehensive:**
   - Report existing test suites and coverage highlights, and offer to run `/winai-tests phase <X>` or `/winai-tests <specific scenario>` instead.
3. **If Missing / Needed Tests Are Found (Create a Detailed Test Phase):**
   - Design a deeply detailed test phase (`phase-<NN>-test-suite.md` or `phase-<NN>-tests-<slug>.md`, using the next sequential phase number after the last entry in `winai/roadmap.md`) explicitly structured for parallel `swarm` execution:
     - Test runner/fixture setup (if missing or incomplete).
     - Exact test files to create, grouped into `2` to `max_workers` cohesive, disjoint worker streams (bundling small or closely related module tests together rather than 1 worker per tiny file).
     - Concrete test cases per file (happy paths, validation/error cases, boundary conditions, auth/tenant isolation where applicable).
     - Exact test run + build/runnability verification commands.
   - **Pre-Write Permission Gate (Mandatory):** Present a concise summary of the discovered coverage gaps, the proposed `winai/roadmap.md` entry, and the proposed `winai/phases/phase-<NN>-tests-*.md` workstreams, and ask the user for permission to write them into `winai/`.
   - **After Approval:** Write/append the test phase to `winai/roadmap.md` (preserving existing phases) and create `winai/phases/phase-<NN>-tests-*.md` using the standard phase structure.
   - **Ask to Execute Now:** Call `ask_question` asking:
     - Question: `"Test phase Phase <NN> has been added to winai/. Would you like to execute it now with /winai-tests phase <NN>?"`
     - Options:
       - `"(Recommended) Yes — run /winai-tests phase <NN> now"`
       - `"No — I will run it later"`
     - If **Yes**, immediately proceed to **Mode 2** for Phase `<NN>`.

---

### Mode 2: Manifest-Scoped Tests (`/winai-tests phase <X>`, `/winai-tests bug BUG-<NNN>`, or `/winai-tests task TASK-<NNN>`)

1. Load **only** the single target item's record (respecting Master-Detail Split & Lean State Reading):
   - **`phase <X>`:** Normalize `<X>` to two digits (`01`, `02`, ...) and read **only** `winai/phases/phase-<XX>-*.md`.
   - **`bug <ID>`** (e.g., `bug BUG-001` or `bug 1`): Normalize `<ID>` to `BUG-NNN` and read **only** that `BUG-NNN` entry in `winai/bugs.md`.
   - **`task <ID>`** (e.g., `task TASK-001` or `task 1`): Normalize `<ID>` to `TASK-NNN` and read **only** that `TASK-NNN` entry in `winai/tasks.md`.
2. **Read Execution Manifest (Do NOT rely on dirty `git status`):** Extract `Modified Files` and `Base Ref` from the target item's `## Execution Manifest` (phase), `Resolution:` block in `winai/bugs.md` (bug), or `Outcome:` block in `winai/tasks.md` (task). Only fall back to the phase's `Files to Create / Modify`, bug's `Affected Files`, or task's `Target Files` if an older legacy entry predates `Execution Manifest`.
3. Check what tests already exist for those files so you don't duplicate coverage. If the target already completed a dedicated test subtask that added or updated passing tests covering all changed files (and the user did not explicitly request deeper edge-case scenarios), avoid launching a redundant second swarm wave unless genuine untested gaps remain—verify those tests pass (if not already verified), **and still execute Step 5 below to mark `Tests [x]` on disk** before reporting coverage.
4. Plan any missing **Unit + Integration/API** tests covering the target's core behavior, validation rules, error paths, and edge cases (plus E2E only if already configured or explicitly requested), and run **Step 2: Token-Efficient Swarm Write-Then-Run Loop** below.
5. **Mandatory Completion Gate — Update Manifest & Mark `Tests [x]` (After All Tests & Runnability Checks Pass, Including When Existing Tests Already Covered Everything):**
   - Append any newly created or modified test or fix files to the target item's `Modified Files` list (avoiding duplicates) in `## Execution Manifest` (phase), `Resolution:` (bug), or `Outcome:` (task).
   - **Phase (`phase <X>`):** You MUST update **both** files:
     1. Mark `- [x] **Tests**` under `## Execution Manifest` → `Post-Execute Checks` in `winai/phases/phase-<XX>-*.md`.
     2. Update `- **Checks:** Tests [ ] · Review [...]` → `- **Checks:** Tests [x] · Review [...]` on that phase entry in `winai/roadmap.md` (preserving the current `Review [...]` state).
     3. If Phase `<X>` itself is a dedicated test phase in `winai/roadmap.md`, also mark its subtasks `[x]`, set `Status: Completed`, and mark Phase `<X>` `[x]` in `winai/roadmap.md`.
   - **Bug (`bug BUG-<NNN>`):** Update `- **Checks:** Tests [ ] · Review [...]` → `- **Checks:** Tests [x] · Review [...]` inside the target `BUG-NNN` `Resolution:` block in `winai/bugs.md`.
   - **Task (`task TASK-<NNN>`):** Update `- **Checks:** Tests [ ] · Review [...]` → `- **Checks:** Tests [x] · Review [...]` inside the target `TASK-NNN` `Outcome:` block in `winai/tasks.md`.
   - Include `Checks Updated: <exact file path(s) updated>` in your final summary/report to confirm the checkbox write succeeded.

---

### Mode 3: Custom Specified Tests (`/winai-tests <specified>`)

1. Read the source files and existing tests directly relevant to the user's specified test logic/scenarios.
2. Plan the exact test file(s) and test cases that thoroughly verify the user's requested scenarios.
3. Run **Step 2: Token-Efficient Swarm Write-Then-Run Loop** below.

---

## Step 2: Token-Efficient Swarm Write-Then-Run Loop

### 1. Minimal Test Infrastructure Prerequisite (Only If Missing)

If the project lacks a test runner or shared test harness (e.g., `pytest`/`conftest.py`, `vitest.config.ts`/test setup) needed by multiple test files, configure that minimal setup **directly in your workspace first** so every test worker builds on a working harness.

### 2. Write All Tests First (Parallel Swarm or Single-Stream)

- **When 2+ Disjoint Test Streams Are Needed AND `swarm` Is Available (MUST Use Swarm):**
  1. Call `swarm(action: "title", title: "WinAI Tests: <Scope>")`.
  2. Resolve `tester_model` (default `Gemini Helium (High)`; omit `model` if `inherit`), `swarm_workspace` (`share` | `inherit`, default `share`), `max_workers` (default `3`), and `max_task_timeout` (default `3m` = `180s`) from `winai/settings.md`.
  3. **Contract-First Pre-Spawn Inspection (No Double Full-File Reads):** Before calling `swarm(action: "add")`, inspect **only** the public API/signatures/exports/types/schemas of the source files under test (via `grep` and targeted line ranges) plus 1 brief reference snippet from an existing test file / shared fixture helper (if present) so you can paste exact imports, function/endpoint signatures, status codes, schemas, and mock/fixture setup patterns directly into each worker's brief. Do **not** read entire long implementation or test files end-to-end in the main coordinator when a test worker will read its assigned files directly in 1 batched turn.
  4. Group test files into **2 to `max_workers` cohesive, non-overlapping workers** (e.g., `api-tests`, `domain-tests`, `ui-tests`) and launch them **in parallel** via `swarm(action: "add", name: "<stream>", model: <tester_model>, workspace: <swarm_workspace>, brief: "...")` (if `swarm_workspace` is `share` and fails on a non-git folder, fall back to `workspace: "inherit"` with strict disjoint file ownership).
  5. **Mandatory Structured Tester `brief` Template (Inline, Never Just Point):**
     Fresh test workers see zero conversation history and may run on smaller/faster models. Never write `"see phase-XX.md"` or `"match existing tests"`—populate every section concretely:
     1. **`## 1. Goal & Test Scope`** — What feature/bug/phase is being tested and why.
     2. **`## 2. Owned Test Files & Hard Boundaries`** — Exact test file path(s) to create/update and explicit do-not-touch boundaries (strictly disjoint across workers; do **not** edit application source code, other workers' test files, or `winai/` files during the write wave, and never read or search `winai/logs/`).
     3. **`## 3. Source Under Test & Exact Signatures`** — Exact source file paths plus copy-pasted public function/component/endpoint signatures, input/output schemas, error types, HTTP status codes, and import paths inspected by the coordinator (without dumping full bodies of files the worker can read directly when needed).
     4. **`## 4. Existing Test Harness & Fixture Snippet`** — Exact test framework imports, mock/fixture helpers, and a brief reference snippet from an existing test file (if any) so the worker matches project test conventions on the first pass.
     5. **`## 5. Exact Test Cases & Verbatim Project Rules`** — Concrete list of test cases to implement per file (happy path, validation/error paths, boundary/edge cases, auth/tenant isolation where applicable) plus all applicable rules from `winai/memory.md` pasted verbatim.
     6. **`## 6. Execution, Batching & Reporting Rules`** —
        - **Batching & Zero-Wandering Rule (Mandatory):**
          - *"Read all owned target test files (and only the specific source files needed for exact behavior details) in **parallel batches** (1–2 turns max) instead of reading 1 file per turn."*
          - *"Do **not** run repo-wide discovery commands (`ls -la`, `find`, `rg`, `grep` sweeps across unrelated folders) — all exact owned test paths, signatures, and harness fixtures are already provided in this brief."*
          - *"Prefer batched `edit_file(Edits: [...])` calls per file and write/edit multiple independent owned test files in parallel in the same turn when practical."*
        - **If `workspace: "share"`:** explicitly instruct the worker **never** to install packages, symlink or copy gitignored local dependency/cache directories (e.g., `node_modules/`, `.venv/`, `vendor/`, `target/`, `.gradle/`, `DerivedData/`, `bin/`/`obj/`), invoke compilers or interpreters (`swift -e`, `node`, `python`, `xcodebuild`, `swift test`, etc.), or run test/build commands inside the isolated worktree—write complete, clean test files strictly matching the blueprint and report back immediately so the coordinator runs tests once after landing.
        - **If `workspace: "inherit"`:** write only its assigned test file(s) directly in the main workspace without running the full project test suite while sibling workers are writing (if running any fast syntax check, enforce `NotificationTimeoutSeconds: <max_task_timeout_seconds>` — resolved `max_task_timeout` is `<value>` = `<N>s` — and kill via `manage_task(kill)` on timeout).
        - **Always return** full details (files written, test cases covered, and any potential app bugs spotted) to the coordinator regardless of `summarize_output`.
  6. Write `<appDataDir>/brain/<conversation-id>/.system_generated/swarm/plan.json`, arm a one-shot watchdog via `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for WinAI test swarm workers")` in the same turn, stop calling tools, and wait reactively for all test workers to finish (re-arming if sibling workers remain active after one finishes, cancelling any leftover schedule once all complete). If the watchdog fires, inspect `swarm(action: "status")`: immediately kill stalled/stopped/silent workers (landing any complete `share` files first if safe), or allow at most **1 grace window** (`1 × max_task_timeout`) if actively `working` before unconditional `swarm(action: "kill")` and finishing/reporting the incomplete stream cleanly.
  7. When workers finish:
     - If `workspace: "share"` was used: land (merge/copy) every worker's test files into your main workspace **before** calling `swarm(action: "kill", name: "<worker>")`.
     - If `workspace: "inherit"` was used: files are already in your main workspace; call `swarm(action: "kill", name: "<worker>")` once verified via `git diff --stat` (avoid full-file re-reads unless diagnosing a failure).
- **When Only 1 Test File Is Needed (Single-Stream):**
  - Write the test file directly without spawning a swarm.

### 3. Single Consolidated Run & Bounded Fix Loop

1. Run the relevant test command **once** on the integrated workspace with non-interactive single-run flags (e.g., `--run`, `--watchAll=false`, `CI=true`, `--no-watch`) and `NotificationTimeoutSeconds: <max_task_timeout_seconds>` (default `180`) to collect all pass/fail results in a single shot.
2. If any test run times out (`NotificationTimeoutSeconds` triggers): call `manage_task(Action: "status")` to capture the tail log output, immediately call `manage_task(Action: "kill")` to stop the hung process, and allow **at most 1 smart retry** only after fixing an identifiable hang cause (e.g., adding `--run` / `--watchAll=false` / `CI=true` for watch mode, or closing an open handle/timer/server in tests). If no clear fix exists or the retry also times out, stop immediately without marking `Tests [x]` and report the timed-out command, captured tail output, suspected hang cause, and `max_task_timeout` in `winai/settings.md`.
3. If any tests fail, analyze all failures together in one batch:
   - Fix test-code errors (imports, mocks, fixtures, assertion mismatches) directly.
   - Fix small, obvious application bugs directly so the project stays runnable.
   - Log larger or architectural application bugs to `winai/bugs.md` (next `BUG-NNN` ID) instead of making risky broad refactors.
4. Re-run the failing tests (and then the full relevant test suite, always with `NotificationTimeoutSeconds: <max_task_timeout_seconds>`) to confirm green. Cap fix cycles at **2–3 iterations**—if blocked by an external service, missing env var, persistent timeout, or deep architectural issue, stop rather than looping and burning tokens, and report clearly.

### 4. Project Runnability & State Sync (Mandatory)

1. Verify the project still builds/typechecks/runs cleanly (run `Build`, `Typecheck`, and `Lint` commands from `winai/context.md`, or a quick compile/boot smoke check, always enforcing `NotificationTimeoutSeconds: <max_task_timeout_seconds>` and kill-on-timeout handling). Never mark `Tests [x]` if a runnability check fails or times out.
2. If you added a new test runner or test command, update `## Verification Commands` in `winai/context.md`.
3. **Manifest & `Tests [x]` Sync (Mandatory for Mode 2):** Execute **Mode 2 Step 5** now before summarizing—append any new/updated test or fix files to `Modified Files`, and mark `Tests [x]` in **both** `winai/phases/phase-<XX>-*.md` AND `winai/roadmap.md` (for phases), or in `winai/bugs.md` (for bugs), or in `winai/tasks.md` (for tasks).
4. Summarize:
   - Test files created/updated (with clickable links).
   - Exact test command run and pass/fail counts.
   - Any small app fixes applied or larger bugs logged to `winai/bugs.md`.
   - Confirmation that the project builds/runs cleanly and `Checks Updated: <exact file path(s) updated>`.
5. **Daily Log (`hold-log` — Write-Only):** When invoked standalone (skip when invoked as a behind-the-chat `self` subagent from `/winai-execute`, where the parent logs once), if `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
