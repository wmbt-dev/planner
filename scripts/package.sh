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
  prod) configuration=Release; feed=appcast.xml; name=Planner; tag="v$version"; plist=Planner ;;
  # The Dev flavour exists once the ReleaseDev configuration of docs/testflight.md is set up.
  dev) configuration=ReleaseDev; feed=appcast-dev.xml; name=Planner-Dev; tag="dev-v$version"; plist=PlannerDev ;;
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

# Stop before the slow part, naming in one line everything the owner has not set up yet (docs/updates.md, Once).
method="${PLANNER_EXPORT_METHOD:-developer-id}"
# Set PLANNER_NOTARY_PROFILE to nothing to skip notarization, for your own Macs only.
notary="${PLANNER_NOTARY_PROFILE-planner-notary}"
missing=()
identities=$(security find-identity -v -p codesigning)
if [[ "$method" == developer-id && "$identities" != *'"Developer ID Application:'* ]]; then
  missing+=('a "Developer ID Application" certificate in the Keychain')
fi
if [[ -n "$notary" ]] && ! xcrun notarytool history --keychain-profile "$notary" &>/dev/null; then
  missing+=("the notarization profile \"$notary\", or Apple's answer to it")
fi
# The public half of the update key. The private half never leaves the login Keychain.
if ! public_key=$("$tools/generate_keys" -p 2>/dev/null); then
  missing+=("the Sparkle signing key in the login Keychain (create it: $tools/generate_keys)")
fi
if (( ${#missing} )); then
  print -u2 "Cannot package, missing: ${(j:; :)missing}. See docs/updates.md, Once."
  exit 1
fi

# Sparkle's installer needs these two sandbox exceptions; only this build gets them.
entitlements="$derived/SelfUpdating.entitlements"
exception=com.apple.security.temporary-exception.mach-lookup.global-name
cp "Planner/Planner/$plist.entitlements" "$entitlements"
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
<plist version="1.0"><dict><key>method</key><string>$method</string></dict></plist>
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

if [[ -n "$notary" ]]; then
  xcrun notarytool submit "$dmg" --keychain-profile "$notary" --wait
  xcrun stapler staple "$dmg"
else
  print -u2 "Not notarized: PLANNER_NOTARY_PROFILE is empty. Fine for your own Macs, not for other people."
fi

# The notes of this version from CHANGELOG.md, beside the image, go into the feed; the feed continues from the
# published one.
notes="$out/$name-$version.md"
sh Planner/ci_scripts/release_notes.sh CHANGELOG.md "v$version" > "$notes"
if [[ -s "$notes" ]]; then
  notes_flag="--notes-file '$notes'"
else
  rm -f "$notes"
  notes_flag=--generate-notes
fi
curl -fsSL "$feed_url" -o "$out/$feed" || print -u2 "No published feed yet at $feed_url: starting a new one."
"$tools/generate_appcast" --download-url-prefix "https://github.com/$releases/releases/download/$tag/" \
  --embed-release-notes --maximum-deltas 0 -o "$out/$feed" "$out"

print "Built $dmg (version $version, build $build_number) and $out/$feed. To publish:"
# Xcode Cloud has made the release already when the tag was pushed first (docs/updates.md); then the image joins it.
print "  gh release upload $tag '$dmg' --repo $releases ||"
print "    gh release create $tag '$dmg' --repo $releases --title '$name $version' $notes_flag"
print "  gh release upload feed '$out/$feed' --repo $releases --clobber"
if [[ "$flavour" == prod ]]; then
  print "Then, in Casks/wombat-planner.rb of wmbt-dev/homebrew-tap (a copy of scripts/wombat-planner.rb):"
  print "  version \"$version\""
  print "  sha256 \"$(shasum -a 256 "$dmg" | cut -d' ' -f1)\""
fi
