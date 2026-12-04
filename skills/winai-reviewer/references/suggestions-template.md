# Review Suggestions

> Generated read-only by `/winai-reviewer` (`security-checker` + `bughunter` + `edgecasefinder`). No application code is modified during review.
> Use `/winai-bug` to promote confirmed defects to `winai/bugs.md`, or mark items `[x]` once addressed.

## Review: `<Scope — e.g., Phase 01 / BUG-001 / Workspace>` (YYYY-MM-DD)

- **Reviewed Files:** `path/to/file1`, `path/to/file2`

### Security Checker Findings (`security-checker`)

- [ ] **[Critical]** `<Concise Security Issue Title>` (`path/to/file:L20-L35`)
  - **Security Risk:** Concrete vulnerability or security exposure observed in code.
  - **Attack Vector / Scenario:** How an attacker or unauthorized actor could exploit or trigger it.
  - **Suggested Mitigation:** Actionable remediation (no code modified).

### Bug Hunter Findings (`bughunter`)

- [ ] **[High]** `<Concise Bug Title>` (`path/to/file:L42-L58`)
  - **Issue:** Concrete explanation of the defect observed in code.
  - **Trigger / Repro:** Specific input, request, or sequence that triggers the bug.
  - **Suggested Fix:** Actionable recommendation (no code modified).

### Edge Case Finder Findings (`edgecasefinder`)

- [ ] **[Medium]** `<Concise Edge Case Title>` (`path/to/file:L105`)
  - **Edge Case:** Unhandled boundary condition, state transition, or input scenario.
  - **Impact:** Current behavior or failure mode when triggered.
  - **Suggested Handling:** Actionable recommendation (no code modified).
