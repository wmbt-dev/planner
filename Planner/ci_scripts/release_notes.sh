#!/bin/sh
# Prints the release notes of a build, read from the changelog: release_notes.sh <CHANGELOG.md> [tag].
# A tag that names a version gets the section of that version, by the rule of ci_post_clone.sh: v1.2-alpha.3 is
# "## 1.2". Any other build (a nightly tag, a manual start), and a version without lines of its own, gets
# "## Unreleased". Prints nothing when that has no lines either.
set -eu

changelog="$1"
version=$(printf '%s' "${2:-}" | sed -nE 's/^v([0-9]+(\.[0-9]+){0,2}).*$/\1/p')

# The lines under the "## " heading whose first word is $1, without the blank lines before the first of them.
section() {
    awk -v title="$1" '/^## / { on = ($2 == title); next } on' "$changelog" | sed '/./,$!d'
}

notes=$(section "${version:-Unreleased}")
printf '%s\n' "$notes" | grep -q '^- ' || notes=$(section Unreleased)
if printf '%s\n' "$notes" | grep -q '^- '; then
    printf '%s\n' "$notes"
fi
