---
name: winai-archive
description: >-
  Archive closed [x] bugs, completed [x] tasks, and completed [x] review suggestions automatically
  (without asking) and completed [x] phases (after showing which phases will move and asking
  confirmation) into a new versioned folder winai/archives/version<N>/ (version1, version2, ...),
  reset the active winai/roadmap.md to start from Phase 01, and maintain a compact
  winai/archives/INDEX.md while leaving winai/ref-image/ untouched.
  Use when the user runs /winai-archive or asks to archive completed WinAI phases, tasks, bugs,
  and review suggestions.
---

# WinAI Archive (`/winai-archive`)

Keep active `winai/` files lean as a project grows by archiving completed work into clean, isolated version folders (`winai/archives/version1/`, `winai/archives/version2/`, ...) and resetting the active `winai/roadmap.md` to start cleanly from **Phase `01`**.

## Constraints

- **Strict Edit Boundary (`winai/` Only):** Never create, edit, move, or delete any file or folder outside `winai/`.
- **Versioned Snapshot Folders (`winai/archives/version<N>/`):** Every archive run creates a fresh, self-contained version folder (`version1` on the first run, `version2` on the second, etc.) so archived history never piles up into one flat folder and active phases never collide with archived phases.
- **Lossless Archiving (Never Delete):** Never delete completed phase specs, promoted backlog entries, completed task entries, closed bug records, or completed review suggestions. Always move them verbatim into `winai/archives/version<N>/` (`phases/`, `roadmap.md`, `backlog.md`, `tasks.md`, `bugs.md`, `suggestions.md`).
- **Reset Active `winai/roadmap.md` to Start from `01`:** After moving approved completed phases into `winai/archives/version<N>/`:
  - Keep `## Pages` intact in `winai/roadmap.md`.
  - If **no** active phases remain in `winai/roadmap.md`, leave `## Phases` empty so the next `/winai-spec` starts fresh at **Phase `01`** (`phase-01-<slug>.md`).
  - If active `[ ]` (or unarchived) phases **still remain** in `winai/roadmap.md`, renumber them sequentially starting from **`01`** (`Phase 01`, `Phase 02`, ...), updating their headings/links in `winai/roadmap.md` and renaming the matching `winai/phases/phase-XX-<slug>.md` files (plus internal `Phase XX` headers/prerequisites) so the active roadmap cleanly starts from `01`.
- **Keep `winai/ref-image/`, `winai/design/`, and `winai/memory.md` Untouched:** Never move, archive, rename, or delete `winai/memory.md`, `winai/design/` (including `winai/design/pages/`), or anything inside `winai/ref-image/`. When moving files/entries into `winai/archives/version<N>/`, adjust relative image/design links so they stay valid:
  - In moved phase files (`winai/phases/` → `winai/archives/version<N>/phases/`): update `../ref-image/` → `../../../ref-image/` and `../design/` → `../../../design/`.
  - In moved roadmap snapshot, bug entries, task entries, and suggestion entries (`winai/*.md` → `winai/archives/version<N>/*.md`): update `./ref-image/` → `../../ref-image/` and `./design/` → `../../design/`.
- **Bugs, Tasks, Promoted Backlog Items & Completed Suggestions Move Automatically (No Prompt):** Move all closed `## [x] BUG-XXX:` entries from `winai/bugs.md` into `winai/archives/version<N>/bugs.md`, all completed `## [x] TASK-XXX:` entries from `winai/tasks.md` into `winai/archives/version<N>/tasks.md`, all promoted `## [x] backlog-XXX:` entries from `winai/backlog.md` into `winai/archives/version<N>/backlog.md` (keeping all open `## [ ] backlog-XXX:` ideas intact), and all completed `- [x]` findings from `winai/suggestions.md` into `winai/archives/version<N>/suggestions.md` immediately without asking for confirmation.
- **Phases Require Confirmation First:** Always list the exact completed `[x]` phases eligible to move and ask the user to confirm (or exclude any phases they want to keep hot) **before** moving any phase files, updating `winai/roadmap.md`, or renumbering remaining active phases. All items archived during the same `/winai-archive` invocation share the **same** `version<N>` folder.
- **Safety Verification on Completed Phases:** Only treat a phase as eligible to archive if it is marked `[x]` in `winai/roadmap.md` **and** its `winai/phases/phase-XX-*.md` file has zero remaining unchecked `- [ ]` subtasks. If a phase is `[x]` in `roadmap.md` but still has unchecked `- [ ]` subtasks, flag it and do **not** archive it.
- **Keep `winai/archives/INDEX.md` Compact:** Under each `## Version <N> (YYYY-MM-DD)` section, limit each archived phase to **1 concise line** (phase number, title, brief shipped outcome / key modules, and link to `./version<N>/phases/phase-XX-<slug>.md`). Under `Notable Bug Lessons`, record 1-liners **only** for bugs that revealed a durable architectural invariant or recurring trap (skip trivial fixes).
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, move, or archive files under `winai/logs/`—only append new log entries when `hold-log` is `[x]` so historical logs never enter or confuse context.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Procedure

### 1. Check `winai/` Presence & Determine Next Version Number

- Verify `winai/` exists in the workspace. If not, tell the user WinAI is not initialized and recommend `/winai-init`.
- Inspect `winai/archives/` (if it exists) and `winai/archives/INDEX.md` (if it exists) to determine the next version number:
  - If `winai/archives/` does not exist or has no `version<N>` folders yet → `next_version = version1`.
  - Otherwise, find the highest numeric `version<N>` folder → `next_version = version<N+1>`.
- Capture existing `Highest Bug ID`, `Highest Task ID`, `Highest Backlog ID`, and `Highest Suggestion ID` from `winai/archives/INDEX.md` (if present).
- Scan `winai/bugs.md` (if present), `winai/tasks.md` (if present), `winai/backlog.md` (if present), `winai/suggestions.md` (if present), and `winai/roadmap.md` (if present) to identify:
  - All closed `## [x] BUG-XXX:` entries (and compute `highest_bug_id` across `INDEX.md`, open `[ ]` bugs, and closed `[x]` bugs).
  - All completed `## [x] TASK-XXX:` entries (and compute `highest_task_id` across `INDEX.md`, open `[ ]` tasks, and completed `[x]` tasks).
  - All promoted `## [x] backlog-XXX:` entries (and compute `highest_backlog_id` across `INDEX.md`, open `[ ]` backlog items, and promoted `[x]` backlog items).
  - All completed `- [x]` suggestion items (including their indented detail bullets) in `winai/suggestions.md`, and compute `highest_suggestion_id` across `INDEX.md`, the `Highest Suggestion ID:` header in `winai/suggestions.md`, and all `SUG-NNN` items.
  - All completed `- [x] **Phase XX:` entries in `winai/roadmap.md`.
- If there are **0 closed bugs**, **0 completed tasks**, **0 promoted backlog items**, **0 completed suggestions**, and **0 completed phases** eligible to archive, report that everything is already clean and stop (do not create an empty `version<N>` folder).

### 2. Archive Closed `[x]` Bugs, Completed `[x]` Tasks, Promoted `[x]` Backlog Items & Completed `[x]` Suggestions Immediately into `winai/archives/<next_version>/`

If `winai/bugs.md` contains one or more closed `## [x] BUG-XXX:` entries:

1. Create `winai/archives/<next_version>/` (if not yet created in this run).
2. Write `winai/archives/<next_version>/bugs.md` with header `# Archived Bugs (<next_version>)\n\n> Verbatim archive of closed WinAI bug entries moved from \`winai/bugs.md\`.` followed by every closed `## [x] BUG-XXX:` section verbatim (adjusting any `./ref-image/` links in the moved blocks to `../../ref-image/`).
3. Remove those moved closed entries from `winai/bugs.md`, leaving all open `## [ ] BUG-XXX:` entries untouched, and update the archive pointer near the top of `winai/bugs.md`:
   ```markdown
   > Archived bugs: see [archives/INDEX.md](./archives/INDEX.md) · Latest: <next_version> · Highest Bug ID: BUG-<NNN>
   ```

If `winai/tasks.md` contains one or more completed `## [x] TASK-XXX:` entries:

1. Create `winai/archives/<next_version>/` (if not yet created in this run).
2. Write `winai/archives/<next_version>/tasks.md` with header `# Archived Tasks (<next_version>)\n\n> Verbatim archive of completed WinAI task entries moved from \`winai/tasks.md\`.` followed by every completed `## [x] TASK-XXX:` section verbatim (adjusting any `./ref-image/` links in the moved blocks to `../../ref-image/`).
3. Remove those moved completed entries from `winai/tasks.md`, leaving all open `## [ ] TASK-XXX:` entries untouched, and update the archive pointer near the top of `winai/tasks.md`:
   ```markdown
   > Archived tasks: see [archives/INDEX.md](./archives/INDEX.md) · Latest: <next_version> · Highest Task ID: TASK-<NNN>
   ```

If `winai/backlog.md` contains one or more promoted `## [x] backlog-XXX:` entries:

1. Create `winai/archives/<next_version>/` (if not yet created in this run).
2. Write `winai/archives/<next_version>/backlog.md` with header `# Archived Backlog (<next_version>)\n\n> Verbatim archive of promoted (\`[x]\`) WinAI backlog ideas moved from \`winai/backlog.md\`.` followed by every promoted `## [x] backlog-XXX:` section verbatim (adjusting any `./ref-image/` links in the moved blocks to `../../ref-image/`).
3. Remove those moved promoted entries from `winai/backlog.md`, leaving all open `## [ ] backlog-XXX:` ideas untouched, and update the archive pointer near the top of `winai/backlog.md`:
   ```markdown
   > Archived backlog: see [archives/INDEX.md](./archives/INDEX.md) · Latest: <next_version> · Highest Backlog ID: backlog-<NNN>
   ```

If `winai/suggestions.md` contains one or more completed `- [x]` suggestion items:

1. Create `winai/archives/<next_version>/` (if not yet created in this run).
2. Write `winai/archives/<next_version>/suggestions.md` with header `# Archived Suggestions (<next_version>)\n\n> Verbatim archive of completed (\`[x]\`) WinAI review suggestions moved from \`winai/suggestions.md\`.` followed by the completed `- [x]` items (and their indented detail bullets) verbatim, grouped under their original `## Review: ...` and `### ... Findings` headings (adjusting any `./ref-image/` links in the moved blocks to `../../ref-image/`).
3. Remove those moved `- [x]` items from `winai/suggestions.md`, keeping all unchecked `- [ ]` items intact:
   - If a `### ... Findings` subsection has zero remaining `- [ ]` items after moving its `- [x]` items, remove that now-empty subsection.
   - If an entire `## Review: ...` section has zero remaining `- [ ]` items after moving its `- [x]` items, remove that now-empty review section from `winai/suggestions.md`.
   - **Refresh `## Index` & Keep `Highest Suggestion ID` Monotonic:** Update the top `## Index` table in `winai/suggestions.md`—removing rows for fully archived reviews and updating `Open / Total` counts (and remaining section counts/IDs) for reviews that still have open `[ ]` items—while keeping `> Highest Suggestion ID: SUG-<NNN>` monotonic (never decrement or reuse archived IDs).
   - Add or update the archive pointer near the top of `winai/suggestions.md`:
     ```markdown
     > Archived suggestions: see [archives/INDEX.md](./archives/INDEX.md) · Latest: <next_version> · Highest Suggestion ID: SUG-<NNN>
     ```

Update `winai/archives/INDEX.md` (following [references/archive-index-template.md](./references/archive-index-template.md)) with `Latest Version`, `Highest Bug ID`, `Highest Task ID`, `Highest Backlog ID`, `Highest Suggestion ID`, `Last Archived`, snapshot links for any files created in `<next_version>`, and any notable bug lessons for this `<next_version>`.

### 3. Show Eligible Completed `[x]` Phases & Ask Confirmation

For each `- [x] **Phase XX:` entry in `winai/roadmap.md`:
- Check its matching `winai/phases/phase-XX-*.md` file (if it exists) to verify it has zero unchecked `- [ ]` subtasks.
- Separate into:
  - **Eligible to archive:** `[x]` in `roadmap.md` and all subtasks `- [x]` (or no spec file).
  - **Skipped (incomplete subtasks):** `[x]` in `roadmap.md` but still has unchecked `- [ ]` subtasks.

- If **0 phases** are eligible to archive: report the completed bug/task/suggestion archive results (from Step 2, targeting `winai/archives/<next_version>/`) and note that no completed phases were eligible, then stop.
- If **1 or more phases** are eligible:
  1. Report what was already archived for bugs/tasks/suggestions in Step 2 into `winai/archives/<next_version>/` (if any).
  2. List every eligible completed phase (`Phase XX: <Title>` + file path) that will move into `winai/archives/<next_version>/phases/`, plus note that `winai/roadmap.md` will be reset to start from **Phase `01`** (renumbering any remaining active phases from `01` if any stay active).
  3. Ask the user to confirm before moving phases (using `ask_question`, e.g., `"Move all <N> completed phases listed above into winai/archives/<next_version>/ and reset winai/roadmap.md to start from Phase 01?"` with options `"(Recommended) Yes — archive to winai/archives/<next_version>/ and reset roadmap to 01"` and `"No — keep phases where they are"`, letting the user specify exceptions via Other if they want to keep recent phases hot).
  4. **STOP here** until the user responds.

### 4. Move Approved Phases to `winai/archives/<next_version>/`, Reset `winai/roadmap.md` to `01` & Update `INDEX.md`

Once the user confirms which phases to archive:

1. Ensure `winai/archives/<next_version>/phases/` exists.
2. Save the archived phase entries verbatim into `winai/archives/<next_version>/roadmap.md` (with header `# Archived Roadmap (<next_version>)`, preserving each archived phase's entry block and adjusting any `./ref-image/` links to `../../ref-image/` while keeping `./phases/phase-XX-<slug>.md` links intact).
3. For each approved phase:
   - Move `winai/phases/phase-XX-<slug>.md` to `winai/archives/<next_version>/phases/phase-XX-<slug>.md` (preserving all content verbatim, updating any `../ref-image/` links to `../../../ref-image/`).
   - Remove that phase's entry block from `winai/roadmap.md`.
   - Record a single concise line under `## Version <N> (YYYY-MM-DD)` → `Archived Phases` in `winai/archives/INDEX.md`:
     ```markdown
     - **Phase XX: <Phase Title>** — <1-line summary of shipped feature & key modules> ([spec](./<next_version>/phases/phase-XX-<slug>.md))
     ```
4. **Reset Active `winai/roadmap.md` to Start from Phase `01`:**
   - Preserve `## Pages` untouched in `winai/roadmap.md`.
   - If any active/unarchived phases remain in `winai/roadmap.md`, renumber them sequentially starting from **`01`** (`Phase 01`, `Phase 02`, ...):
     - Update each remaining phase heading (`- [ ] **Phase 01: ...**`) and `Detail` link (`./phases/phase-01-<slug>.md`) in `winai/roadmap.md`.
     - Rename the corresponding files in `winai/phases/` (`phase-01-<slug>.md`, `phase-02-<slug>.md`, ...) and update their internal `Phase XX` title/metadata/prerequisite references so all links and phase numbers stay 100% consistent.
   - If zero phases remain in `winai/roadmap.md`, leave `## Phases` empty so the next `/winai-spec` begins at `Phase 01`.
   - Add or update the 1-line archive pointer right under the top intro blockquote of `winai/roadmap.md`:
     ```markdown
     > Archived versions: see [archives/INDEX.md](./archives/INDEX.md) · Latest: <next_version>
     ```
5. Update `## Summary` in `winai/archives/INDEX.md` (`Latest Version: <next_version>`, `Highest Bug ID`, `Highest Task ID`, `Highest Backlog ID`, `Highest Suggestion ID`, `Last Archived`).
6. Leave `winai/ref-image/` untouched.

### 5. Report Summary

Respect `summarize_output` in `winai/settings.md` for conciseness, and report:
- Target version folder created (`winai/archives/<next_version>/`) and counts of archived phases, tasks, bugs, and suggestions (with clickable links to `winai/archives/INDEX.md`, `winai/archives/<next_version>/`, and `winai/roadmap.md`).
- Confirmation that `winai/roadmap.md` now starts from **Phase `01`** (noting any renumbered remaining active phases, or that it is ready for a fresh Phase `01`).
- Confirmation that `winai/ref-image/` was left untouched and no application code was modified.
- **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md` (including when pausing for phase confirmation).
