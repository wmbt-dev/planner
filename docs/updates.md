# Updates for the Mac app

The Mac app that is downloaded outside the App Store updates itself with [Sparkle 2](https://sparkle-project.org) (issue #5), and can be installed with Homebrew or mise (issue #22). iPhone, iPad and any Mac build from TestFlight update through TestFlight ([testflight.md](testflight.md)) and contain no updater.

## How it works

- **Check**: Sparkle reads the feed at launch and every six hours while the app runs. The switch is in Settings, Updates; Check for Updates… in the app menu checks at once.
- **Install**: Sparkle downloads the disk image, shows the notes of that version from `CHANGELOG.md` and replaces the app in place when you agree.
- **Trust**: each download carries an EdDSA signature in the feed, checked against the public key built into the app, on top of the code signature.
- **Build and release**: `scripts/package.sh` on your Mac; there is no CI for these releases. It publishes nothing: it ends by printing the commands that do.

The releases and the feed live in this repository, `wmbt-dev/planner`, which is public: each version is a GitHub release with its DMG, and one release tagged `feed` holds the feeds.

## Which builds update this way

Only a build made by `scripts/package.sh`. The script sets `PLANNER_SELF_UPDATING=1`, and `PlannerKit/Package.swift` adds Sparkle to the package only then. It also passes the feed address and the public key as build settings, which `Info.plist` reads.

- **Xcode, Xcode Cloud, TestFlight, iOS**: Sparkle is not downloaded, linked or embedded. `SUFeedURL` is empty, the menu item and the Updates tab are not there. Nothing to remove before an upload.
- **Prod first.** Distribution outside the App Store is for Planner. Planner Dev keeps coming from TestFlight and has no cask; `scripts/package.sh 1.1 dev` exists (its own feed `appcast-dev.xml`, tags `dev-v1.1`) but nothing asks for it yet.
- **A TestFlight Mac build and a downloaded build** have the same bundle identifier, so keep one of them per Mac. If TestFlight installs over the downloaded one, the updater is gone with it, which is the intent.

## Beside the releases Xcode Cloud publishes

Xcode Cloud publishes a GitHub release, without files, for every tag that starts a build ([testflight.md](testflight.md), step 7): a pre-release for `v1.1-alpha.2` and each `nightly-` tag, a full release for a bare `v1.1`.

- `scripts/package.sh` takes bare versions only, and its DMG goes on the release of the same tag, `v1.1`: it joins the release Xcode Cloud made when the tag was pushed first, and makes the release when there is none.
- The feed and the cask name only these DMGs, so Sparkle and Homebrew never offer a pre-release or a nightly.
- The tags `feed` and `dev-v…` begin with neither `v` nor `nightly-`, so they start no Xcode Cloud build.
- The build numbers differ: the DMG has the number of commits, the TestFlight build of the same tag has Xcode Cloud's number, which is the one in the release's title. Sparkle compares only the DMGs with each other.

## Once

Nothing needs changing in Xcode: no target, capability or `Info.plist` key. `scripts/package.sh` stops at its start with one line that names whichever of steps 1 to 3 is missing.

1. **Developer ID Application certificate.** Xcode > Settings > Accounts > your team > Manage Certificates… > **+** > Developer ID Application (only the Account Holder can). Check: `security find-identity -v -p codesigning` lists "Developer ID Application: …".
2. **Notarization profile**, named `planner-notary`. Make an app-specific password at account.apple.com > Sign-In and Security > App-Specific Passwords, then:
   ```sh
   xcrun notarytool store-credentials planner-notary --apple-id <your Apple Account email> --team-id <team ID>
   ```
   It asks for the password and keeps it in the login Keychain. Check: `xcrun notarytool history --keychain-profile planner-notary` answers without an error.
3. **Sparkle EdDSA key pair.** Run `scripts/package.sh 1.0` once: it fetches Sparkle and stops. Then:
   ```sh
   build/package/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys
   ```
   The private key lives in your login Keychain, as the item "Private key for signing Sparkle updates", and nowhere else; the script reads only the public half (`generate_keys -p`) and builds it into the app. If the Keychain already holds a Sparkle key of another app, the tool shows that one and Planner shares it. Back the private key up: `generate_keys -x sparkle-key.txt`, put the file's text in your password manager, delete the file. Without the key, installed copies can never be updated again. Never put it in the repository.
4. **Developer ID provisioning profile.** The app's iCloud, push and WeatherKit entitlements need one. If the export step of the script cannot get it, export once by hand: Xcode > Window > Organizer > the archive > Distribute App > Direct Distribution, which creates it.
5. **The `feed` release**, which holds the feeds:
   ```sh
   gh release create feed --repo wmbt-dev/planner --latest=false \
     --title "Update feeds" --notes "appcast.xml, read by the app."
   ```
6. **The tap**, `wmbt-dev/homebrew-tap` (it exists, empty). After the first release, copy `scripts/wombat-planner.rb` to `Casks/wombat-planner.rb` there, with the two lines of step 6 below, and push.

## Each release

1. In `CHANGELOG.md`, give the lines under `## Unreleased` the heading of the version, `## 1.1`, and commit to `main` ([testflight.md](testflight.md), "Releasing a version"). The update window shows that section.
2. `git tag v1.1 && git push origin v1.1`. Xcode Cloud builds TestFlight from it and publishes the release `v1.1`.
3. On that commit: `scripts/package.sh 1.1`. It archives, signs with Developer ID, makes `dist/prod/Planner-1.1.dmg`, has Apple notarize it, and writes `dist/prod/appcast.xml`: the published feed with the new version added.
4. Check the image: `xcrun stapler validate dist/prod/Planner-1.1.dmg`, then open it and try the app.
5. Run the `gh` commands the script printed: one puts the DMG on the release `v1.1`, the other replaces the feed. The update is live when the feed is uploaded.
6. In `Casks/wombat-planner.rb` of `wmbt-dev/homebrew-tap`, replace the `version` and `sha256` lines with the two the script printed; commit and push.

For your own Macs only, without steps 1 and 2 of "Once": `PLANNER_EXPORT_METHOD=debugging PLANNER_NOTARY_PROFILE= scripts/package.sh 1.1` signs with Apple Development and skips notarization.

## Installing

The first install is the DMG from the release page, or, once the tap has the cask:

```sh
brew install --cask wmbt-dev/tap/wombat-planner
```

or with mise, which needs no Homebrew:

```toml
[bootstrap.packages]
"brew-cask:wmbt-dev/tap/wombat-planner" = "latest"
```

From then on the app updates itself; the cask says `auto_updates true`, so neither tool competes with Sparkle.

## What has been tried, and what has not

Tried on 2026-12-29, without a Developer ID: the build with `PLANNER_SELF_UPDATING=1` compiles, links and embeds Sparkle with signing off; the script stops at its start naming what is missing; `generate_appcast` with the script's options, on a scratch DMG and a throwaway key, writes a signed feed entry with the notes from `CHANGELOG.md` as Markdown; `brew style` accepts the cask.

Not tried: the archive, the Developer ID export, notarization, the feed signed with the real key, a published release, an update installed by Sparkle under the real sandbox, and an install with Homebrew or mise. Before relying on it, publish 1.0, install it, publish 1.1 and watch 1.0 update.
