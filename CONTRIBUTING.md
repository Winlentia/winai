# Contributing to WinAI

Thank you for your interest in contributing to **WinAI**!

## How to Contribute

1. **Fork & Branch:** Fork the repository and create a descriptive feature or fix branch from `main`.
2. **Keep Skills & Docs in Sync:**
   - Skill definitions live under `skills/<skill-name>/SKILL.md` with optional templates in `skills/<skill-name>/references/`.
   - Global rules live in `rules/AGENTS.md`.
   - Read-only reviewer agents live in `agents/`.
   - If you add or rename a skill, setting, or state file, update `rules/AGENTS.md`, `README.md`, `skills/winai-status/SKILL.md` (additive template sync), and `plugin.json` so everything stays consistent.
3. **Validate Before Opening a PR:**
   - Ensure `plugin.json` is valid JSON (`python3 -m json.tool plugin.json`).
   - Verify no personal paths, secrets, or scratch files are included.
   - Test the updated skill(s) locally by symlinking the repo to `~/.gemini/config/plugins/winai`.
4. **Open a Pull Request:** Provide a clear summary of what changed and why.

## Licensing

By contributing to WinAI, you agree that your contributions will be licensed under the [MIT License](./LICENSE).
