---
name: winai-reviewer
description: >-
  Run three specialized read-only subagents in parallel—edgecasefinder (Edge Case Finder),
  bughunter (Bug Hunter), and security-checker (Security Checker)—to audit either current git
  working-tree changes (when called directly with no arguments), a specific WinAI phase
  (/winai-reviewer phase <N>), a bug, or explicit paths without modifying any application code,
  writing verified findings to winai/suggestions.md.
  Use when the user runs /winai-reviewer directly or approves a post-execution review after /winai-execute.
---

# WinAI Reviewer (`/winai-reviewer [phase <N> | bug <ID> | task <ID> | paths]`)

Can be invoked **directly by the user at any time** (with no arguments, with a specific phase, with a bug ID, with a task ID, or with file paths) or triggered after `/winai-execute` when enabled or approved. Audits the scoped code with three parallel, read-only subagents—**`edgecasefinder`**, **`bughunter`**, and **`security-checker`**—and writes actionable findings exclusively to `winai/suggestions.md` without modifying any application code.

## Constraints

- **Zero Code Changes:** Neither the reviewer nor its subagents may ever create, edit, or delete application source code, project configurations, or tests. This skill writes only `winai/suggestions.md` (and appends to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` / `winai/logs/YYYY-MM-DD/images/` when `hold-log` is `[x]`).
- **Mandatory Parallel Subagents:** Always run **`edgecasefinder`**, **`bughunter`**, and **`security-checker`** as **three separate read-only subagents launched in parallel in the same turn**. Never run them sequentially and never collapse them into a single inline review pass.
- **Evidence-Based Findings Only:** Every suggestion recorded in `winai/suggestions.md` must cite exact file paths and line numbers verified from the actual codebase. Filter out speculative noise or style nitpicks.
- **Lean Context Reading:** Respect Master-Detail Split and Lean Bug/Task Reading—load `winai/context.md`, `winai/memory.md` (when present), `winai/design/DesignSystem.md` plus applicable theme style guide(s) (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md` when present) and any matching `winai/design/pages/` assets for UI pages in scope, and only the target phase/bug/task spec or changed files in scope.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context (neither in the orchestrator nor in the three reviewer subagents)—only append new entries when `hold-log` is `[x]` so historical logs never confuse code review.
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
  2. Collect all files listed under the phase spec's **Files to Create / Modify** (verifying which exist on disk, and including any related uncommitted changes in `git status`), and pass both the file list and the phase's Technical Specification / Verification Criteria as scope to all three subagents.
- **Direct call with a bug ID, task ID, or explicit paths (`/winai-reviewer bug <ID>`, `/winai-reviewer task <ID>`, or `/winai-reviewer <paths...>`):**
  - For `bug <ID>`: read only the target `BUG-NNN` entry in `winai/bugs.md` (Lean Bug Reading) and scope the audit to its `Affected Files` / `Modified Files`.
  - For `task <ID>`: read only the target `TASK-NNN` entry in `winai/tasks.md` (Lean Task Reading) and scope the audit to its `Target Files` / `Modified Files`.
  - For explicit files/directories: scope the audit directly to those paths.
- **Post-`/winai-execute` handoff:**
  - Combine the completed phase/bug's target files with the changed files from `git status --short`.

Also read `winai/context.md` (if present), `winai/memory.md` (if present), and, when UI files are in scope, `winai/design/DesignSystem.md` plus whichever theme style guide(s) apply (`winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, or **both** if the app supports both themes) and any matching page design assets in `winai/design/pages/` (including subfolders) so all three subagents receive concise project conventions, mandatory project memory rules, and design/theme/page rules.

### 2. Read Settings, Then Launch `edgecasefinder`, `bughunter`, and `security-checker` in Parallel

**Step 2A — Resolve the reviewer model:**
Read `winai/settings.md` (if present) and take `reviewer_model` (stripping any trailing `—` description). If the file or key is missing, use the default `pro`.

**Step 2B — Build the Fine-Tuned, Self-Contained Reviewer Context Package (Required for BOTH Routes):**
Subagents and swarm workers start with zero conversation history and may run on smaller/faster models (`flash`, `flash_lite`, etc.). Never pass vague pointers like `"check phase-02.md"` or `"follow DesignSystem.md"`—include all 6 sections concretely in every prompt/brief:
1. **`## 1. Scope & Intent`** — What phase, bug, task, or git change is being audited and its intended behavior.
2. **`## 2. Exact File List & Diff Summary`** — Exact workspace-relative paths to inspect plus `git diff --stat` and key behavioral changes so the reviewer knows exactly where to focus.
3. **`## 3. Verbatim Spec & Acceptance Criteria`** — Paste relevant Technical Specification, invariants, and acceptance criteria from the target phase/bug/task (when applicable).
4. **`## 4. Verbatim Project Memory Rules`** — Paste all active rules from `winai/memory.md` (if present) so the reviewer flags any violation.
5. **`## 5. Conventions & Design/Theme Rules`** — Relevant stack/conventions from `winai/context.md`, plus exact applicable tokens/rules from `winai/design/DesignSystem.md`, `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`, and matching `winai/design/pages/` paths + visual notes when UI files are in scope.
6. **`## 6. Hard Read-Only & Output Rules`** — Strictly read-only (never edit files or run write commands), never read or search `winai/logs/`, inspect every listed file thoroughly, report only evidence-backed issues with `Severity`, exact `file:line`, details, and suggested fix (or `None found.`), and always return **full, uncondensed findings** to the parent/orchestrator regardless of `summarize_output`.

**Step 2C — Launch all three in parallel in the same turn, choosing the route by `reviewer_model`:**

- **Route 1 — Tier value (`pro` [default], `inherit`, `flash`, or `flash_lite`):** call `invoke_subagent` **three times in parallel in the same turn** using the predefined plugin agents (they ship read-only with a locked tool allowlist), passing `Model: <reviewer_model>` and the full 6-section context package from Step 2B in `Prompt`:
  - `invoke_subagent(TypeName: "edgecasefinder", Role: "Edge Case Finder", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B>")`
  - `invoke_subagent(TypeName: "bughunter", Role: "Bug Hunter", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B>")`
  - `invoke_subagent(TypeName: "security-checker", Role: "Security Checker", Model: <reviewer_model>, Prompt: "<Full 6-section context package from Step 2B>")`
- **Route 2 — Exact model ID (for example `gemini-4-hydrogen-high` or `claude-sonnet-5-5-high`):** `invoke_subagent` and agent files only accept tiers, so exact IDs run through Antigravity `swarm`. This is the only way to pin an exact model.
  1. `swarm(action: "title", title: "WinAI Review: <Scope>")`.
  2. In parallel in the same turn, call `swarm(action: "add", name: "edgecasefinder" | "bughunter" | "security-checker", model: <reviewer_model>, workspace: "inherit", brief: "...")`.
  3. Each `brief` MUST include the full role instructions from the matching file in the plugin's `agents/` folder (`agents/<name>.md` body) **plus** the complete 6-section context package from Step 2B.
  4. After all three have reported, `swarm(action: "kill", name: ...)` each worker (they own no changes, so nothing needs landing).
- **Fallback:** if the configured model is not found, deprecated, unavailable, or out of quota in Antigravity (or if the predefined agents are not found), automatically fall back to `Model: "inherit"` (Route 1; if the agents are missing use `TypeName: "research"` with the role instructions in the prompt) and tell the user in one line.

**Stop calling tools** after launching all three and wait reactively until **all three** have reported.

### 3. Consolidate & Write `winai/suggestions.md`

Once `edgecasefinder`, `bughunter`, and `security-checker` have all returned their reports:
1. Deduplicate overlapping findings (keep security vulnerabilities under `Security Checker Findings`, logic defects under `Bug Hunter Findings`, and boundary/state issues under `Edge Case Finder Findings`).
2. Discard purely speculative concerns not backed by actual code inspected.
3. Sort findings within each section by severity (`Critical` → `High` → `Medium` → `Low`).
4. Write or append to `winai/suggestions.md` using [references/suggestions-template.md](./references/suggestions-template.md):
   - If `winai/suggestions.md` does **not** exist: create it with the template header and this review section.
   - If `winai/suggestions.md` **already exists**: preserve existing unresolved entries and append the new dated review section (`## Review: <Scope> (YYYY-MM-DD)`).
   - If a subagent found zero real issues, record `None found.` under that subsection rather than inventing filler.

### 4. Report Summary

Present a concise summary to the user with:
- A clickable link to `winai/suggestions.md`.
- Finding counts for **Security Checker**, **Bug Hunter**, and **Edge Case Finder** broken down by severity (`Critical / High / Medium / Low`), plus the top 1–3 highest-priority items if any exist.
- Clear next steps: remind the user that no application code was changed, and they can promote confirmed issues into `winai/bugs.md` with `/winai-bug` or ask to fix selected suggestions.
- **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
