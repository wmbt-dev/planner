# Updates for the Mac app

The Mac app that is downloaded outside the App Store updates itself with [Sparkle 2](https://sparkle-project.org) (issue #5), and can be installed with Homebrew or mise (issue #22). iPhone, iPad and any Mac build from TestFlight update through TestFlight ([testflight.md](testflight.md)) and contain no updater.

## How it works

- **Check**: Sparkle reads the feed at launch and every six hours while the app runs. The switch is in Settings, Updates; Check for Updates… in the app menu checks at once.
- **Install**: Sparkle downloads the disk image, shows the notes of that version from `CHANGELOG.md` and replaces the app in place when you agree.
- **Trust**: each download carries an EdDSA signature in the feed, checked against the public key built into the app, on top of the code signature.
- **Build and release**: `scripts/package.sh`, run by the workflow `.github/workflows/release.yml` for each tag that begins with `v` or `nightly-`, or by you on your Mac as the fallback. It is one script in both places.
- **Two channels of one app.** A `v` tag and a `nightly-` tag build the same Planner (`me.wmbt.Planner`), each with its own feed built in: `appcast.xml` for `v` tags, `appcast-nightly.xml` for nightlies. A nightly install updates to nightlies, the other to `v` tags. They are one app, so only one can be installed on a Mac, and they share their data and settings; to change channel, install the other DMG or cask over it.

The releases and the feed live in this repository, `wmbt-dev/planner`, which is public: each tag's GitHub release carries its DMG, and one release tagged `feed` holds the feeds.

## Which builds update this way

Only a build made by `scripts/package.sh`. The script sets `PLANNER_SELF_UPDATING=1`, and `PlannerKit/Package.swift` adds Sparkle to the package only then. It also passes the feed address and the public key as build settings, which `Info.plist` reads.

- **Xcode, Xcode Cloud, TestFlight, iOS**: Sparkle is not downloaded, linked or embedded. `SUFeedURL` is empty, the menu item and the Updates tab are not there. Nothing to remove before an upload.
- **Planner only.** Planner Dev comes from TestFlight alone and has no download.
- **A TestFlight Mac build and a downloaded build** have the same bundle identifier, so keep one of them per Mac. If TestFlight installs over the downloaded one, the updater is gone with it, which is the intent.

## Beside the releases Xcode Cloud publishes

A tag that begins with `v` now starts two things: Xcode Cloud, which builds TestFlight and publishes a GitHub release without files ([testflight.md](testflight.md), step 7), and the release workflow here, which puts the DMG on that same release.

- Either may come first. The script puts the DMG on the release when it exists, makes the release when it does not, and Xcode Cloud's script finds a release that is already there and leaves it.
- **Every `v` tag is offered as an update**, pre-releases too: `v1.1-alpha.2` builds version 1.1 by the rule of `ci_post_clone.sh`, and its DMG, `Planner-1.1.dmg`, goes on the pre-release and into `appcast.xml`. The cask `wombat-planner` follows every `v` tag as well, alphas included while there is no stable release; its version is the tag without the `v`.
- **Every nightly tag** builds the version of the project, as Xcode Cloud does, into `Planner-nightly-<date>-<time>.dmg` on the nightly's pre-release, `appcast-nightly.xml` and the cask `wombat-planner@nightly`.
- **Newer means a higher build number.** Sparkle compares build numbers, not versions, and the script uses the number of commits. So within a feed each later tag is newer, also among nightlies of one version: a nightly is tagged only when `main` has moved.
- **How a nightly starts the workflow.** `nightly.yml` pushes its tag with `GITHUB_TOKEN`, and GitHub starts no workflow for such a push; only `workflow_dispatch` and `repository_dispatch` are excepted. So after pushing the tag `nightly.yml` runs `gh workflow run release.yml -f tag=<tag>`. A `v` or `nightly-` tag pushed by a person starts the workflow by itself.
- The tag `feed` begins with neither `v` nor `nightly-`, so it starts nothing.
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
     --title "Update feeds" --notes "appcast.xml and appcast-nightly.xml, read by the app."
   ```
6. **The environment `release` and its secrets**, for the workflow. GitHub > the repository > Settings > Environments > New environment, `release`; tick Required reviewers and add yourself, so each run waits for your approval; under Deployment branches and tags choose Selected, and add the tag rules `v*` and `nightly-*` and the branch `main` (a nightly, and a run started by hand, run from `main`). With a required reviewer every nightly waits for your approval too; leave the reviewer out if the nightlies should publish unattended. Then, in your own terminal, from the repository root (each `gh secret set` without a pipe asks for the value and shows nothing):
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
   # lines of the cask (wombat-planner or wombat-planner@nightly) and passes.
   gh secret set HOMEBREW_TAP_TOKEN --env release
   ```
   Notarization uses the app-specific password because that is what Apple's "Customizing the notarization workflow" describes (read on 2026-12-29); it does not recommend an App Store Connect API key for automation there.

## Each release

1. In `CHANGELOG.md`, give the lines under `## Unreleased` the heading of the version, `## 1.1`, and commit to `main` ([testflight.md](testflight.md), "Releasing a version"). The update window shows that section.
2. `git tag v1.1 && git push origin v1.1`.
3. GitHub > Actions > Release > the run that waits > Review deployments > approve. The run signs with Developer ID, has Apple notarize the DMG, puts it on the release `v1.1`, replaces the feed, and writes `Casks/wombat-planner.rb` in `wmbt-dev/homebrew-tap` when it has the token. A nightly needs nothing from you but that approval. To release a tag again, or one pushed before the workflow existed: Actions > Release > Run workflow, with the tag. A DMG that is already on the release is never replaced: the run takes it as it is and finishes the feed and the cask from it.
4. Download the DMG from the release, open it and try the app. The update is live from the moment the feed is replaced.

### On your Mac instead

The fallback when the workflow cannot run, with steps 1 to 5 of "Once" done:

1. On the commit of the tag: `scripts/package.sh 1.1` (for a pre-release: `PLANNER_TAG=v1.1-alpha.2 scripts/package.sh 1.1`; for a nightly: `PLANNER_TAG=nightly-20270101-0530 scripts/package.sh 1.1`, with the version of the project, into `dist/nightly`). The result is `dist/prod/Planner-1.1.dmg` and `dist/prod/appcast.xml`, the published feed with the new version added.
2. `xcrun stapler validate` on the DMG the script's last lines name (`dist/prod/Planner-1.1.dmg`, or `dist/nightly/Planner-nightly-20270101-0530.dmg` for a nightly), then open that one and try the app.
3. Run the `gh` commands the script printed, and put the `version` and `sha256` lines it printed into the cask it names, in `Casks/` of `wmbt-dev/homebrew-tap` (the files are `scripts/wombat-planner.rb` and `scripts/wombat-planner@nightly.rb` here).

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

For the nightly channel the cask is `wmbt-dev/tap/wombat-planner@nightly`. The two casks conflict with each other (`conflicts_with cask:`), being one app: uninstall one before installing the other.

From then on the app updates itself; the casks say `auto_updates true`, so neither tool competes with Sparkle.

## What has been tried, and what has not

Tried on 2026-12-29 on the owner's Mac:

- `scripts/package.sh 1.0` to its end with the owner's Developer ID certificate, provisioning profile, notarization profile and Sparkle key (run by the coordinator): archive, export, notarization accepted, stapled, the feed signed with the real key, the DMG (version 1.0, build 42).
- The nightly channel, `PLANNER_TAG=nightly-20261229-0513 scripts/package.sh 1.0`, signed with Developer ID, without notarization and with a throwaway Sparkle key in a file, as the workflow gives it: `Planner-nightly-20261229-0513.dmg`, `appcast-nightly.xml` built into the app, a signed entry with the Unreleased notes, the lines for `wombat-planner@nightly`.
- `brew style` accepts both casks, the first with a version like `1.0-alpha.5`; the workflow files parse as YAML and each step passes `bash -n`.

Not tried:

- The workflows: no run of `release.yml`, no nightly starting it, no environment, no secrets. `actionlint` is not installed here.
- Publishing: no release, no feed upload, nothing pushed to the tap.
- An update installed by Sparkle under the real sandbox, and an install with Homebrew or mise; `brew livecheck` on the casks, which needs a published feed. Before relying on it, publish one version, install it, publish the next and watch the first update.
