#!/bin/sh
# Xcode Cloud runs this after each xcodebuild action (docs/testflight.md, step 7).
# After a successful archive it writes the build's notes from CHANGELOG.md (release_notes.sh picks the section)
# to TestFlight/WhatToTest.en-US.txt beside the project, where Xcode Cloud reads the "What to Test" text.
# For a build started by a tag it then publishes a GitHub release on that tag with the same notes, named with
# the build number Xcode Cloud gave it, so the Releases page says which build a tag became. A tag with a suffix
# (v1.0-alpha.2, nightly-...) is a pre-release. The two archives of one build (iOS, macOS) both come here: the
# second finds the release made. Nothing here fails the build: the archive is worth more than its note.
set -u

repository="wmbt-dev/planner"
tag="${CI_TAG:-}"

if [ "${CI_XCODEBUILD_ACTION:-}" != "archive" ] || [ "${CI_XCODEBUILD_EXIT_CODE:-1}" != "0" ]; then
    echo "Not a successful archive: no release."
    exit 0
fi

here=$(dirname "$0")
notes=$(sh "$here/release_notes.sh" "$here/../../CHANGELOG.md" "$tag") || notes=""
if [ -n "$notes" ]; then
    # Plain text for TestFlight: the group headings lose their Markdown marks.
    mkdir -p "$here/../TestFlight"
    printf '%s\n' "$notes" | sed 's/^### //' > "$here/../TestFlight/WhatToTest.en-US.txt"
    echo "TestFlight notes written from CHANGELOG.md."
else
    echo "No notes in CHANGELOG.md for this build: TestFlight gets none."
fi

# The tag goes into JSON as it is, so only plain names pass.
if ! printf '%s' "$tag" | grep -Eq '^[A-Za-z0-9._-]+$'; then
    echo "No tag started this build (CI_TAG='$tag'): no release."
    exit 0
fi
if [ -z "${GITHUB_RELEASE_TOKEN:-}" ]; then
    echo "GITHUB_RELEASE_TOKEN is not set on this workflow: no release for $tag."
    exit 0
fi

case "$tag" in
    *-*) prerelease=true ;;
    *) prerelease=false ;;
esac
# The notes as a JSON string; without notes GitHub writes its own from the merged pull requests.
if [ -n "$notes" ]; then
    text=$(printf '%s\n' "$notes" | awk '{
        gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, "\\t"); printf "%s%s", sep, $0; sep = "\\n"
    }')
    notes_field="\"body\":\"$text\""
else
    notes_field='"generate_release_notes":true'
fi
body=$(printf '{"tag_name":"%s","name":"%s (build %s)","prerelease":%s,%s}' \
    "$tag" "$tag" "${CI_BUILD_NUMBER:-?}" "$prerelease" "$notes_field")
status=$(curl -sS -o /dev/null -w '%{http_code}' -X POST \
    -H "Authorization: Bearer $GITHUB_RELEASE_TOKEN" \
    -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/$repository/releases" -d "$body") || status="none"

case "$status" in
    201) echo "Release $tag (build ${CI_BUILD_NUMBER:-?}) published." ;;
    422) echo "Release $tag is already there." ;;
    *) echo "GitHub answered $status: no release for $tag." >&2 ;;
esac
exit 0
