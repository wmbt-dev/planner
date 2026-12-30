#!/bin/zsh
# Builds the Mac app that updates itself (for download outside the App Store), its disk image and its update feed.
#   scripts/package.sh <version>        for example: scripts/package.sh 1.1
# PLANNER_TAG names the tag when it says more than the version: v1.1-alpha.2, or a nightly-… tag, which makes a
# build of the nightly channel: the same app with its own feed and its own cask.
# Publishes nothing by itself: it ends by printing the gh commands that do. The release workflow runs it with
# PLANNER_PUBLISH=1 (no other value publishes), PLANNER_TAG, PLANNER_SPARKLE_KEY_FILE and PLANNER_SPARKLE_PUBLIC_KEY.
# See docs/updates.md.
set -euo pipefail
cd "${0:A:h:h}"

version="${1:?usage: scripts/package.sh <version>}"
if [[ ! "$version" =~ '^[0-9]+(\.[0-9]+){0,2}$' ]]; then
  print -u2 "The version must look like 1.2 or 1.2.3."
  exit 1
fi
bundle=me.wmbt.Planner
profile="Planner Developer ID"
# The tag whose release gets the image: v1.1-alpha.2 builds version 1.1.
tag="${PLANNER_TAG:-v$version}"
if [[ ! "$tag" =~ '^[A-Za-z0-9._-]+$' ]]; then
  print -u2 "The tag '$tag' has characters a tag of ours never has."
  exit 1
fi
# A nightly keeps the version of the project, so its image and its cask are named by the tag. Each channel has its
# own feed, built into the app: a nightly install updates to nightlies, the other to v tags.
if [[ "$tag" == nightly-* ]]; then
  channel=nightly; feed=appcast-nightly.xml; image="Planner-$tag"
  cask="wombat-planner@nightly"; cask_version="${tag#nightly-}"
else
  channel=prod; feed=appcast.xml; image="Planner-$version"
  cask=wombat-planner; cask_version="${tag#v}"
fi

# Releases and the feed live in this repository. Sparkle fetches them with no login, so the app
# cannot reach them, and nothing updates, until the repository is public.
releases=wmbt-dev/planner
feed_url="https://github.com/$releases/releases/download/feed/$feed"
# Sparkle compares build numbers, not versions, so each build of a feed needs a higher one: the number of commits
# gives that, also to nightlies of one version, since a nightly is tagged only when main has moved.
build_number=$(git rev-list --count HEAD)
derived="$PWD/build/package"
tools="$derived/SourcePackages/artifacts/sparkle/Sparkle/bin"
out="$PWD/dist/$channel"
project=(-project Planner/Planner.xcodeproj -scheme Planner -derivedDataPath "$derived"
  # Without this, SwiftPM asks the login Keychain for a GitHub password before it downloads Sparkle.
  -packageAuthorizationProvider netrc)

# PlannerKit/Package.swift links Sparkle only when this is set.
export PLANNER_SELF_UPDATING=1
xcodebuild -resolvePackageDependencies $project

# Stop before the slow part, naming in one line everything the owner has not set up yet (docs/updates.md, Once).
method="${PLANNER_EXPORT_METHOD:-developer-id}"
publish="${PLANNER_PUBLISH:-}"
published=
# Set PLANNER_NOTARY_PROFILE to nothing to skip notarization, for your own Macs only.
notary="${PLANNER_NOTARY_PROFILE-planner-notary}"
missing=()
identities=$(security find-identity -v -p codesigning)
if [[ "$method" == developer-id ]]; then
  if [[ "$identities" != *'"Developer ID Application:'* ]]; then
    missing+=('a "Developer ID Application" certificate in the Keychain')
  fi
  installed=
  for file in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.provisionprofile(N); do
    if [[ "$(security cms -D -i "$file" 2>/dev/null)" == *"<string>$profile</string>"* ]]; then
      installed=1
    fi
  done
  if [[ -z "$installed" ]]; then
    missing+=("the Developer ID provisioning profile named \"$profile\"")
  fi
fi
if [[ -n "$notary" ]] && ! xcrun notarytool history --keychain-profile "$notary" &>/dev/null; then
  missing+=("the notarization profile \"$notary\", or Apple's answer to it")
fi
# The public half of the update key. The private half never leaves the login Keychain; the release workflow,
# which has no login Keychain, gives it as a file and the public half beside it.
sparkle_key=()
if [[ -n "${PLANNER_SPARKLE_KEY_FILE:-}" ]]; then
  sparkle_key=(--ed-key-file "$PLANNER_SPARKLE_KEY_FILE")
  public_key="${${PLANNER_SPARKLE_PUBLIC_KEY:-}//[[:space:]]/}"
  if [[ ! -s "$PLANNER_SPARKLE_KEY_FILE" || -z "$public_key" ]]; then
    missing+=("the Sparkle key file of PLANNER_SPARKLE_KEY_FILE or its public half, PLANNER_SPARKLE_PUBLIC_KEY")
  fi
elif ! public_key=$("$tools/generate_keys" -p 2>/dev/null); then
  missing+=("the Sparkle signing key in the login Keychain (create it: $tools/generate_keys)")
fi
if [[ "$publish" == 1 ]] && ! gh release view feed --repo "$releases" &>/dev/null; then
  missing+=("the release \"feed\" of $releases, or the right to see it")
fi
if (( ${#missing} )); then
  print -u2 "Cannot package, missing: ${(j:; :)missing}. See docs/updates.md, Once."
  exit 1
fi

# Archives, exports, packs and notarizes $dmg.
build_image() {
  # Sparkle's installer needs these two sandbox exceptions; only this build gets them.
  entitlements="$derived/SelfUpdating.entitlements"
  exception=com.apple.security.temporary-exception.mach-lookup.global-name
  cp Planner/Planner/Planner.entitlements "$entitlements"
  /usr/libexec/PlistBuddy -c "Add :$exception array" \
    -c "Add :$exception:0 string \$(PRODUCT_BUNDLE_IDENTIFIER)-spks" \
    -c "Add :$exception:1 string \$(PRODUCT_BUNDLE_IDENTIFIER)-spki" "$entitlements"

  # Developer ID signing is by hand, with the installed profile: a CI runner has no Xcode account to sign automatically.
  # The style is set on the targets, so it cannot go through the xcconfig files as the other three do. The Mac app
  # has no widgets in it, yet the archive would ask for their profile too.
  signing=()
  export_signing=
  if [[ "$method" == developer-id ]]; then
    signing=(CODE_SIGN_STYLE=Manual PLANNER_SIGN_IDENTITY="Developer ID Application" PLANNER_PROFILE="$profile"
      PLANNER_WIDGETS_SIGNING=NO)
    export_signing="<key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Developer ID Application</string>
  <key>provisioningProfiles</key><dict><key>$bundle</key><string>$profile</string></dict>"
  fi

  rm -rf "$derived/Planner.xcarchive" "$derived/export"
  xcodebuild archive $project -configuration Release -destination generic/platform=macOS \
    -archivePath "$derived/Planner.xcarchive" \
    MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build_number" \
    PLANNER_ENTITLEMENTS="$entitlements" PLANNER_UPDATE_FEED="$feed_url" PLANNER_UPDATE_KEY="$public_key" $signing

  # Xcode's export signs Sparkle's helpers too; signing them by hand, or with --deep, breaks the sandbox.
  cat > "$derived/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>method</key><string>$method</string>
$export_signing</dict></plist>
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
  hdiutil create -volname Planner -fs APFS -format ULFO -srcfolder "$stage" "$dmg"
  hdiutil verify "$dmg"

  if [[ -n "$notary" ]]; then
    xcrun notarytool submit "$dmg" --keychain-profile "$notary" --wait
    xcrun stapler staple "$dmg"
  else
    print -u2 "Not notarized: PLANNER_NOTARY_PROFILE is empty. Fine for your own Macs, not for other people."
  fi
}

# Only the image of this run is in $out, so the feed gives its address to no other. An image that is published is
# never replaced, since the feed and the cask name its bytes: a run for the same tag, publishing or not, continues
# from it.
dmg="$out/$image.dmg"
rm -rf "$out"
mkdir -p "$out"
if gh release download "$tag" --repo "$releases" --pattern "$image.dmg" --dir "$out" &>/dev/null; then
  print "$image.dmg is already on the release $tag: kept as it is."
  published=1
else
  build_image
fi

# The notes of this build from CHANGELOG.md (a nightly gets Unreleased), beside the image, go into the feed; the
# feed continues from the published one.
notes="$out/$image.md"
sh Planner/ci_scripts/release_notes.sh CHANGELOG.md "$tag" > "$notes"
if [[ -s "$notes" ]]; then
  release_notes=(--notes-file "$notes")
else
  rm -f "$notes"
  release_notes=(--generate-notes)
fi
# Only a plain 404 means there is no feed yet: any other failure would publish a feed without its earlier entries.
feed_status=$(curl -sSL -o "$out/$feed" -w '%{http_code}' "$feed_url") || feed_status=none
if [[ "$feed_status" == 404 ]]; then
  rm -f "$out/$feed"
  print -u2 "No published feed yet at $feed_url: starting a new one."
elif [[ "$feed_status" != 200 ]]; then
  print -u2 "Could not read the published feed at $feed_url (answer: $feed_status). Try again."
  exit 1
fi
"$tools/generate_appcast" --download-url-prefix "https://github.com/$releases/releases/download/$tag/" \
  --embed-release-notes --maximum-deltas 0 $sparkle_key -o "$out/$feed" "$out"
# A private key that is not the pair of the app's public key leaves the entry unsigned, without an error.
if (( $(grep -c '<enclosure ' "$out/$feed") != $(grep -c 'sparkle:edSignature=' "$out/$feed") )); then
  print -u2 "$out/$feed has an update without a signature: the Sparkle key is not the pair of the app's public key."
  exit 1
fi

# Xcode Cloud makes the release of the same tag too, before or after: the image joins it, or makes it, or joins
# the one made in between.
upload=(gh release upload "$tag" "$dmg" --repo "$releases")
create=(gh release create "$tag" "$dmg" --repo "$releases" --title "$tag" --verify-tag $release_notes)
if [[ "$tag" == *-* ]]; then
  create+=(--prerelease)
fi
upload_feed=(gh release upload feed "$out/$feed" --repo "$releases" --clobber)
print "Built $dmg (version $version, build $build_number) and $out/$feed."
if [[ "$publish" == 1 ]]; then
  [[ -n "$published" ]] || $upload || $create || $upload
  $upload_feed
  print "Published on the release $tag and in the feed."
else
  print "To publish:"
  if [[ -z "$published" ]]; then
    print "  ${(@q-)upload} ||"
    print "    ${(@q-)create}"
  fi
  print "  ${(@q-)upload_feed}"
fi
print "The lines of this release for Casks/$cask.rb in wmbt-dev/homebrew-tap:"
print "  version \"$cask_version\""
print "  sha256 \"$(shasum -a 256 "$dmg" | cut -d' ' -f1)\""
