#!/bin/sh
# Checks that the first line of a commit message (a file, or standard input) follows Conventional Commits:
# type(scope)!: summary. The commit-msg hook (lefthook.yml) and the CI job "commits" both run this, so there
# is one rule. Merge and revert commits that git writes itself pass.
subject=$(head -n 1 "${1:-/dev/stdin}")
case "$subject" in
    "Merge "* | "Revert \""*) exit 0 ;;
esac
if printf '%s\n' "$subject" | grep -Eq '^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9._/-]+\))?!?: [^ ]'; then
    exit 0
fi
echo "Not a Conventional Commits subject: $subject" >&2
echo "Write it as type(scope): summary, for example: fix(reminders): keep the cursor in the field" >&2
echo "Types: feat fix docs style refactor perf test build ci chore revert. The scope is optional." >&2
exit 1
