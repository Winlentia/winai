#!/usr/bin/env bash
set -euo pipefail

COMMIT_DATE="${1:-}"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"

COMMIT_MSG=$(cat <<'EOF'
feat: initial release (winai)

- chore: add open-source repo files and clarify model fallback behavior
- feat(archive): support archiving completed review suggestions
- feat(archive): use versioned archives with roadmap reset and update execute prompts
- feat(winai-execute): add commit reminder and copyable next step
- refactor: move design system and theme guides into winai/design/
- feat: add /winai-task workflow and theme style guides
- feat: add winai-archive skill for archiving completed phases and bugs
- token optimization
- status update
- feat: update winai-status to perform additive winai template sync
- feat: add output summarization setting and agent support
- feat: add test generation skill and predefined reviewer agents
- .
- feat: add winai-reviewer skill and update workflow documentation for swarm execution and suggestions
- feat: introduce winai-architect skill for read-only codebase research and architecture advice
- feat: add DESIGN.md support for design system tracking across winai skills
- refactor: rename winai-plan skill to winai-spec
- feat: add winai-status skill for project progress reporting
- ref-image added
- winai created
EOF
)

git checkout --orphan temp_clean
git add -A

if [ -n "$COMMIT_DATE" ]; then
  GIT_AUTHOR_DATE="$COMMIT_DATE" \
  GIT_COMMITTER_DATE="$COMMIT_DATE" \
  git commit -m "$COMMIT_MSG"
else
  git commit -m "$COMMIT_MSG"
fi

git branch -D "$BRANCH"
git branch -m "$BRANCH"

git reflog expire --expire=now --all
git gc --prune=now --aggressive

