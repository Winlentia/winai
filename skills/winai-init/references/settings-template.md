# WinAI Settings

> Project-level settings for WinAI. `/winai-init`, `/winai-spec`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-execute`, `/winai-tests`, and `/winai-reviewer` read this file. Edit the values below; missing keys fall back to the defaults shown.
> **Model Fallback:** Some model IDs listed below may be deprecated, renamed, or unavailable in your Antigravity version/plan. Whenever a configured model is not found, unavailable, or out of quota, WinAI automatically falls back to `inherit` (your active conversation model) and tells you in one line.

## Output

- [ ] **summarize_output** — Check (`[x]`) to make every primary WinAI workflow return a short, high-level summary in its chat reply to you. Does **not** apply to subagents, swarm workers, or `winai/` files—the parent/orchestrator always receives full subagent details and writes complete state files.

## Logging

- [x] **hold-log** — Check (`[x]`, default) to automatically log every WinAI turn (timestamp, full verbatim request, attached images saved as JPEGs in `images/`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` (e.g., `winai/logs/2026-12-06/2026-12-06.md`). Logs are **write-only**—WinAI skills only append to them and never read them back into context. Uncheck (`[ ]`) to disable daily logging.

## Post-Execute Automation

> Post-execute checks run **behind the current chat** in fresh isolated `self` subagent contexts (zero parent execution history replayed, no separate sidebar chats) and **strictly sequentially** (`Tests` first → `Review` second, never in parallel).

- [ ] **auto_run_tests** — Check (`[x]`) to automatically run `/winai-tests` behind the current chat right after `/winai-execute` finishes a phase or bug, instead of asking first.
- [ ] **auto_run_review** — Check (`[x]`) to automatically run `/winai-reviewer` behind the current chat right after `/winai-execute` finishes a phase or bug (strictly after `/winai-tests` completes if tests run), instead of asking first.

### Task Execution (`/winai-execute task <ID>` Only)

> These four toggles apply **only** to `/winai-execute task <ID>` and do not affect phases or bugs.

- [ ] **task_auto_run_tests** — Check (`[x]`) to automatically run `/winai-tests` behind the current chat right after `/winai-execute task <ID>` finishes, instead of asking first.
- [ ] **task_auto_run_review** — Check (`[x]`) to automatically run `/winai-reviewer` behind the current chat right after `/winai-execute task <ID>` finishes (strictly after `/winai-tests` completes if tests run), instead of asking first.
- [ ] **task_disable_run_tests** — Check (`[x]`) to skip `/winai-tests` completely after `/winai-execute task <ID>` without asking (takes precedence over `task_auto_run_tests`).
- [ ] **task_disable_run_review** — Check (`[x]`) to skip `/winai-reviewer` completely after `/winai-execute task <ID>` without asking (takes precedence over `task_auto_run_review`).

## Execution & Token Efficiency

- **max_workers:** 3 — Soft cap on parallel authoring workers per wave (groups small or coupled files into 2–3 cohesive workstreams instead of spawning 1 worker per small file).
- **swarm_workspace:** share — Options: `share` | `inherit`. `share` = write-first in isolated git worktrees (workers never install packages, symlink local dependency/cache folders, or run full build/test suites; coordinator lands files and verifies once in the main workspace). `inherit` = workers edit strictly non-overlapping files directly in the main workspace using existing local toolchains/dependencies with zero copy or landing overhead.
- **dedicated_verifier:** auto — Options: `auto` | `always` | `never`. `auto` = spawn a dedicated `verifier` worker only when 4+ authoring workers exist (for 2–3 workers, the coordinator runs the Verification Gate once directly); `always` = always spawn `verifier` on multi-worker swarms; `never` = coordinator always verifies directly. Whenever spawned, `verifier` is the sole runner of the Verification Gate (no duplicate coordinator run).
- **max_task_timeout:** 6m — Maximum duration per shell command (`run_command` — tests, builds, typechecks, lints, smoke checks) and stall-watchdog interval for background subagents/swarm workers (formats: `6m`, `360s`, `3m`, `1m30s`, or bare positive integer in seconds; default `6m` = `360s`). Timed-out shell commands are inspected via `manage_task(status)`, killed via `manage_task(kill)`, and allowed at most 1 smart retry only if a concrete hang cause (such as watch mode) is fixed; stalled background subagents/workers are detected and terminated via a bounded `schedule` watchdog.

## Models

- **worker_model:** Gemini Helium (High)
- **verifier_model:** Gemini Helium (Medium)
- **tester_model:** Gemini Helium (High)
- **reviewer_model:** pro

## What Each Setting Controls

- **max_workers** — maximum parallel authoring workers per swarm wave in `/winai-execute` and `/winai-tests` (unless a phase spans genuinely large independent subsystems and you raise this cap).
- **swarm_workspace** — workspace isolation mode passed to `swarm` authoring workers in `/winai-execute` and `/winai-tests` (`share` or `inherit`).
- **dedicated_verifier** — whether `/winai-execute` spawns a read-only `verifier` swarm worker (`auto`, `always`, or `never`).
- **max_task_timeout** — hard timeout per shell command (`NotificationTimeoutSeconds` + `manage_task(kill)`) and stall-watchdog interval for background subagents/swarm workers across `/winai-execute`, `/winai-tests`, `/winai-reviewer`, and any WinAI verification/command execution (default `6m` = `360s`).
- **worker_model** — authoring swarm workers created by `/winai-execute` (defaults to `Gemini Helium (High)` for strong implementation quality with balanced token usage).
- **verifier_model** — the read-only swarm `verifier` created by `/winai-execute` when enabled by `dedicated_verifier` (defaults to `Gemini Helium (Medium)`).
- **tester_model** — both the behind-the-chat `WinAI Tests` subagent launched by `/winai-execute` and test-writing swarm workers created by `/winai-tests` (defaults to `Gemini Helium (High)` for strong test quality with lower token burn).
- **reviewer_model** — both the behind-the-chat `WinAI Reviewer` subagent launched by `/winai-execute` and the three read-only reviewers (`edgecasefinder`, `bughunter`, `security-checker`) in `/winai-reviewer` (defaults to `pro`; accepts tiers or display names like `Gemini Helium (High)` directly in `invoke_subagent`).

## Valid Models (Copy & Paste)

> **Note:** Antigravity's available model catalog changes over time—some model IDs below may be deprecated, unused, or unavailable on your Antigravity version or plan. Display names (such as `Gemini Helium (High)`) work natively in **both** `invoke_subagent` and `swarm`. If any configured model is not found or cannot be used, WinAI automatically falls back to `inherit` (your current active model) without failing. You can check currently supported model IDs in Antigravity's model picker or via `swarm(action: "models")`.

### Special / Tier Values

- `inherit` — Use the current conversation's active model (works for all 4 model settings)
- `pro` — Subagent Pro tier (`invoke_subagent` / `reviewer_model` / `tester_model` behind-the-chat subagents)
- `flash` — Subagent Flash tier (`invoke_subagent` / `reviewer_model` / `tester_model` behind-the-chat subagents)
- `flash_lite` — Subagent Flash Lite tier (`invoke_subagent` / `reviewer_model` / `tester_model` behind-the-chat subagents)

### Gemini Helium

- `Gemini Helium (XHigh)`
- `Gemini Helium (High)`
- `Gemini Helium (Medium)`
- `Gemini Helium (Low)`

### Gemini 4 Neon

- `gemini-4-neon-xhigh` — Gemini 4 Neon (XHigh)
- `gemini-4-neon-high` — Gemini 4 Neon (High)
- `gemini-4-neon-medium` — Gemini 4 Neon (Medium)
- `gemini-4-neon-low` — Gemini 4 Neon (Low)

### Gemini 4 Carbon

- `gemini-4-carbon-high` — Gemini 4 Carbon (High)
- `gemini-4-carbon-medium` — Gemini 4 Carbon (Medium)
- `gemini-4-carbon-low` — Gemini 4 Carbon (Low)

### Gemini 4 Argon

- `gemini-4-argon-high` — Gemini 4 Argon (High)
- `gemini-4-argon-medium` — Gemini 4 Argon (Medium)
- `gemini-4-argon-low` — Gemini 4 Argon (Low)

### Gemini 3.8 Flash

- `gemini-3.8-flash-high` — Gemini 3.8 Flash (High)
- `gemini-3.8-flash-medium` — Gemini 3.8 Flash (Medium)
- `gemini-3.8-flash-low` — Gemini 3.8 Flash (Low)

### Orchestrator

- `gemini-pro-orchestrator-neon` — Orchestrator (Neon)
- `gemini-pro-orchestrator` — Orchestrator (Carbon)
- `gemini-pro-orchestrator-argon` — Orchestrator (Argon)

### Claude 5.5

- `claude-opus-5-5-high` — Claude Opus 5.5 (High)
- `claude-opus-5-5-medium` — Claude Opus 5.5 (Medium)
- `claude-opus-5-5-low` — Claude Opus 5.5 (Low)
- `claude-sonnet-5-5-high` — Claude Sonnet 5.5 (High)
- `claude-sonnet-5-5-medium` — Claude Sonnet 5.5 (Medium)
- `claude-sonnet-5-5-low` — Claude Sonnet 5.5 (Low)

### Other

- `gpt-oss-120b-medium` — GPT-OSS 120B (Medium)
