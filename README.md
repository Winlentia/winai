# WinAI — State-Driven Workflow Plugin for Antigravity

**WinAI** is an Antigravity plugin that provides a structured, low-overhead workflow for codebase analysis, phased planning, bug tracking, and verified autonomous execution—all backed by clean Markdown state files inside each project's `winai/` directory.

## Plugin Structure

```text
winai/
├── plugin.json                              # Antigravity plugin manifest
├── README.md                                # Documentation
├── agents/                                  # Predefined read-only reviewer agents
│   ├── edgecasefinder.md
│   ├── bughunter.md
│   └── security-checker.md
├── rules/
│   └── AGENTS.md                            # Always-on WinAI core constraints
└── skills/
    ├── winai-init/
    │   ├── SKILL.md                         # /winai-init
    │   └── references/
    │       ├── context-template.md
    │       ├── memory-template.md
    │       └── settings-template.md
    ├── winai-spec/
    │   ├── SKILL.md                         # /winai-spec [backlog-<id>]
    │   └── references/
    │       ├── roadmap-template.md
    │       └── phase-template.md
    ├── winai-backlog/
    │   ├── SKILL.md                         # /winai-backlog
    │   └── references/backlog-template.md
    ├── winai-task/
    │   ├── SKILL.md                         # /winai-task
    │   └── references/tasks-template.md
    ├── winai-bug/
    │   ├── SKILL.md                         # /winai-bug
    │   └── references/bugs-template.md
    ├── winai-status/
    │   └── SKILL.md                         # /winai-status
    ├── winai-architect/
    │   └── SKILL.md                         # /winai-architect
    ├── winai-archive/
    │   ├── SKILL.md                         # /winai-archive
    │   └── references/archive-index-template.md
    ├── winai-reviewer/
    │   ├── SKILL.md                         # /winai-reviewer
    │   └── references/suggestions-template.md
    ├── winai-tests/
    │   └── SKILL.md                         # /winai-tests [phase <X> | <specified>]
    └── winai-execute/
        └── SKILL.md                         # /winai-execute <phase N | bug ID | task ID>
```

## Project State Layout (`<workspace>/winai/`)

When used inside any project, WinAI keeps all tracking files isolated under `winai/`:

```text
winai/
├── context.md                # Codebase summary, stack, conventions, verification commands, findings
├── memory.md                 # Persistent project-specific rules & invariants always read by every WinAI command
├── design/
│   ├── DesignSystem.md       # Project design system rules, tokens, and shared UI guidelines
│   ├── StyleGuideWhiteTheme.md # White/light theme style guide (optional; read when white/both themes supported)
│   ├── StyleGuideDarkTheme.md  # Dark theme style guide (optional; read when dark/both themes supported)
│   └── pages/                # Page-specific design assets (HTML/code mockups, images, notes; supports nested subfolders)
├── roadmap.md                # Concise phase list with [ ] / [x] status
├── backlog.md                # Non-operational future app ideas (backlog-001, backlog-002...) for later /winai-spec
├── tasks.md                  # Lightweight features & UI edits tracker (TASK-001, TASK-002...)
├── bugs.md                   # Bug tracker with monotonic IDs (BUG-001, BUG-002...)
├── settings.md               # Toggles (summarize_output, hold-log, post-execute & task-only), execution/timeout controls (max_task_timeout) & models
├── suggestions.md            # Read-only security, bug hunter & edge case findings from /winai-reviewer
├── logs/
│   └── YYYY-MM-DD/
│       ├── YYYY-MM-DD.md     # Write-only daily append-only request, commands & response summary log (when hold-log is [x]; never read into context)
│       └── images/           # Attached turn images saved as {HH.MM.SS}.jpg and embedded in the daily log
├── ref-image/                # Screenshots, UI mockups, and visual bug evidence
├── phases/
│   └── phase-XX-<slug>.md    # Detailed technical specs, reference images, [ ] subtasks, verification criteria
└── archives/
    ├── INDEX.md              # Compact institutional memory across versions (1-line phase summaries, bug lessons, ID watermarks)
    └── version1/             # Self-contained versioned archive snapshot (version1, version2, ...)
        ├── roadmap.md        # Archived phase entries from that version
        ├── phases/           # Verbatim archived [x] phase specs
        ├── tasks.md          # Verbatim archived [x] task entries
        ├── bugs.md           # Verbatim archived [x] bug entries
        └── suggestions.md    # Verbatim archived [x] review suggestions
```

## Slash Commands (Skills)

| Command | Mode | Description |
| :--- | :--- | :--- |
| `/winai-init` | Read-only outside `winai/` | Scans the codebase and creates or incrementally refreshes `winai/context.md` (preserving `Notes & Decisions`), plus initializes `winai/memory.md` (persistent project rules), `winai/design/` (`DesignSystem.md`, `StyleGuideWhiteTheme.md`, `StyleGuideDarkTheme.md`, `pages/`), and `winai/ref-image/`. |
| `/winai-spec [backlog-<id>]` | Read-only outside `winai/` | Reads requirements (or a `backlog-<id>` entry from `winai/backlog.md`) + `winai/context.md` + `winai/design/DesignSystem.md` (and applicable theme style guides `winai/design/StyleGuideWhiteTheme.md` / `winai/design/StyleGuideDarkTheme.md`), proactively asks clarifying questions on undetailed areas, presents a short summary of planned `winai/` changes and asks permission to proceed, then writes `winai/roadmap.md`, `winai/phases/phase-XX-<slug>.md`, and marks promoted backlog items `[x]` in `winai/backlog.md`. |
| `/winai-backlog` | Read-only outside `winai/` | Captures non-operational future app ideas and needs in `winai/backlog.md` (`backlog-XXX`) with a concise short-to-medium description—asking brief clarifying questions when helpful without doing heavy codebase analysis or phase planning—ready to promote later via `/winai-spec backlog-XXX`. |
| `/winai-task` | Read-only outside `winai/` | Plans lightweight features, small UI edits, and quick enhancements into a single flat `winai/tasks.md` (`TASK-XXX`, with optional `winai/ref-image/` screenshots) without creating a full `/winai-spec` phase. |
| `/winai-bug` | Read-only outside `winai/` | Investigates a bug in the codebase and logs a structured `BUG-XXX` entry in `winai/bugs.md` with fix tasks and `Resolution: Pending`. |
| `/winai-status` | Read-only outside `winai/` (+ additive `winai/` template sync) | Looks for and adds any missing WinAI template updates/settings inside `winai/` (`WinAI updates implemented`), then delivers a whole-project summary from `winai/` files: general project structure, where we are right now, phase/task/bug/suggestion status, project gaps, and what to do next. |
| `/winai-architect` | Strictly read-only | Project researcher & architecture advisor: answers coding and architecture questions grounded in the codebase and proactively asks clarifying questions on underspecified details without writing any files or folders. |
| `/winai-archive` | Read-only outside `winai/` | Creates a new versioned archive folder (`winai/archives/version1/`, `version2/`, ...), automatically moves closed `[x]` bugs, completed `[x]` tasks, and completed `[x]` review suggestions into it, asks confirmation before moving completed `[x]` phases into `version<N>/phases/` + `version<N>/roadmap.md`, resets the active `winai/roadmap.md` to start from **Phase `01`**, and maintains a compact `winai/archives/INDEX.md` while leaving `winai/ref-image/` untouched. |
| `/winai-tests [phase <X> \| bug <ID> \| task <ID> \| <specified>]` | Test generation + verification | Scans the whole project for missing tests and proposes a detailed test phase (no args), writes/runs manifest-scoped tests for a specific phase/bug/task (either directly or behind the current chat from `/winai-execute`), or implements custom test scenarios (`<specified>`). Uses parallel `swarm` workers (`tester_model`) in a token-efficient write-first then run-and-fix loop, updating `Modified Files` and `Tests [x]` while ensuring the project stays runnable. |
| `/winai-reviewer [phase <N> \| bug <ID> \| task <ID> \| paths]` | Read-only outside `winai/` | Can be run directly (defaults to inspecting `git status` changed files when called with no arguments, or scopes to a specific phase/bug/task via its Execution Manifest) or automatically behind the current chat right after Stage 1 Tests from `/winai-execute`. Launches three parallel read-only subagents (`edgecasefinder`, `bughunter`, and `security-checker`), writes monotonic `SUG-NNN` findings + a compact `## Index` to `winai/suggestions.md`, and marks `Review [x]`. |
| `/winai-execute <target>` | Implementation + Verification | Routes `phase <N>`, `bug <ID>`, or `task <ID>`, proactively launches Antigravity `swarm` for 2+ disjoint workstreams, passes build/lint/test checks, writes an Execution Manifest (`Base Ref`, `Modified Files`, `Tests [ ] · Review [ ]`), and runs `/winai-tests` and `/winai-reviewer` **strictly sequentially (`Tests` first → `Review` second)** behind the current chat in fresh isolated `self` subagents per `winai/settings.md` (with 1 combined recommendation prompt when toggles are `[ ]`, using the 4 task-only toggles for `task <ID>`). |

## Core Rules (`rules/AGENTS.md`)

1. **State Isolation** — All WinAI files live strictly under `<workspace>/winai/`.
2. **Master-Detail Split** — `roadmap.md` stays concise; detailed specs and subtasks live in `winai/phases/`.
3. **Strict Read-Only Planning** — `/winai-init`, `/winai-spec`, `/winai-backlog`, `/winai-task`, `/winai-bug`, `/winai-status`, `/winai-architect`, `/winai-archive`, and `/winai-reviewer` never modify application code (`/winai-architect` never writes anywhere; `/winai-status` may only apply additive template updates inside `winai/`).
4. **Idempotent Execution** — Completed `[x]` items are always skipped; execution resumes at the first `[ ]` task.
5. **Verification Gate** — Relevant build, typecheck, lint, and test checks must pass before marking a phase, task, or bug `[x]`.
6. **Lean Bug/Task/Backlog Reading & Versioned Archive Discipline** — Closed/completed/promoted `[x]` entries in `bugs.md`, `tasks.md`, and `backlog.md` are skipped unless explicitly requested; cold archive folders (`winai/archives/version*/`) are never bulk-read during routine workflows—only the compact `winai/archives/INDEX.md` is consulted when needed, and archiving resets the active `winai/roadmap.md` to start from Phase `01`.
7. **Objective Technical Peer (No Sycophancy)** — All WinAI skills avoid filler validation phrases (`"you're completely right"`, `"great idea"`) and critique flaws, gaps, or weaker design choices directly like an objective technical peer.

## Installation

To install globally for all Antigravity workspaces, symlink or copy this directory to `~/.gemini/config/plugins/winai`:

```bash
ln -s /path/to/winai ~/.gemini/config/plugins/winai
```

Antigravity discovers it automatically without requiring a restart.

## Model Configuration & Fallback

Model defaults and copy-paste model IDs are configured in each project's `winai/settings.md`. Because Antigravity model catalogs evolve over time, some listed model IDs may be deprecated, renamed, or unavailable in your Antigravity version or plan—whenever a configured model is not found, unavailable, or out of quota, WinAI automatically falls back to `inherit` (your active conversation model) and notifies you in one line.

## Contributing & Security

- See [CONTRIBUTING.md](./CONTRIBUTING.md) for contribution guidelines.
- See [SECURITY.md](./SECURITY.md) to report security issues responsibly.

## License

This project is licensed under the [MIT License](./LICENSE) — Copyright (c) 2026 Winlentia.

## Disclaimer & Trademarks

WinAI is an independent open-source plugin and is not affiliated with, sponsored by, or endorsed by Google, Anthropic, or OpenAI. Product and model names (including Antigravity, Gemini, Claude, and GPT) are trademarks of their respective owners and are referenced solely for compatibility and configuration documentation. This software is provided "as is", without warranty of any kind; always review generated changes before committing.
