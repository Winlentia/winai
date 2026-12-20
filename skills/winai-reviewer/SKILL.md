---
name: winai-reviewer
description: >-
  Run three specialized read-only subagents in parallel—edgecasefinder (Edge Case Finder),
  bughunter (Bug Hunter), and security-checker (Security Checker)—to audit either current git
  working-tree changes (when called directly with no arguments), a specific WinAI phase/bug/task
  scoped from its Execution Manifest (Base Ref + Modified Files), or explicit paths without
  modifying any application code, writing monotonic SUG-NNN findings + a compact top Index to
  winai/suggestions.md and marking Review [x].
  Use when the user runs /winai-reviewer directly, when /winai-execute launches a behind-the-chat
  self subagent after Tests (or directly when Tests is skipped), or when an independent code review is requested.
---

# WinAI Reviewer (`/winai-reviewer [phase <N> | bug <ID> | task <ID> | paths]`)

Invoked either directly by the user (with no arguments, a specific phase, a bug ID, a task ID, or explicit file paths) or automatically behind the current chat as a fresh `self` subagent from `/winai-execute` (strictly after Stage 1 `/winai-tests` finishes when both run). Audits the scoped code with three parallel, read-only subagents—**`edgecasefinder`**, **`bughunter`**, and **`security-checker`**—writes monotonic `SUG-NNN` findings and a compact top `## Index` row to `winai/suggestions.md`, and marks `Review [x]` on the target's Execution Manifest without modifying any application code.

## Constraints

- **Zero Code Changes:** Neither the reviewer nor its subagents may ever create, edit, or delete application source code, project configurations, or tests. This skill writes only `winai/suggestions.md`, updates `Review [x]` on the target phase/bug/task check status (when reviewing a phase, bug, or task), and appends to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` / `winai/logs/YYYY-MM-DD/images/` when `hold-log` is `[x]`.
- **Mandatory Parallel Subagents:** Always run **`edgecasefinder`**, **`bughunter`**, and **`security-checker`** as **three separate read-only subagents launched in parallel in the same turn**. Never run them sequentially and never collapse them into a single inline review pass.
- **Evidence-Based Findings Only:** Every suggestion recorded in `winai/suggestions.md` must cite exact file paths and line numbers verified from the actual codebase. Filter out speculative noise or style nitpicks.
- **Lean Context Reading & Diff-First Scope:** Respect Master-Detail Split and Lean State Reading—load `winai/context.md`, `winai/memory.md` (when present), `winai/design/DesignSystem.md` plus applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md` when present) and any matching `winai/design/pages/` assets for UI pages in scope, and only the target phase/bug/task spec or changed files in scope. Pre-compute exact changed line ranges via a single `git diff` inspection, separate production/runtime/config files from test files (excluding unrelated test files from `security-checker` by default), and **never read the full `winai/suggestions.md` file into context**—read only its top header + `## Index` table (first 50–80 lines), update the index via `edit_file`, and append the new review section to the bottom via `write_file(Append: true)`.
- **Behind-the-Chat Subagent Invocation Mode:** When invoked as a fresh `self` subagent from `/winai-execute`, operate completely non-interactively (never call `ask_question`), skip appending to `winai/logs/` (the parent `/winai-execute` writes one consolidated daily log entry), write `winai/suggestions.md` + mark `Review [x]` on disk, and return a **full structured summary** (finding counts by agent & severity, `SUG-NNN` range, top 1–3 highest-priority items, and link to `winai/suggestions.md`) to the parent regardless of `summarize_output`.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the orchestrator nor in the three reviewer subagents)—only append new entries when `hold-log` is `[x]` and invoked standalone so historical logs never confuse code review.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Parse Arguments & Determine Review Scope

Route cleanly based on how `/winai-reviewer` was called:

- **Direct call with NO parameters (`/winai-reviewer`):**
  1. Run `git status --short` (and `git diff --name-only` + `git diff --cached --name-only`) to collect all modified, staged, and untracked files in the working tree (excluding `winai/` tracking files unless no other files changed).
  2. Use that exact list of changed files (and their diffs) as the review scope for all three subagents (`edgecasefinder`, `bughunter`, and `security-checker`).
  3. If the working tree is clean (zero uncommitted changes) or not a git repository, ask the user via `ask_question` whether to review the latest git commit (`HEAD`), a specific phase from `winai/roadmap.md`, or specific files/folders.
- **Direct call with a specific phase (`/winai-reviewer phase <N>`, `phase 02`, or `<N>`):**
  1. Normalize `<N>` to two digits (`01`, `02`, ...) and read **only** `winai/phases/phase-<NN>-*.md` (respecting Master-Detail Split).
  2. Read its `## Execution Manifest` (`Base Ref` + `Modified Files`) as the authoritative review scope (falling back to the phase spec's **Files to Create / Modify** only if an older legacy phase predates `Execution Manifest`).
- **Direct call with a bug ID or task ID (`/winai-reviewer bug <ID>` or `/winai-reviewer task <ID>`):**
  - For `bug <ID>`: normalize to `BUG-NNN`, read **only** the target `BUG-NNN` entry in `winai/bugs.md` (Lean State Reading), and extract `Base Ref` + `Modified Files` from its `Resolution:` block (falling back to `Affected Files` if `Resolution` predates the manifest).
  - For `task <ID>`: normalize to `TASK-NNN`, read **only** the target `TASK-NNN` entry in `winai/tasks.md` (Lean State Reading), and extract `Base Ref` + `Modified Files` from its `Outcome:` block (falling back to `Target Files` if `Outcome` predates the manifest).
- **Explicit paths (`/winai-reviewer <paths...>`):**
  - Scope the audit directly to those paths.

Also read `winai/context.md` (if present), `winai/memory.md` (if present), and, when UI files are in scope, `winai/design/DesignSystem.md` plus whichever theme style guide(s) apply (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes) and any matching page design assets in `winai/design/pages/` (including subfolders) so all three subagents receive concise project conventions, mandatory project memory rules, and design/theme/page rules.

**Pre-Launch Diff Extraction & Production/Test Split (Single `git diff` Inspection):**
Before launching the three subagents, run a single `git diff` inspection over the scoped files (setting `NotificationTimeoutSeconds: <max_task_timeout_seconds>` from `winai/settings.md`, default `180`, on any `run_command` call and killing via `manage_task(status)` → `manage_task(kill)` if it ever hangs):
- **For manifest-scoped targets (`phase <N>`, `bug <ID>`, `task <ID>`):** resolve the exact diff using `git diff <Base Ref> -- <Modified Files...>` PLUS `git ls-files --others --exclude-standard -- <Modified Files...>` (so it works identically whether the user committed before or after review, and never leaks uncommitted files from earlier phases). If `<Base Ref>` is missing, `None`, or invalid (e.g., non-git repo, squashed history, or legacy entry), fall back cleanly to `git diff HEAD -- <Modified Files...>` or direct file inspection of `<Modified Files...>`.
- **For working-tree calls (no arguments) or explicit paths:** use `git diff -U0` / `git diff --cached -U0` and `git status --short` for newly added untracked files.
From that single inspection:
1. Collect exact **changed line ranges per file** (e.g., `path/to/File.swift: L17-L139, L190-L207`) and explicitly mark **newly added files**.
2. Size-check the diff:
   - **Compact diff (`<= 400` changed lines and `<= 15 KB`):** capture the unified diff directly so you can inline it in the reviewer prompts.
   - **Larger diff (`> 400` changed lines or `> 15 KB`):** keep prompts lean by providing the exact changed line ranges plus a concise per-file hunk summary (do not dump a massive raw diff into every subagent prompt).
3. **Separate Production vs. Test Files:** Split the scoped files into two lists:
   - **Production / Runtime / Config files** — primary audit scope for all three reviewers.
   - **Test files** — pass changed/added test file diffs and line ranges explicitly to `bughunter` and `edgecasefinder` so they also catch test bugs, brittle mocks, false-positive assertions, or missing boundary/edge-case coverage (especially for tests just added in Stage 1); **exclude unrelated test files from `security-checker` by default** unless a test file touches security fixtures, entitlements, sandbox settings, or auth config.

### 2. Read Settings, Then Launch `edgecasefinder`, `bughunter`, and `security-checker` in Parallel

**Step 2A — Resolve the reviewer model & timeout:**
Read `winai/settings.md` (if present) and take `reviewer_model` (default `pro`) and `max_task_timeout` (default `3m` = `180s`; parse `<N>m` / `<N>s` / `1m30s` / bare positive seconds), stripping any trailing `—` description.

**Step 2B — Build the Fine-Tuned, Self-Contained Reviewer Context Package (Required for BOTH Routes):**
Subagents and swarm workers start with zero conversation history and may run on smaller/faster models (`flash`, `flash_lite`, etc.). Never pass vague pointers like `"check phase-02.md"` or `"follow DesignSystem.md"`—include all 6 sections concretely in every prompt/brief (tailoring Section 2 for `security-checker` by excluding unrelated test files by default):
1. **`## 1. Scope & Intent`** — What phase, bug, task, or git change is being audited and its intended behavior.
2. **`## 2. Scoped Files, Changed Line Ranges & Diff`** —
   - **Production / Runtime / Config Files:** Exact workspace-relative paths with exact changed line ranges (e.g., `path/to/File.swift: L17-L139, L190-L207`) and explicit `(new file)` tags for newly added files.
   - **Diff Payload:** Inline the unified diff directly when compact (`<= 400` changed lines and `<= 15 KB`); for larger diffs, include `git diff --stat`, exact changed line ranges, and a concise per-file hunk summary.
   - **Test Files (`bughunter` & `edgecasefinder` only):** List scoped/modified test files and their changed line ranges so `bughunter` and `edgecasefinder` also inspect newly added or updated tests for logic bugs, brittle mocks, false-positive assertions, or missing edge-case coverage; omit unrelated test files from `security-checker`'s prompt by default unless they touch security fixtures, entitlements, sandbox settings, or auth config.
3. **`## 3. Verbatim Spec & Acceptance Criteria`** — Paste relevant Technical Specification, invariants, and acceptance criteria from the target phase/bug/task (when applicable).
4. **`## 4. Verbatim Project Memory Rules`** — Paste all active rules from `winai/memory.md` (if present) so the reviewer flags any violation.
5. **`## 5. Conventions & Design/Theme Rules`** — Relevant stack/conventions from `winai/context.md`, plus exact applicable tokens/rules from `winai/design/DesignSystem.md`, `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`, and matching `winai/design/pages/` paths + visual notes when UI files are in scope.
6. **`## 6. Hard Read-Only, Diff-First & Output Rules`** — Strictly read-only (never edit files or run write commands), never read or search `winai/logs/`. **Be diff-first:** start from the provided unified diff or changed line ranges, batch parallel `view_file(StartLine, EndLine)` calls to inspect changed hunks, and read surrounding code or callers (`grep_search`) only when needed to verify a concrete bug, vulnerability, or edge case (inspect full files only for newly created files or when tracing an invariant across callers)—never bulk-read unchanged files end-to-end. Stay strictly inside your assigned role boundary to avoid duplicate findings. Report only evidence-backed issues with `Severity`, exact `file:line`, details, and suggested fix (or `None found.`), and always return **full, uncondensed findings** to the parent/orchestrator regardless of `summarize_output`.

**Step 2C — Launch all three in parallel in the same turn, choosing the route by `reviewer_model`:**

- **Route 1 — Tier value (`pro` [default], `inherit`, `flash`, or `flash_lite`) OR any display model name supported by `invoke_subagent`'s `Model` enum (for example `Gemini Helium (High)`, `Gemini Neon (High)`, `Gemini Carbon (Medium)`):** call `invoke_subagent` **three times in parallel in the same turn** using the predefined plugin agents (they ship read-only with a locked tool allowlist), passing `Model: <reviewer_model>` and the full 6-section context package from Step 2B in `Prompt` (with unrelated test files omitted from `security-checker`'s prompt):
  - `invoke_subagent(TypeName: "edgecasefinder", Role: "Edge Case Finder", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B>")`
  - `invoke_subagent(TypeName: "bughunter", Role: "Bug Hunter", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B>")`
  - `invoke_subagent(TypeName: "security-checker", Role: "Security Checker", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B (production/runtime/config files; unrelated test files excluded)>")`
- **Route 2 — Other exact model ID not accepted by `invoke_subagent`'s `Model` enum (for example `claude-sonnet-5-5-high` or `gpt-oss-120b-medium`):** run through Antigravity `swarm` to pin that exact model.
  1. `swarm(action: "title", title: "WinAI Review: <Scope>")`.
  2. In parallel in the same turn, call `swarm(action: "add", name: "edgecasefinder" | "bughunter" | "security-checker", model: <reviewer_model>, workspace: "inherit", brief: "...")`.
  3. Each `brief` MUST include the full role instructions from the matching file in the plugin's `agents/` folder (`agents/<name>.md` body) **plus** the complete 6-section context package from Step 2B.
  4. After all three have reported, `swarm(action: "kill", name: ...)` each worker (they own no changes, so nothing needs landing).
- **Fallback:** if the configured model is not found, deprecated, unavailable, or out of quota in Antigravity (or if the predefined agents are not found), automatically fall back to `Model: "inherit"` (Route 1; if the agents are missing use `TypeName: "research"` with the role instructions in the prompt) and tell the user in one line.

**Arm Watchdog & Wait Reactively:** In the same turn as launching all three reviewers (Route 1 or Route 2), arm a one-shot watchdog via `schedule(DurationSeconds: <max_task_timeout_seconds>, TimerCondition: "any", Prompt: "Watchdog check (<max_task_timeout>) for parallel WinAI reviewers")`, then **stop calling tools** and wait reactively until **all three** have reported (re-arming the watchdog if 1 or 2 finish while sibling(s) remain active, and cancelling any leftover schedule via `manage_task(Action: "kill")` once all three complete).
- **If the Watchdog Fires:** Inspect `manage_subagents(Action: "list")` (Route 1) or `swarm(action: "status")` (Route 2). If any reviewer is `stopped`, errored, or silently stalled, terminate it immediately (`manage_subagents(Action: "kill", ...)` or `swarm(action: "kill", ...)`). If a reviewer is actively `working` on a large diff and has not yet used a grace window, allow **at most 1 final grace timer** (`1 × max_task_timeout`, optionally sending a `send_message` status nudge on Route 1); on a 2nd firing, unconditionally terminate the stuck reviewer(s). If any of the three reviewers timed out and was killed, record the partial findings + explicit timeout note for the incomplete reviewer(s), **leave `Review [ ]` unchecked** (never mark `Review [x]` on an incomplete 3-agent audit), and include a copyable `/winai-reviewer <target>` command plus a note about `max_task_timeout` in `winai/settings.md`.

### 3. Consolidate, Index & Write `winai/suggestions.md` + Mark `Review [x]`

Once `edgecasefinder`, `bughunter`, and `security-checker` have all returned their reports:
1. Deduplicate overlapping findings (keep security vulnerabilities under `Security Checker Findings`, logic defects under `Bug Hunter Findings`, and boundary/state issues under `Edge Case Finder Findings`).
2. Discard purely speculative concerns not backed by actual code inspected.
3. Sort findings within each section by severity (`Critical` → `High` → `Medium` → `Low`).
4. **Determine Next Monotonic `SUG-NNN` ID (Never Read Full `winai/suggestions.md`):**
   - Check `Highest Suggestion ID` in `winai/archives/INDEX.md` (if present).
   - If `winai/suggestions.md` already exists, read **only** its top header + `## Index` table (e.g., `read_file` lines `1` to `80`) to obtain its `> Highest Suggestion ID: SUG-NNN` (if a legacy file lacks `Highest Suggestion ID:` / `## Index`, add the top header + `## Index` table cleanly or derive the watermark without bulk-reading historical bodies).
   - Assign sequential zero-padded IDs (`- [ ] **SUG-001 [Critical]** ...`) starting from `max(suggestions.md watermark, archives/INDEX.md watermark) + 1`. Never reuse archived IDs.
5. **Write or Update `winai/suggestions.md` Using [references/suggestions-template.md](./references/suggestions-template.md):**
   - **If `winai/suggestions.md` does NOT exist:** create it with `write_file` containing the template header (with updated `> Highest Suggestion ID: SUG-<max>`), the `## Index` table with this review's row (`| <Scope> | YYYY-MM-DD | <sec> | <bug> | <edge> | <total> / <total> | <SUG-first..SUG-last or None> |`), and the `## Review: <Scope> (YYYY-MM-DD)` section.
   - **If `winai/suggestions.md` ALREADY exists:**
     1. Use `edit_file` on the top header + `## Index` block (already loaded from lines 1–80) to update `> Highest Suggestion ID: SUG-<max>` and append the new summary row to `## Index`.
     2. Append the new `## Review: <Scope> (YYYY-MM-DD)` section to the bottom of `winai/suggestions.md` via `write_file(Append: true)` without reading historical review bodies into context.
   - If a subagent found zero real issues, record `None found.` under that subsection rather than inventing filler (and use `None` in the `IDs` column if all three found zero issues).
6. **Mandatory Completion Gate — Mark `Review [x]` on Manifest-Scoped Targets (Even When 0 Findings Are Reported):**
   - **Phase (`/winai-reviewer phase <N>`):** You MUST update **both** files before finishing:
     1. Mark `- [x] **Review**` under `## Execution Manifest` → `Post-Execute Checks` in `winai/phases/phase-<NN>-*.md`.
     2. Update `- **Checks:** Tests [...] · Review [ ]` → `- **Checks:** Tests [...] · Review [x]` on that phase entry in `winai/roadmap.md` (preserving the current `Tests [...]` state).
   - **Bug (`/winai-reviewer bug <ID>`):** Update `- **Checks:** Tests [...] · Review [ ]` → `- **Checks:** Tests [...] · Review [x]` inside the target `BUG-NNN` (`Resolution:`) entry in `winai/bugs.md`.
   - **Task (`/winai-reviewer task <ID>`):** Update `- **Checks:** Tests [...] · Review [ ]` → `- **Checks:** Tests [...] · Review [x]` inside the target `TASK-NNN` (`Outcome:`) entry in `winai/tasks.md`.
   - Include `Checks Updated: <exact file path(s) updated>` in your final summary/report to confirm the checkbox write succeeded.

### 4. Report Summary

Present a concise summary to the user with:
- A clickable link to `winai/suggestions.md`.
- Finding counts for **Security Checker**, **Bug Hunter**, and **Edge Case Finder** broken down by severity (`Critical / High / Medium / Low`), assigned `SUG-NNN` ID range, plus the top 1–3 highest-priority items if any exist.
- Clear next steps: remind the user that no application code was changed, and they can promote any confirmed finding into `winai/bugs.md` with `/winai-bug SUG-NNN` or ask to fix selected suggestions.
- **Daily Log (`hold-log` — Write-Only):** When invoked standalone (skip when invoked as a behind-the-chat `self` subagent from `/winai-execute`, where the parent logs once), if `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
