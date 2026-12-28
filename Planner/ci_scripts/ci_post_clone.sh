#!/bin/sh
# Xcode Cloud runs this after it clones the repository, before it builds (docs/testflight.md, step 7).
# A build started by a tag takes its version from the tag: v1.2-alpha.3 builds version 1.2. Apple takes up to
# three numbers, so what follows them stays in the tag only. A build without such a tag (the nightly Dev one,
# a manual start) keeps the version of the project. The change is to the clone, and is never committed.
set -eu

version=$(printf '%s' "${CI_TAG:-}" | sed -nE 's/^v([0-9]+(\.[0-9]+){0,2}).*$/\1/p')
if [ -z "$version" ]; then
    echo "No version tag (CI_TAG='${CI_TAG:-}'): the project's version stays."
    exit 0
fi

project="$(dirname "$0")/../Planner.xcodeproj/project.xcproj"
sed -i '' -E "s/(\"MARKETING_VERSION\": )\"[^\"]*\"/\\1\"$version\"/" "$project"

# The app and its widgets must carry the same version: fail the build if a target was missed or none was found.
set_count=$(grep -c "\"MARKETING_VERSION\": \"$version\"" "$project" || true)
all_count=$(grep -c '"MARKETING_VERSION"' "$project" || true)
if [ "$set_count" -eq 0 ] || [ "$set_count" -ne "$all_count" ]; then
    echo "Version $version set on $set_count of $all_count targets in $project" >&2
    exit 1
fi
echo "Version $version from tag $CI_TAG, on $set_count targets."
