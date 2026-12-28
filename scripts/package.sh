#!/bin/zsh
# Builds the Mac app that updates itself (for download outside the App Store), its disk image and its update feed.
#   scripts/package.sh <version> [prod|dev]        for example: scripts/package.sh 1.1
# Publishes nothing: it ends by printing the two gh commands that do. The whole procedure is in docs/updates.md.
set -euo pipefail
cd "${0:A:h:h}"

usage="usage: scripts/package.sh <version> [prod|dev]"
version="${1:?$usage}"
flavour="${2:-prod}"
if [[ ! "$version" =~ '^[0-9]+(\.[0-9]+){0,2}$' ]]; then
  print -u2 "The version must look like 1.2 or 1.2.3."
  exit 1
fi
case "$flavour" in
  prod) configuration=Release; feed=appcast.xml; name=Planner; tag="v$version" ;;
  # The Dev flavour exists once the ReleaseDev configuration of docs/testflight.md is set up.
  dev) configuration=ReleaseDev; feed=appcast-dev.xml; name=Planner-Dev; tag="dev-v$version" ;;
  *) print -u2 "$usage"; exit 1 ;;
esac

# Releases and the feed live in this repository. Sparkle fetches them with no login, so the app
# cannot reach them, and nothing updates, until the repository is public.
releases=wmbt-dev/planner
feed_url="https://github.com/$releases/releases/download/feed/$feed"
# Sparkle compares build numbers, so each release needs a higher one: the number of commits gives that.
build_number=$(git rev-list --count HEAD)
derived="$PWD/build/package"
tools="$derived/SourcePackages/artifacts/sparkle/Sparkle/bin"
out="$PWD/dist/$flavour"
project=(-project Planner/Planner.xcodeproj -scheme Planner -derivedDataPath "$derived"
  # Without this, SwiftPM asks the login Keychain for a GitHub password before it downloads Sparkle.
  -packageAuthorizationProvider netrc)

# PlannerKit/Package.swift links Sparkle only when this is set.
export PLANNER_SELF_UPDATING=1
xcodebuild -resolvePackageDependencies $project

# The public half of the update key. The private half never leaves the login Keychain.
if ! public_key=$("$tools/generate_keys" -p); then
  print -u2 "No Sparkle signing key in the login Keychain. Create it once: $tools/generate_keys"
  exit 1
fi

# Sparkle's installer needs these two sandbox exceptions; only this build gets them.
entitlements="$derived/SelfUpdating.entitlements"
exception=com.apple.security.temporary-exception.mach-lookup.global-name
cp Planner/Planner/Planner.entitlements "$entitlements"
/usr/libexec/PlistBuddy -c "Add :$exception array" \
  -c "Add :$exception:0 string \$(PRODUCT_BUNDLE_IDENTIFIER)-spks" \
  -c "Add :$exception:1 string \$(PRODUCT_BUNDLE_IDENTIFIER)-spki" "$entitlements"

rm -rf "$derived/Planner.xcarchive" "$derived/export"
xcodebuild archive $project -configuration "$configuration" -destination generic/platform=macOS \
  -archivePath "$derived/Planner.xcarchive" \
  MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build_number" \
  CODE_SIGN_ENTITLEMENTS="$entitlements" PLANNER_UPDATE_FEED="$feed_url" PLANNER_UPDATE_KEY="$public_key"

# Xcode's export signs Sparkle's helpers too; signing them by hand, or with --deep, breaks the sandbox.
cat > "$derived/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>method</key><string>${PLANNER_EXPORT_METHOD:-developer-id}</string></dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$derived/Planner.xcarchive" -exportPath "$derived/export" \
  -exportOptionsPlist "$derived/export.plist"
apps=("$derived"/export/*.app(N))
if (( ${#apps} != 1 )); then
  print -u2 "Expected one exported app in $derived/export."
  exit 1
fi
codesign --verify --strict "$apps[1]"

# The disk image is both the first download and the update Sparkle installs.
stage=$(mktemp -d "$derived/dmg.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
ditto "$apps[1]" "$stage/${apps[1]:t}"
ln -s /Applications "$stage/Applications"
mkdir -p "$out"
dmg="$out/$name-$version.dmg"
rm -f "$dmg"
hdiutil create -volname "$name" -fs APFS -format ULFO -srcfolder "$stage" "$dmg"
hdiutil verify "$dmg"

if [[ -n "${PLANNER_NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$dmg" --keychain-profile "$PLANNER_NOTARY_PROFILE" --wait
  xcrun stapler staple "$dmg"
else
  print -u2 "Not notarized: PLANNER_NOTARY_PROFILE is not set. Fine for your own Macs, not for other people."
fi

# Release notes beside the image go into the feed; the feed continues from the published one.
notes="docs/releases/$version.md"
if [[ -f "$notes" ]]; then
  cp "$notes" "$out/$name-$version.md"
fi
curl -fsSL "$feed_url" -o "$out/$feed" || print -u2 "No published feed yet at $feed_url: starting a new one."
"$tools/generate_appcast" --download-url-prefix "https://github.com/$releases/releases/download/$tag/" \
  --embed-release-notes --maximum-deltas 0 -o "$out/$feed" "$out"

print "Built $dmg (version $version, build $build_number) and $out/$feed. To publish:"
print "  gh release create $tag '$dmg' --repo $releases --title '$name $version'${notes:+ --notes-file $notes}"
print "  gh release upload feed '$out/$feed' --repo $releases --clobber"
