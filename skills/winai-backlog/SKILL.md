---
name: winai-backlog
description: >-
  Capture non-operational future app ideas and needs in winai/backlog.md with an auto-incremented
  ID (backlog-001, backlog-002...) and a concise short-to-medium description, asking brief
  clarifying questions when helpful—without doing deep codebase analysis or phase planning.
  Backlog items can later be promoted into full phases via /winai-spec backlog-<id>.
  Use when the user runs /winai-backlog or wants to save an idea for later in WinAI.
---

# WinAI Backlog (`/winai-backlog`)

Capture future app ideas, feature thoughts, and user needs in `winai/backlog.md` so they are never forgotten—without doing heavy codebase exploration, architecture design, or phase planning. Items in `winai/backlog.md` are **non-operational** until the user promotes them into a phase with `/winai-spec backlog-<id>`.

## Constraints

- **Strict Read-Only Planning:** Never edit application source code, configs, or tests. Only create or update `winai/backlog.md` (plus the daily log in `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` when `hold-log` is `[x]`).
- **Stay Lightweight (No Heavy Lifting):** Do **not** deeply scan the codebase, design technical architecture, list target source files, or break work down into implementation subtasks. Leave all deep inspection and planning to `/winai-spec` when the user is ready to promote the backlog item.
- **Non-Operational Storage:** Do **not** create `winai/phases/` files, modify `winai/roadmap.md`, or suggest `/winai-execute` directly on a backlog item. Backlog items are promoted via `/winai-spec backlog-<id>`.
- **Lean Backlog Reading:** When `winai/backlog.md` already exists, do **not** read the full bodies of promoted `[x]` entries unless the user explicitly references one. Scan headers only to find the next ID and check open `[ ]` entries for duplicates.
- **Monotonic IDs:** Always assign `backlog-NNN` as `highest_existing_id + 1` (zero-padded to 3 digits, e.g., `backlog-001`, `backlog-002`). Never reuse IDs from promoted, archived, or removed entries.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` so historical logs never confuse current backlog items.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Determine Next Backlog ID & Check Open Entries

- If `winai/backlog.md` does **not** exist: prepare to create it using the header structure in [references/backlog-template.md](./references/backlog-template.md); check `winai/archives/INDEX.md` (if present) for `Highest Backlog ID` and assign `max_id + 1` (or `backlog-001` if none).
- If `winai/backlog.md` **already exists**:
  - Scan only the `## [ ] backlog-XXX:` / `## [x] backlog-XXX:` headings, any `Highest Backlog ID:` header watermark in `winai/backlog.md`, and `Highest Backlog ID` in `winai/archives/INDEX.md` (if present) to find the highest numeric `backlog-NNN` ID and compute `next_id = max_id + 1` (never reuse archived IDs).
  - Briefly check open (`## [ ]`) titles to see if the idea duplicates or extends an existing open backlog item (if it clearly extends one, ask whether to append to it or create a new ID).

### 2. Minimal Context Check (No Deep Codebase Scan)

- Read `winai/memory.md` (if present) so the captured idea respects any persistent project-wide rules or constraints.
- Optionally skim `## Overview` in `winai/context.md` (only if needed to understand app domain terminology)—do **not** crawl source files or design technical implementation details.
- If the user references or attaches screenshots/mockups in `winai/ref-image/`, inspect them briefly so the description reflects the visual intent.

### 3. Understand the User's Need & Ask Clarifying Questions (When Needed)

Evaluate whether the user's idea has enough clarity to write a useful short-to-medium backlog entry later understood by `/winai-spec`:
- **What is the core idea / problem to solve?**
- **Who is it for or what is the intended user outcome?**
- **Are there any must-have behaviors, rough scope boundaries, or constraints the user already has in mind?**

If the idea is very brief or ambiguous in a way that could be forgotten before speccing later, ask **1–3 concise, focused questions** (using `ask_question` for discrete choices or short numbered questions for open-ended intent) and wait for the user's reply before writing `winai/backlog.md`—keeping it conversational and lightweight (never turn this into a deep technical interview). Still append the daily log entry to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` if `winai/` is initialized and `hold-log` is `[x]`.

If the user's request is already clear enough to capture a solid short-to-medium description, skip straight to Step 4.

### 4. Append Entry to `winai/backlog.md`

Append the new entry using the canonical format in [references/backlog-template.md](./references/backlog-template.md):
- Header: `## [ ] backlog-XXX: <Concise Idea Title>`
- Required fields:
  - `Created`: `YYYY-MM-DD`
  - `Reference Images`: Relative links to screenshots inside `winai/ref-image/` (e.g., `./ref-image/<filename>.png` — brief caption), or `None`
  - `Description`: Short-to-medium (2–5 sentences) clear summary of the idea, user need, and intended value
  - `Key Needs`: Concise bullet list of the main needs, desired behaviors, or constraints captured from the user
  - `Status`: `Backlog`

### 5. Report Summary

Respect `summarize_output` in `winai/settings.md`, and present a concise summary to the user with:
- Assigned Backlog ID (`backlog-XXX`), title, and clickable link to `winai/backlog.md`.
- Brief recap of what was captured.
- Next step: let the user know this idea is saved for later (non-operational) and print the exact command to turn it into a detailed phase whenever they are ready:
  ```text
  /winai-spec backlog-XXX
  ```
- **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
