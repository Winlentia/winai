---
name: winai-spec
description: >-
  Read user requirements (or a backlog-<id> entry from winai/backlog.md), winai/context.md,
  winai/memory.md, winai/design/DesignSystem.md, and applicable theme style guides
  (winai/design/StyleGuideWhiteTheme.md / winai/design/StyleGuideDarkTheme.md), proactively ask
  clarifying questions on any undetailed requirements, present a short summary of planned changes
  to winai/ and ask permission to proceed, then write or update winai/roadmap.md,
  winai/phases/phase-XX-<slug>.md specification files, and (when speccing from backlog) mark the
  promoted backlog-<id> entry [x] in winai/backlog.md after approval.
  Use when the user runs /winai-spec (including /winai-spec backlog-<id>) or asks to spec or plan
  features and phases in WinAI.
---

# WinAI Spec (`/winai-spec`)

Turn user requirements into a structured, phased execution plan stored under `winai/` using a strict clarification, proposal, and permission flow.

## Constraints

- **Strict Read-Only Planning:** Never modify application source code, project configs, or tests. Only write planning/spec files inside `winai/` (`winai/roadmap.md`, `winai/phases/phase-XX-<slug>.md`, and marking promoted `backlog-XXX` entries `[x]` in `winai/backlog.md`) after user approval. *(Daily logging to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` and `winai/logs/YYYY-MM-DD/images/` when `hold-log` is `[x]` is still allowed on every turn, including while waiting for approval.)*
- **Proactively Ask Undetailed Questions:** Never silently assume missing requirements. Actively check for underspecified details (scope, user flows, UI/UX, data models, APIs, edge cases, constraints) and ask focused clarifying questions before proposing the final plan.
- **Mandatory Pre-Write Permission Gate:** Always present a short summary of the exact changes planned for `winai/` (files to create/update and concise phase overview) and ask the user for permission to proceed **before** writing or modifying any planning/spec file inside `winai/` (`winai/roadmap.md`, `winai/phases/phase-XX-<slug>.md`, or `winai/backlog.md`). This gate does **not** block appending the daily log entry to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` (and saving attached images) when `winai/` is initialized and `hold-log` is `[x]`.
- **Master-Detail Split:** Keep `winai/roadmap.md` concise with a `## Pages` inventory (for UI projects: page name/route + 1-line description, including distinct states like empty vs. populated views) and structured per-phase fields (`- [ ] **Phase XX: <Title>**`, `Description`, `Related Pages`, `Reference Images`, and `Detail` link). Put detailed specs, file lists, and subtasks exclusively in `winai/phases/phase-XX-<slug>.md`.
- **Smart Incremental Updates:** When `winai/roadmap.md` already exists, preserve existing phases (especially completed `[x]` and in-progress phases) and append newly planned phases with the next sequential phase number, unless the user explicitly asks to revise an unstarted phase or replace the roadmap.
- **Write-Only Daily Logs (`winai/logs/`):** Never read, grep, search, or load files under `winai/logs/` into context—only append new log entries when `hold-log` is `[x]` so historical logs never confuse current specs.
- **Objective Technical Peer (No Sycophancy):** Avoid sycophancy and filler validation phrases (e.g., `"you're completely right"`, `"great idea"`). If the user's ideas, requirements, or assumptions have flaws, gaps, or better alternatives, critique them directly and objectively.

## Stage 1: Proposal & Permission (No Roadmap/Phase Writes Yet)

### 1. Gather Context

- **Backlog Input (`/winai-spec backlog-<id>`):** If the user passes one or more backlog IDs (e.g., `/winai-spec backlog-001`, `/winai-spec backlog-1`, or multiple IDs), read `winai/backlog.md` and locate the matching `## [ ] backlog-XXX:` entry (matching zero-padded or unpadded numeric IDs case-insensitively). Use that entry's `Description`, `Key Needs`, and any linked `Reference Images` as the primary requirements seed, combined with any extra instructions the user added in the prompt. If the ID is missing from `winai/backlog.md`, inform the user; if it is already marked `[x]`, confirm whether they want to re-spec or extend it. Because backlog entries are intentionally lightweight, perform full codebase inspection and detailed requirement discovery below.
- Read `winai/context.md`. If it does not exist, inform the user that `winai/context.md` is missing—offer to run `/winai-init` first, or (if the user wants to proceed immediately) perform a targeted read-only inspection of the relevant codebase areas.
- Read `winai/memory.md` (if present) and treat all non-comment rules in it as mandatory, persistent project-wide constraints across every planned phase, user flow, UX interaction, and verification check.
- Read `winai/design/DesignSystem.md` (if present) and the applicable theme style guide(s)—`winai/design/StyleGuideWhiteTheme.md` (white/light theme), `winai/design/StyleGuideDarkTheme.md` (dark theme), or **both** if the app supports both themes—so UI architecture, styling, tokens, and component specifications stay aligned with the project's documented design system and theme guides.
- Check `winai/design/pages/` (including any nested subfolders) for page-specific design assets (HTML/code mockups, images, screenshots, SVGs, notes, etc.) related to the requested pages or features, and inspect only the relevant page files/subfolders so page specs and UI architecture match them.
- Read `winai/roadmap.md` if it already exists to preserve existing phases and determine the next phase number (if `winai/roadmap.md` has no active phases—such as right after `/winai-archive`—start fresh at **Phase `01`**).
- Read `winai/archives/INDEX.md` if it exists (never bulk-read `winai/archives/version*/`) so newly planned phases account for previously shipped features and notable bug lessons across archived versions (without carrying over archived phase numbers into the active roadmap).
- Check `winai/ref-image/` if the user mentions screenshots/mockups (or if relevant reference images already exist there) and inspect those images so architectural and UI specs match the visual intent.
- Inspect any existing source files directly relevant to the user's requirements so phase boundaries and file targets match reality.

### 2. Ask Clarifying Questions on Undetailed Areas

Before drafting the roadmap and phase breakdown, actively audit the user's requirements for anything undetailed or ambiguous:
- **Scope & Boundaries:** What is explicitly in scope vs. out of scope?
- **User Flows & UX/Design:** Interaction details, states (loading/empty/error), responsive behavior, and alignment with `winai/design/DesignSystem.md`, applicable theme style guides (`winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`), any page-specific assets in `winai/design/pages/`, or any screenshots in `winai/ref-image/`.
- **Architecture & Data:** Data models, storage/persistence, API contracts, third-party integrations, or state ownership.
- **Edge Cases & Constraints:** Permissions/auth, backwards compatibility, migrations, performance targets, or failure handling.

If any meaningful details are missing or ambiguous, **stop and ask focused clarifying questions first** (use `ask_question` with recommended defaults for discrete decisions, or concise numbered questions for open-ended details) and wait for the user's answers before moving to Step 3—still appending the daily log entry (and saving any attached images) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` if `winai/` is initialized and `hold-log` is `[x]`. Only skip this step if the user's prompt is already fully specified with no meaningful ambiguities, and still list any minor assumptions explicitly in Step 4.

### 3. Plan Phases & Summarize `winai/` Changes

Design the page inventory (for UI projects) and phase breakdown without writing any files yet:
- For projects with a UI, map out the `## Pages` list (page/view name, route if applicable, and a short 1-line description—covering key states like empty vs. populated views and major modals/fallbacks, and suggesting any missing essential pages).
- Break the work into logical, independently verifiable phases ordered by dependency.
- Keep each phase scoped so it can be executed and verified cleanly in one `/winai-execute phase <N>` run.
- Assign zero-padded phase numbers (`01`, `02`, ...) and concise kebab-case slugs (`phase-01-auth-foundation.md`).
- Map each phase to its `Related Pages` (or `[]` for backend/infra phases).
- If appending to an existing `winai/roadmap.md`, continue numbering from `last_phase + 1` and plan to leave existing `[x]` / `[ ]` entries intact.

### 4. Ask Permission to Proceed (Mandatory Stop)

Present a **short summary** of the exact changes you are going to make in `winai/`:
- **Files to create/update:** e.g., create/update `winai/roadmap.md`, create `winai/phases/phase-01-<slug>.md`, `winai/phases/phase-02-<slug>.md`, etc., and (if speccing from `winai/backlog.md`) mark `backlog-XXX` as `[x]` (`Promoted to Phase XX`) in `winai/backlog.md`.
- **Phase summary:** 1-line summary per proposed phase, plus any key trade-offs or assumptions.

Then explicitly ask the user for permission to proceed:
> Shall I proceed with writing these changes to `winai/`, or would you like to adjust anything first?

**STOP here.** Do not create or modify `winai/roadmap.md`, `winai/phases/*`, or `winai/backlog.md` until the user grants permission. *(If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md`, still append this turn's entry—`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved under `winai/logs/YYYY-MM-DD/images/`, key commands, and 1–3 sentence summary of the proposal waiting for approval—to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` before finishing your turn.)*

## Stage 2: Apply Approved Changes to `winai/`

Once the user gives permission (incorporating any adjustments they requested):

1. Create or incrementally update `winai/roadmap.md` following [references/roadmap-template.md](./references/roadmap-template.md), including the concise `## Pages` section (for UI projects) and `Description`, `Related Pages` (page names or `[]`), `Reference Images` (paths under `./ref-image/...`, or `[]` if none), and `Detail` link for every phase.
2. For each newly approved phase that does not yet have a spec file (or any unstarted phase the user asked to revise), create `winai/phases/phase-XX-<slug>.md` using [references/phase-template.md](./references/phase-template.md).
3. Populate every phase file with:
   - **Metadata:** Phase number, status (`Pending`), prerequisites/dependencies.
   - **Overview & Goals:** Clear scope and non-goals.
   - **Reference Images:** Relative links to any relevant screenshots/mockups inside `winai/ref-image/` (e.g., `../ref-image/<filename>.png`) with notes on what to match, or `None` if no reference images apply.
   - **Technical Specification:** Concrete architecture, data models/interfaces, exact files to create or modify, alignment with applicable project rules from `winai/memory.md`, design system & theme alignment with `winai/design/DesignSystem.md`, applicable `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`, and any matching page design assets in `winai/design/pages/` (linking relevant `../design/pages/...` files when applicable), and edge cases to handle.
   - **Tasks:** Ordered, atomic `- [ ]` subtasks concrete enough to execute sequentially without guesswork. If the phase introduces or changes design system tokens, styling rules, or theme palettes, include an explicit `- [ ]` task to document those changes in `winai/design/DesignSystem.md` and/or `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`.
   - **Verification Criteria:** Exact build/typecheck/lint/test commands (drawn from `winai/context.md`) plus functional acceptance checks required before marking the phase `[x]`.
4. If this spec was created from one or more `backlog-XXX` items in `winai/backlog.md`, update each promoted entry in `winai/backlog.md`: change `## [ ] backlog-XXX:` to `## [x] backlog-XXX:` and update `- **Status:** Backlog` to `- **Status:** Promoted to Phase XX ([phase-XX-<slug>.md](./phases/phase-XX-<slug>.md))` (listing all created phases if split across multiple phases).
5. Verify all links in `winai/roadmap.md` (and any promoted links in `winai/backlog.md`) match the generated `winai/phases/phase-XX-<slug>.md` filenames.
6. Summarize the created/updated files with clickable links and provide the exact next execution command in its own fenced code block so the user can copy it with one click (e.g., `/winai-execute phase 1`):
   ```text
   /winai-execute phase <next>
   ```
7. **Daily Log (`hold-log` — Write-Only):** If `winai/` is initialized and `- [x] **hold-log**` is checked in `winai/settings.md` (default `[x]`), append this turn's entry directly without reading existing log entries (`YYYY-MM-DD HH:MM`, full verbatim request, any attached images saved to `winai/logs/YYYY-MM-DD/images/{HH.MM.SS}.jpg`, key commands, and 1–3 sentence response summary) to `winai/logs/YYYY-MM-DD/YYYY-MM-DD.md` per `rules/AGENTS.md`.
