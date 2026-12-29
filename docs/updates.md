# Updates for the Mac app

The Mac app that is downloaded outside the App Store updates itself with [Sparkle 2](https://sparkle-project.org) (issue #5), and can be installed with Homebrew or mise (issue #22). iPhone, iPad and any Mac build from TestFlight update through TestFlight ([testflight.md](testflight.md)) and contain no updater.

## How it works

- **Check**: Sparkle reads the feed at launch and every six hours while the app runs. The switch is in Settings, Updates; Check for Updates… in the app menu checks at once.
- **Install**: Sparkle downloads the disk image, shows the notes of that version from `CHANGELOG.md` and replaces the app in place when you agree.
- **Trust**: each download carries an EdDSA signature in the feed, checked against the public key built into the app, on top of the code signature.
- **Build and release**: `scripts/package.sh`, run by the workflow `.github/workflows/release.yml` for each tag that begins with `v`, or by you on your Mac as the fallback. It is one script in both places.

The releases and the feed live in this repository, `wmbt-dev/planner`, which is public: each tag's GitHub release carries its DMG, and one release tagged `feed` holds the feeds.

## Which builds update this way

Only a build made by `scripts/package.sh`. The script sets `PLANNER_SELF_UPDATING=1`, and `PlannerKit/Package.swift` adds Sparkle to the package only then. It also passes the feed address and the public key as build settings, which `Info.plist` reads.

- **Xcode, Xcode Cloud, TestFlight, iOS**: Sparkle is not downloaded, linked or embedded. `SUFeedURL` is empty, the menu item and the Updates tab are not there. Nothing to remove before an upload.
- **Prod first.** Distribution outside the App Store is for Planner. Planner Dev keeps coming from TestFlight and has no cask and no workflow; `scripts/package.sh 1.1 dev` exists (its own feed `appcast-dev.xml`, tags `dev-v1.1`, a profile named "Planner Dev Developer ID") but nothing asks for it yet.
- **A TestFlight Mac build and a downloaded build** have the same bundle identifier, so keep one of them per Mac. If TestFlight installs over the downloaded one, the updater is gone with it, which is the intent.

## Beside the releases Xcode Cloud publishes

A tag that begins with `v` now starts two things: Xcode Cloud, which builds TestFlight and publishes a GitHub release without files ([testflight.md](testflight.md), step 7), and the release workflow here, which puts the DMG on that same release.

- Either may come first. The script puts the DMG on the release when it exists, makes the release when it does not, and Xcode Cloud's script finds a release that is already there and leaves it.
- **Every `v` tag is offered as an update**, pre-releases too: `v1.1-alpha.2` builds version 1.1 by the rule of `ci_post_clone.sh`, and its DMG goes on the pre-release and into the feed. Sparkle compares build numbers, the number of commits, so a later tag is newer than an earlier one. Nightly tags do not begin with `v` and get no DMG.
- **The cask follows only versions without a suffix**, `v1.1`.
- The tags `feed` and `dev-v…` begin with neither `v` nor `nightly-`, so they start nothing.
- The build numbers differ: the DMG has the number of commits, the TestFlight build of the same tag has Xcode Cloud's number, which is the one in the release's title.

## Once

Nothing needs changing in Xcode. `scripts/package.sh` stops at its start with one line that names whichever of steps 1 to 4 is missing on the machine it runs on.

1. **Developer ID Application certificate.** Xcode > Settings > Accounts > your team > Manage Certificates… > **+** > Developer ID Application (only the Account Holder can). Check: `security find-identity -v -p codesigning` lists "Developer ID Application: …".
2. **Developer ID provisioning profile, named exactly `Planner Developer ID`.** The app's iCloud, push and WeatherKit entitlements need one, and the script signs by hand with it. On developer.apple.com > Account > Certificates, IDs & Profiles > Profiles > **+** > Distribution, Developer ID > App ID `me.wmbt.Planner` > the certificate of step 1 > name it `Planner Developer ID` > Download. Then install it:
   ```sh
   cp ~/Downloads/Planner_Developer_ID.provisionprofile ~/Library/Developer/Xcode/UserData/Provisioning\ Profiles/
   ```
   The menu names are as remembered; Apple's help page for this did not load when this was written.
3. **Notarization profile**, named `planner-notary`. Make an app-specific password at account.apple.com > Sign-In and Security > App-Specific Passwords, then:
   ```sh
   xcrun notarytool store-credentials planner-notary --apple-id <your Apple Account email> --team-id <team ID>
   ```
   It asks for the password and keeps it in the login Keychain. Check: `xcrun notarytool history --keychain-profile planner-notary` answers without an error.
4. **Sparkle EdDSA key pair.** Run `scripts/package.sh 1.0` once: it fetches Sparkle and stops. Then:
   ```sh
   build/package/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys
   ```
   The private key lives in your login Keychain, as the item "Private key for signing Sparkle updates"; the script reads only the public half (`generate_keys -p`) and builds it into the app. When the script signs the feed on your Mac, the Keychain asks whether `generate_appcast` may use the key: Always Allow. Back the private key up in your password manager (step 6 below exports it). Without the key, installed copies can never be updated again. Never put it in the repository.
5. **The `feed` release**, which holds the feeds:
   ```sh
   gh release create feed --repo wmbt-dev/planner --latest=false \
     --title "Update feeds" --notes "appcast.xml, read by the app."
   ```
6. **The environment `release` and its secrets**, for the workflow. GitHub > the repository > Settings > Environments > New environment, `release`; tick Required reviewers and add yourself, so each run waits for your approval; under Deployment branches and tags choose Selected, and add the tag rule `v*`. Then, in your own terminal, from the repository root (each `gh secret set` without a pipe asks for the value and shows nothing):
   ```sh
   # The certificate with its private key: Keychain Access > login > My Certificates > "Developer ID Application: …"
   # > File > Export Items… > DeveloperID.p12 in this folder, with a password made up for the file.
   base64 -i DeveloperID.p12 | gh secret set DEVELOPER_ID_P12_BASE64 --env release
   gh secret set DEVELOPER_ID_P12_PASSWORD --env release
   rm DeveloperID.p12

   # The profile of step 2.
   base64 -i ~/Downloads/Planner_Developer_ID.provisionprofile | gh secret set DEVELOPER_ID_PROFILE_BASE64 --env release

   # Notarization: your Apple Account email, the team ID, and an app-specific password made for CI (step 3).
   gh secret set NOTARY_APPLE_ID --env release
   gh secret set NOTARY_TEAM_ID --env release
   gh secret set NOTARY_PASSWORD --env release

   # The Sparkle key: the private half as a secret, the public half as a variable. Keep the text of
   # sparkle-key.txt in your password manager before the last command deletes the file.
   build/package/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys -x sparkle-key.txt
   gh secret set SPARKLE_PRIVATE_KEY --env release < sparkle-key.txt
   build/package/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys -p | gh variable set SPARKLE_PUBLIC_KEY --env release
   rm sparkle-key.txt

   # Optional, for the cask: a fine-grained token (GitHub > Settings > Developer settings > Fine-grained tokens),
   # only the repository wmbt-dev/homebrew-tap, Contents: Read and write. Without it the workflow prints the two
   # lines of the cask and passes.
   gh secret set HOMEBREW_TAP_TOKEN --env release
   ```
   Notarization uses the app-specific password because that is what Apple's "Customizing the notarization workflow" describes (read on 2026-12-29); it does not recommend an App Store Connect API key for automation there.

## Each release

1. In `CHANGELOG.md`, give the lines under `## Unreleased` the heading of the version, `## 1.1`, and commit to `main` ([testflight.md](testflight.md), "Releasing a version"). The update window shows that section.
2. `git tag v1.1 && git push origin v1.1`.
3. GitHub > Actions > Release > the run that waits > Review deployments > approve. The run signs with Developer ID, has Apple notarize the DMG, puts it on the release `v1.1`, replaces the feed, and writes `Casks/wombat-planner.rb` in `wmbt-dev/homebrew-tap` when it has the token. To release a tag again, or one pushed before the workflow existed: Actions > Release > Run workflow, with the tag.
4. Download the DMG from the release, open it and try the app. The update is live from the moment the feed is replaced.

### On your Mac instead

The fallback when the workflow cannot run, with steps 1 to 5 of "Once" done:

1. On the commit of the tag: `scripts/package.sh 1.1` (for a pre-release: `PLANNER_TAG=v1.1-alpha.2 scripts/package.sh 1.1`). The result is `dist/prod/Planner-1.1.dmg` and `dist/prod/appcast.xml`, the published feed with the new version added.
2. `xcrun stapler validate dist/prod/Planner-1.1.dmg`, then open it and try the app.
3. Run the `gh` commands the script printed, and put the `version` and `sha256` lines it printed into `Casks/wombat-planner.rb` of `wmbt-dev/homebrew-tap` (the file is `scripts/wombat-planner.rb` here).

For your own Macs only, without a Developer ID: `PLANNER_EXPORT_METHOD=debugging PLANNER_NOTARY_PROFILE= scripts/package.sh 1.1` signs with Apple Development and skips notarization.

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

Tried on 2026-12-29 on the owner's Mac:

- The build with `PLANNER_SELF_UPDATING=1` compiles, links and embeds Sparkle.
- `scripts/package.sh 1.0` with Apple Development signing and no notarization runs to its end: archive, export, DMG, feed. The exported app passes `codesign --verify --strict --deep` and carries Sparkle's two sandbox exceptions.
- The inputs the workflow gives the script, with a throwaway Sparkle key in a file: the tag `v1.0-alpha.9`, a signed feed entry with the notes from `CHANGELOG.md` as Markdown, and the commands for a pre-release.
- With the Developer ID certificate, the notarization profile and the Sparkle key in place, the script stops only for the provisioning profile of step 2.
- `brew style` accepts the cask; the workflow file parses as YAML.

Not tried:

- Signing by hand with Developer ID, in the archive and the export: it needs the profile of step 2. This is the part most likely to need a correction.
- Notarization and stapling; the feed signed with the real key from the Keychain (the Keychain's question went unanswered).
- The workflow itself: no run, no environment, no secrets. `actionlint` is not installed here.
- Publishing: no release, no feed upload, nothing pushed to the tap.
- An update installed by Sparkle under the real sandbox, and an install with Homebrew or mise. Before relying on it, publish one version, install it, publish the next and watch the first update.
