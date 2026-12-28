# Updates for the Mac app

The Mac app that is downloaded outside the App Store updates itself with [Sparkle 2](https://sparkle-project.org). iPhone, iPad and any Mac build from TestFlight update through TestFlight ([testflight.md](testflight.md), issue #78) and contain no updater.

## How it works

The issue (#82) asked for the same mechanism as another app of the owner; the owner confirmed that Sparkle is the framework meant.

- **Check**: Sparkle reads the feed at launch and every six hours while the app runs. The switch is in Settings, Updates; Check for Updates… in the app menu checks at once.
- **Install**: Sparkle downloads the disk image, shows the release notes and replaces the app in place when you agree.
- **Trust**: each download carries an EdDSA signature in the feed, checked against the public key built into the app, on top of the code signature.
- **Build and release**: `scripts/package.sh` on your Mac; there is no CI for releases. Release notes are `docs/releases/<version>.md`.

The releases and the feed live in this repository, `wmbt-dev/planner`: each version is a GitHub release with its DMG, and one release tagged `feed` holds the feeds.

**Until this repository is public, the app cannot reach the feed, so updates only start working then.** The app has no GitHub login, and GitHub answers a request without one for a private repository's release files with "not found". A self-updating build made before that still works as an app; its checks fail (Check for Updates… reports an error, the automatic check stays silent) and it starts updating by itself once the repository is public. The feed address is built into each app and does not change when the repository becomes public.

## Which builds update this way

Only a build made by `scripts/package.sh`. The script sets `PLANNER_SELF_UPDATING=1`, and `PlannerKit/Package.swift` adds Sparkle to the package only then. It also passes the feed address and the public key as build settings, which `Info.plist` reads.

- **Xcode, Xcode Cloud, TestFlight, iOS**: Sparkle is not downloaded, linked or embedded. `SUFeedURL` is empty, the menu item and the Updates tab are not there. Nothing to remove before an upload.
- **Prod and Dev flavours** (pull request #81): each has its own feed, `appcast.xml` and `appcast-dev.xml`, and its own release tags, `v1.1` and `dev-v1.1`. `scripts/package.sh 1.1 dev` needs the ReleaseDev configuration from [testflight.md](testflight.md).
- **A TestFlight Mac build and a downloaded build of the same flavour** have the same bundle identifier, so keep one of them per Mac. If TestFlight installs over the downloaded one, the updater is gone with it, which is the intent.

## Once

Nothing needs changing in Xcode: no target, capability or `Info.plist` key.

1. **The feed release.** Create the release that holds the feeds, in this repository. It adds a tag named `feed`:
   ```sh
   gh release create feed --repo wmbt-dev/planner --latest=false \
     --title "Update feeds" --notes "appcast.xml and appcast-dev.xml, read by the app."
   ```
   Then, whenever you are ready, make the repository public (Settings, General, Danger Zone, Change visibility). Updates work from that moment, not before.
2. **Update signing key.** Run `scripts/package.sh 1.0` once; it downloads Sparkle and stops, naming the `generate_keys` tool. Run that tool with no arguments. The private key goes into your login Keychain and stays there; the script reads only the public half, with `generate_keys -p`. Back the private key up with `generate_keys -x <file>` into your password manager and delete the file: without the key, installed copies can never be updated again. Never put it in the repository.
3. **Code signing.** A "Developer ID Application" certificate (Xcode, Settings, Accounts, Manage Certificates). The app's iCloud, push and WeatherKit entitlements need a Developer ID provisioning profile; if `xcodebuild -exportArchive` cannot get one, export once by hand from the Organizer (Distribute App, Direct Distribution), which creates it. For your own Macs only, `PLANNER_EXPORT_METHOD=debugging` signs with Apple Development instead.
4. **Notarization**, needed before anyone else can open the app: `xcrun notarytool store-credentials planner-notary`, then run the script with `PLANNER_NOTARY_PROFILE=planner-notary`.

## Each release

1. Write `docs/releases/<version>.md`.
2. On an up-to-date `main`: `scripts/package.sh <version>` (add `dev` for the Dev flavour). The build number is the number of commits, so it rises by itself. The result is `dist/prod/Planner-<version>.dmg` and `dist/prod/appcast.xml`, the published feed with the new version added.
3. Open the DMG and try the app.
4. Run the two `gh` commands the script printed: one creates the release with the DMG (and the tag `v<version>` on `main`), the other replaces the feed. The update is live when the feed is uploaded, provided the repository is public.

The first install is the DMG from the release page. From then on the app updates itself.

## What has not been tried

No release was published and no update was installed; that needs your certificate and your key, and the repository to be public. Before relying on it, publish 1.0, install it, publish 1.1 and watch 1.0 update. Also untested: the signed export and notarization steps of the script, and Sparkle's installer under the real sandbox.
