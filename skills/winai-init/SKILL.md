---
name: winai-init
description: >-
  Scan the current workspace codebase and create or incrementally refresh winai/context.md
  with tech stack, folder structure, dependencies, conventions, verification commands, and findings.
  Use when the user runs /winai-init or asks to initialize or refresh WinAI project context.
---

# WinAI Init (`/winai-init`)

Analyze the current workspace codebase and generate (or incrementally refresh) `winai/context.md` so downstream `/winai-spec`, `/winai-bug`, and `/winai-execute` workflows share an accurate, low-token-overhead baseline.

## Constraints

- **Read-Only Outside `winai/`:** Never modify application code, configs, or tests. Only create or update files inside `winai/` (`winai/context.md`, `winai/memory.md`, `winai/design/DesignSystem.md`, `winai/design/StyleGuideWhiteTheme.md`, `winai/design/StyleGuideDarkTheme.md`, `winai/design/pages/`, `winai/settings.md`, and the `winai/ref-image/` folder).
- **Smart Incremental Update:** If `winai/context.md` already exists, refresh auto-discovered facts while preserving user-authored content under `## Notes & Decisions` and any explicit manual annotations. Never overwrite an existing `winai/memory.md`, `winai/design/DesignSystem.md`, `winai/design/StyleGuideWhiteTheme.md`, or `winai/design/StyleGuideDarkTheme.md`, and never delete or overwrite existing files or subfolders inside `winai/design/pages/` or `winai/ref-image/`.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` so historical logs never confuse current context.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Check Existing Context

Check whether `winai/context.md` already exists:
- If it exists, read it first so you can preserve `## Notes & Decisions`, keep track of previously logged `Findings` (marking fixed ones as resolved or removing stale items with a brief note in your reply), and avoid losing user-curated context.

### 2. Inspect the Codebase

Read key repository files in parallel to build a complete, accurate picture:
- **Root & Layout:** Top-level directory tree (2-3 levels deep, excluding `.git/`, `node_modules/`, `dist/`, `build/`, `.venv/`, `target/`, `winai/logs/`, and other generated artifacts).
- **Manifests & Dependencies:** `package.json`, `pyproject.toml`, `requirements.txt`, `Cargo.toml`, `go.mod`, `Gemfile`, `pom.xml`, `build.gradle`, `Package.swift`, `composer.json`, etc.
- **Tooling & Verification Commands:** Scripts in `package.json`, `Makefile`, `justfile`, CI workflows (`.github/workflows/*`), linter/formatter configs (`.eslintrc*`, `biome.json`, `ruff.toml`, `tsconfig.json`, etc.), and test configs.
- **Architecture & Conventions:** Sample 2-4 representative source files and entry points to observe naming conventions, module organization, error-handling patterns, state management, and coding style.
- **Missing Setup & Tech Debt:** Note absent tests, missing linters/formatters, broken/missing docs, outdated configs, security hygiene gaps, or structural debt.

### 3. Initialize `winai/ref-image/`, `winai/design/`, `winai/memory.md`, and Write or Update `winai/context.md`

- Ensure `winai/ref-image/` exists for user-supplied screenshots, UI mockups, and visual bug evidence (if the folder does not exist yet, create `winai/ref-image/.gitkeep`; if it already exists, leave its contents untouched).
- Ensure `winai/memory.md` exists: if it does **not** exist yet, create it from [references/memory-template.md](./references/memory-template.md) so the user can add persistent project-specific rules (e.g., UX invariants or domain constraints) that every WinAI command will always read and obey. If `winai/memory.md` already exists, leave it completely untouched.
- Ensure `winai/design/DesignSystem.md` exists: if it does **not** exist yet, create it containing only the first-line notice:
  ```markdown
  > All design system rules and changes should be documented in this file.
  ```
  If `winai/design/DesignSystem.md` already exists, leave it completely untouched.
- Ensure `winai/design/StyleGuideWhiteTheme.md` exists: if it does **not** exist yet, create it containing only the first-line notice:
  ```markdown
  > White (light) theme style guide — document or paste light-theme colors, surfaces, borders, and styling tokens here (optional if the app is dark-only).
  ```
  If `winai/design/StyleGuideWhiteTheme.md` already exists, leave it completely untouched.
- Ensure `winai/design/StyleGuideDarkTheme.md` exists: if it does **not** exist yet, create it containing only the first-line notice:
  ```markdown
  > Dark theme style guide — document or paste dark-theme colors, surfaces, borders, and styling tokens here (optional if the app is light-only).
  ```
  If `winai/design/StyleGuideDarkTheme.md` already exists, leave it completely untouched.
- Ensure `winai/design/pages/` exists for user-supplied page-specific design assets (HTML/code mockups, images, screenshots, SVGs, notes, etc., optionally organized in nested subfolders per page): if the folder does **not** exist yet, create `winai/design/pages/.gitkeep`; if it already exists, leave all existing files and subfolders completely untouched.
- Ensure `winai/settings.md` exists: if it does **not** exist, create it from [references/settings-template.md](./references/settings-template.md) (defaults: `- [ ] **summarize_output**`, `- [x] **hold-log**`, post-execute automation toggles `- [ ] **auto_run_tests**`, `- [ ] **auto_run_review**`, task-only `- [ ] **task_auto_run_tests**`, `- [ ] **task_auto_run_review**`, `- [ ] **task_disable_run_tests**`, `- [ ] **task_disable_run_review**`, `max_workers: 3`, `swarm_workspace: share`, `dedicated_verifier: auto`, `max_task_timeout: 3m`, `worker_model: Gemini Helium (High)`, `verifier_model: Gemini Helium (Medium)`, `tester_model: Gemini Helium (High)`, `reviewer_model: pro`). If it already exists, leave it untouched.
- Write or update `winai/context.md` using the canonical structure defined in [references/context-template.md](./references/context-template.md).

Ensure these sections are accurate, concrete, and concise:
1. **Overview:** One-paragraph summary of what the project does and its primary runtime.
2. **Tech Stack:** Languages, frameworks, databases, UI libraries, build tools, and infrastructure.
3. **Folder Structure:** Annotated directory tree of meaningful source/config/test folders.
4. **Key Dependencies:** Core runtime and dev dependencies grouped logically (avoid dumping hundreds of transitive packages).
5. **Conventions & Patterns:** Observed code style, naming, architecture layers, and workflow patterns.
6. **Verification Commands:** Exact commands for build, typecheck, lint, and tests (mark any unavailable check explicitly as `Not configured`). This section directly powers the `/winai-execute` Verification Gate.
7. **Findings:** Categorized list of missing setup, tech debt, or risks with concrete file paths and impact.
8. **Notes & Decisions:** Preserve existing user notes verbatim when refreshing; initialize with a brief placeholder if creating fresh.

### 4. Report Summary

Respond concisely to the user with:
- A clickable link to `winai/context.md` and whether it was created fresh or incrementally refreshed.
- Confirmation that `winai/settings.md` exists and tell the user they can configure `summarize_output`, `hold-log` (enabled by default; logs daily activity and attached images to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md`), post-execute behind-the-chat automation (`auto_run_tests`, `auto_run_review`, plus task-only `task_auto_run_tests`, `task_auto_run_review`, `task_disable_run_tests`, `task_disable_run_review`), execution/token-efficiency settings (`max_workers`, `swarm_workspace`, `dedicated_verifier`, `max_task_timeout` [default `3m`]), and model settings (`worker_model`, `verifier_model`, `tester_model`, `reviewer_model` — noting that if any listed model ID is deprecated or not found in Antigravity, WinAI automatically falls back to `inherit`) there.
- Confirmation that `winai/memory.md` is ready (tell the user they can add persistent project-specific rules there—e.g., `"When deleting any item, always show a confirmation dialog first"`—and every WinAI command will always read and follow them).
- Confirmation that `winai/design/` (`DesignSystem.md`, `StyleGuideWhiteTheme.md`, `StyleGuideDarkTheme.md` — populate either theme file or both depending on which themes the app supports — plus `pages/` for page-specific HTML/code/image design assets and subfolders) and `winai/ref-image/` (for screenshots or design references) are ready.
- Key highlights: detected stack, discovered verification commands, and the top findings.
- Suggested next step: run `/winai-spec` to create a roadmap and phase specs, or `/winai-bug` to log an issue.
- **Daily Log (`hold-log` — Write-Only):** If `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
