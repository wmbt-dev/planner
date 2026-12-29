# TestFlight: Planner and Planner Dev, built by Xcode Cloud

Two installable apps from one target, side by side on Mac, iPhone and iPad:

| | Planner (prod) | Planner Dev |
|---|---|---|
| Bundle identifier | `me.wmbt.Planner` | `me.wmbt.Planner.dev` |
| Name on the device | Planner | Planner Dev |
| Icon and Dock band | blue | orange |
| Settings file | `Planner/Config/Prod.xcconfig` | `Planner/Config/Dev.xcconfig` |
| Scheme of the links that open it | `planner` | `planner-dev` |
| Widgets identifier and file | `me.wmbt.Planner.Widgets`, `WidgetsProd.xcconfig` | `me.wmbt.Planner.dev.Widgets`, `WidgetsDev.xcconfig` |
| Build configurations | Release | Debug, ReleaseDev |
| Scheme that archives it | Planner | Planner Dev |
| Xcode Cloud builds it | on a tag that begins with `v`, or by hand | on a tag that begins with `nightly-`, pushed once a night when `main` has moved, or by hand |

Anything you run from Xcode is a Debug build, so it is Planner Dev and never touches the data of the Planner you use every day.

The repository holds everything that is a plain file. The steps below are the part only you can do: Xcode, the developer account and App Store Connect. Follow them in order; the order matters in part 3 and part 5.

Marks used below: **[cannot be undone]** and **[costs money]**. Steps without a mark can be reverted.

Where a label is quoted from Apple's documentation it was read on 2026-12-26. Nothing on the App Store Connect side was tried; "not verified" marks what the documentation does not state. The section "What was checked" at the end lists it all.

## What separate bundle identifiers mean

The two apps are strangers to each other and to the system:

- **Calendar and reminders permission**: each app asks once. Both then read and write the same real calendars and reminders, so Planner Dev is not a sandbox for your data: an event deleted in Dev is deleted.
- **Claude API key**: the Keychain entry belongs to the app identifier, so you type the key once in each app. iCloud Keychain still carries each one to the same app on your other devices.
- **Settings**: separate defaults (calendar sets, hidden events, shortcuts, appearance). A fresh Planner Dev starts empty.
- **iCloud key-value store** (the second time zone): the store is named after the bundle identifier, so each app syncs with itself only.
- **Alternate app icons** (iPhone and iPad): chosen per app. An alternate icon picked in Planner Dev replaces the orange one, and the "Plain" preview in the picker shows the blue page in both apps.
- **Widgets and the App Group**: each app carries its own widgets and its own group (`group.me.wmbt.Planner`, `group.me.wmbt.Planner.dev`) for what the app hands them, so the widgets of one never show the other's calendar set. The Dev entitlements are copies (`PlannerDev.entitlements`, `PlannerWidgetsExtensionDev.entitlements`): a capability changed in Xcode has to be repeated in the copy by hand.
- **CloudKit**: the entitlements name one container, `iCloud.me.wmbt.Planner`. Nothing uses it yet. If it stays, both apps share it; see step 4.6.
- **TestFlight**: two app records, two tester groups, two build histories.

## What the audit found

Done in the repository:

| Need | State |
|---|---|
| Export compliance | `ITSAppUsesNonExemptEncryption` = false added to `Info.plist`. The app uses only HTTPS through `URLSession` and the system Keychain, which Apple names as exempt. Without the key every build waits for a questionnaire. |
| Mac app category | `LSApplicationCategoryType` = `public.app-category.productivity` added to `Info.plist`. |
| Privacy manifest | `Planner/Planner/PrivacyInfo.xcprivacy` added: a copy in `Planner/PlannerWidgets` for the widgets, `UserDefaults` (reasons CA92.1 and, for the App Group, 1C8F.1) and the active keyboard list that the emoji field reads (reason 54BD.1). No tracking, no collected data declared. |
| Two flavours | The two xcconfig files, `AppIconDev.icon`, and an orange band on the Dock icon the Mac app draws while it runs. |
| Usage strings | Present for calendars and reminders. The reminders one says "shows your reminders"; the app now also creates and ticks them, so consider rewording it (target Planner > Info, or Build Settings > "Privacy - Reminders Full Access Usage Description"). |
| Icons | Complete on both platforms: the Mac build has an `.icns`, the iOS build names its primary icon. |
| Version and build | `MARKETING_VERSION` 1.0, `CURRENT_PROJECT_VERSION` 1. Xcode Cloud numbers the builds itself; you raise the version by hand (step 7). |
| `ci_scripts/` | Two scripts in `Planner/ci_scripts/`. `ci_post_clone.sh`: a build started by a `v` tag takes its version from the tag. `ci_post_xcodebuild.sh`: after a successful archive of a build started by a tag, a GitHub release is published on that tag, named with the build number (step 7). Nothing else is needed: the package is local, has no remote dependencies, and no tool has to be installed to archive. |
| GitHub Actions and the documented builds | Unchanged and passing. |

Left for you, because they are target, capability or signing changes:

| Need | Step |
|---|---|
| A shared scheme. Xcode Cloud lists only shared schemes and the project has none. | 1 |
| Push Notifications and the CloudKit container: both are in the entitlements and neither is used. | 4.6 |
| Build configurations, xcconfig assignment, the second scheme. | 4 |

Already right: App Sandbox and Hardened Runtime are on, the calendars entitlement is on, signing is automatic with the team set, the key-value store entitlement is there. `aps-environment` says `development` in the file; the distribution profile sets `production` when Xcode Cloud signs, so the file needs no change.

## 1. Share the scheme

Xcode Cloud needs it before anything else.

1. Open `Planner/Planner.xcodeproj` in Xcode.
2. Product > Scheme > Manage Schemes…
3. In the row **Planner**, tick **Shared**. Close.
4. Commit the new file under `Planner/Planner.xcodeproj/xcshareddata/xcschemes/` and push it to `main`.

## 2. Identifiers and app records

Needs the paid Apple Developer Program membership (US$99 a year) **[costs money]**. The project already has a team, so you most likely have it.

### 2.1 Register the Dev identifier **[cannot be undone]**

An explicit App ID cannot be deleted once a build has been uploaded for it. `me.wmbt.Planner` most likely exists already, because Xcode registers it when it signs.

1. Go to <https://developer.apple.com/account> > Certificates, Identifiers & Profiles > Identifiers.
2. Check that `me.wmbt.Planner` is in the list. If it is not, create it as below with that identifier.
3. Click **+**, choose **App IDs**, Continue, choose **App**, Continue.
4. Description: `Planner Dev`. Bundle ID: **Explicit**, `me.wmbt.Planner.dev`.
5. Capabilities: tick **iCloud** (the key-value store needs it), **App Groups** and **WeatherKit**; then the **App Services** tab and tick **WeatherKit** there too (the weather stays empty without it, as it did for prod). Tick nothing else, unless you keep Push Notifications in step 4.6.
6. Continue, Register.
7. Under Identifiers, switch the list to **App Groups**, click **+** and register `group.me.wmbt.Planner.dev`. Then open the new identifier again, **App Groups** > Configure, and tick it.
8. Register a second one for the widgets the same way: `Planner Dev Widgets`, `me.wmbt.Planner.dev.Widgets`, capability **App Groups** only, with the same group.

### 2.2 Create the two app records **[cannot be undone]**

An app's name is reserved for you across the whole App Store; a removed record loses the name, its SKU can never be reused, and after the first upload neither can its bundle identifier. The name here is the store name, not the name under the icon, and it must be free: "Planner" alone is certainly taken, so pick something like "Wombat Planner".

1. Go to <https://appstoreconnect.apple.com> > Apps > **+** > New App.
2. Platforms: tick **iOS** and **macOS**. One record then holds both, with the same bundle identifier.
3. Name: your store name for prod. Primary Language: English. Bundle ID: `me.wmbt.Planner`. SKU: `planner`. User Access: Full Access.
4. Create.
5. Repeat for Dev: name with "Dev" at the end, Bundle ID `me.wmbt.Planner.dev`, SKU `planner-dev`.

### 2.3 An internal tester group in each app

Internal testers need no review from Apple, and there can be 100 of them; each must be a user of your App Store Connect team.

1. Open the app > TestFlight tab.
2. Next to **Internal Testing**, click **+**. Name the group `Me`. If the dialog offers automatic distribution, leave it on.
3. Add yourself as a tester.
4. Do the same in the other app.

## 3. Xcode Cloud for Planner (prod)

Do this now, before step 4. Xcode Cloud ties one product to one bundle identifier and finds it by the identifier written in the target, which is still `me.wmbt.Planner` at this point.

Included with the membership: 25 compute hours a month. More is paid, from US$49.99 a month **[costs money]**; you are not charged unless you choose a plan.

1. In Xcode: Integrate > Create Workflow… Choose the product **Planner**.
2. Xcode asks for access to the GitHub repository; follow it through and install the Xcode Cloud app on this repository only.
3. Edit the workflow it proposes:
   - Name: `Prod`.
   - Environment: the latest released Xcode (27.x) and macOS.
   - Start Conditions: delete "Branch Changes". Add **Tag Changes** > Custom Tags > tags beginning with `v`. Add **Manual Start**. The tag condition takes a prefix, not `v*`.
   - Actions: delete what is there. Add **Archive**, platform iOS, scheme Planner, Deployment Preparation **TestFlight (Internal Testing Only)**. Add a second **Archive**, platform macOS, same scheme and setting.
   - Post-Actions: add the TestFlight internal testing one for each archive and choose the group `Me`.
4. Save. Start a build to prove it: Control-click the workflow in the Report navigator (Cloud tab) > Start Build.
5. When it finishes, do the checks of step 6 for Planner.

"TestFlight (Internal Testing Only)" builds can never go to external testers or the App Store. That is right for now; change it to "TestFlight and App Store" when the app is ready for either.

## 4. The two flavours in Xcode

All of this is in the project file and can be reverted with git.

### 4.1 Add the settings files to the project

1. File > Add Files to "Planner"…
2. Select the folder `Planner/Config`. Untick every target under "Add to targets". Add.

They sit outside `Planner/Planner` on purpose: files in that folder are copied into the app.

### 4.2 Add the ReleaseDev configuration

1. Click the project **Planner** at the top of the navigator, then the project **Planner** (not a target) in the editor, then the **Info** tab.
2. Under Configurations click **+** > Duplicate "Release" Configuration. Name it `ReleaseDev`.

### 4.3 Assign the settings files

In the same Configurations table, open each configuration with its triangle and set the file in the rows of the targets **Planner** and **PlannerWidgetsExtension**. Leave the project row and the two test targets on None.

| Configuration | Planner | PlannerWidgetsExtension |
|---|---|---|
| Debug | Dev | WidgetsDev |
| Release | Prod | WidgetsProd |
| ReleaseDev | Dev | WidgetsDev |

### 4.4 Let the files win

A value set on the target beats the file, so three rows have to go.

1. Target **Planner** > Build Settings > All, Combined.
2. Find each of these, click the row once and press Delete. The value turns from bold to regular and shows what the file says:
   - Product Bundle Identifier
   - Product Name
   - Primary App Icon Set Name
   - Code Signing Entitlements
3. Target **PlannerWidgetsExtension** > Build Settings: delete **Product Bundle Identifier**, **Bundle Display Name** and **Code Signing Entitlements** the same way. An app whose widgets do not begin with its own identifier does not install.
4. From now on do not type in the Bundle Identifier field of Signing & Capabilities: it writes the target value back.

Check from the repo root:

```sh
for c in Debug Release ReleaseDev; do
  xcodebuild -showBuildSettings -project Planner/Planner.xcodeproj -target Planner -configuration $c \
    | grep -E ' (PRODUCT_BUNDLE_IDENTIFIER|FULL_PRODUCT_NAME|ASSETCATALOG_COMPILER_APPICON_NAME) ='
done
```

Expected: Debug gives `me.wmbt.Planner.dev`, `Planner.app`, `AppIconDev`; Release gives `me.wmbt.Planner`, `Planner.app`, `AppIcon`; ReleaseDev gives `me.wmbt.Planner.dev`, `Planner Dev.app`, `AppIconDev`. Debug keeps the file name `Planner.app` because the Test Host setting of PlannerTests spells that name out. Run it again with `-target PlannerWidgetsExtension`: the identifier is `me.wmbt.Planner.dev.Widgets` for Debug and ReleaseDev, `me.wmbt.Planner.Widgets` for Release.

### 4.5 The Mac app and the network

Nothing to do: "Outgoing Connections (Client)" is already ticked.

### 4.6 Drop what is not used (recommended)

In Signing & Capabilities:

- Remove **Push Notifications** (the trash button on its box). Nothing registers for them.
- Under **iCloud**, untick **CloudKit** and keep **Key-value storage** ticked.

Fewer capabilities to keep equal on two identifiers. If you keep CloudKit instead, both apps use the container `iCloud.me.wmbt.Planner`; when sync is built, decide whether Dev gets a container of its own. A container can never be deleted or renamed **[cannot be undone]**, so do not create one for Dev before it is needed.

### 4.7 The Planner Dev scheme

1. Product > Scheme > Manage Schemes…
2. Select **Planner**, click the gear > Duplicate. Name it `Planner Dev`. Tick **Shared**.
3. In the scheme editor that opens: Archive > Build Configuration > **ReleaseDev**. Leave Run and Test on Debug. Close.
4. The scheme **Planner** needs no change: it archives Release.

### 4.8 Check and commit

1. Run the checks of `CLAUDE.md` (package tests, lint, both builds).
2. Run the app on the Mac from Xcode. It is Planner Dev: an orange Dock icon, a fresh permission prompt, empty settings. Planner from TestFlight is untouched beside it.
3. Commit the project file and the new scheme, and push to `main`.

## 5. Xcode Cloud for Planner Dev

Done once, on 2026-12-27; kept for the day a product has to be made again. A product belongs to one bundle identifier and uploads to one app: a Dev archive built by the prod product is refused with ITMS-90055. Xcode finds the product by the identifier written plainly on the target, and by `xcshareddata/xcodecloud/manifest.json`, which it restores while the project is open. Typing the identifier on a tab of Signing & Capabilities is not enough: that writes a value for one configuration.

1. Target Planner > Build Settings > Product Bundle Identifier: with the row collapsed, type `me.wmbt.Planner.dev` (no space in front). Do not commit this.
2. Quit Xcode. Delete `Planner/Planner.xcodeproj/xcshareddata/xcodecloud/manifest.json`. Open the project again.
3. The Cloud tab of the Report navigator is now empty. Integrate > Create Workflow…, choose **Planner**. The setup connects the new product to the Dev app record.
4. Edit the workflow:
   - Name: `Dev`.
   - Start Conditions: **Tag Changes** > Custom Tags > tags beginning with `nightly-`, and **Manual Start**. No "Branch Changes".
   - Actions: **Archive** iOS and **Archive** macOS, both with scheme **Planner Dev**, Deployment Preparation **TestFlight (Internal Testing Only)**.
   - Post-Actions: TestFlight internal testing, group `Me`, for each archive.
5. Save, then undo steps 1 and 2: `git checkout Planner/Planner.xcodeproj`. Left in, the typed identifier turns prod builds into Dev ones.

Both products are called "Planner" in App Store Connect, after the target, and cannot be renamed; **View App** on a product's page shows which app it belongs to. Manage Dev from Apps > the Dev app > Xcode Cloud: Xcode shows only the product of the committed manifest, which is prod.

**Nightly.** `.github/workflows/nightly.yml` tags `main` as `nightly-<date>-<time>` at 06:30 Warsaw time unless its last commit already has such a tag, so Dev is built once a night and only when `main` has moved. Run the action by hand from the Actions tab for a build now. Two archives take roughly twenty minutes of the 25 free hours a month; watch App Store Connect > Xcode Cloud > Settings > Usage.

## 6. After the first build of each app

In App Store Connect:

- The build appears under TestFlight for **both** iOS and macOS, with a build number Xcode Cloud chose.
- No "Missing Compliance" warning on it. If there is one, `Info.plist` lost its `ITSAppUsesNonExemptEncryption` key.
- The group `Me` has the build. If it has not, add it by hand once (TestFlight > the build > add group); one of Apple's pages says Xcode Cloud builds are always added by hand, another describes the post-action doing it.
- No mail from Apple about a missing API declaration (ITMS-91053) or a missing icon. Such a mail names the key to fix.
- In the Dev build log, the package targets compile optimised (`-O`). How Xcode maps a configuration named ReleaseDev for a package is not documented; names without "Debug" are observed to build as release.

On the devices, install TestFlight (it is an app on the Mac too), accept the invitation, install:

- Both apps install side by side on Mac, iPhone and iPad, with the right names and icons. On the Mac they are `Planner.app` and `Planner Dev.app`.
- On the Mac, which is the first time the app runs sandboxed and signed for distribution: events load, **reminders load** (the documentation names the calendars entitlement for calendar data and is silent on reminders), a Claude request goes out, the API key saves and is still there after a restart.
- The second time zone picked on one device shows on another, per app.
- A build stops working 90 days after upload; a newer one replaces it.

## 7. Releasing prod from then on

1. Write the notes of the release, by hand, in `CHANGELOG.md`: give the lines under `## Unreleased` the heading of the version, `## 1.1`, and leave an empty `## Unreleased` above it. For one more pre-release of a version that has a heading already (`v1.1-alpha.2` after `v1.1-alpha.1`), move the lines under that heading instead. Commit it to `main` before the tag. Nothing does this for you; a tag whose version has no lines gets the Unreleased ones.
2. `git tag v1.1 && git push origin v1.1`. The tag sets the version: `Planner/ci_scripts/ci_post_clone.sh` takes the numbers after the `v`, up to three, and writes them into the clone before the build, so `v1.1` and `v1.1-alpha.2` both build version 1.1. Apple takes numbers only, so "alpha" stays in the tag.
3. A build started by hand, and the nightly Dev build, have no `v` tag and keep the version of the project: target Planner > General > Version (`MARKETING_VERSION`, shared by both flavours). Raise it there now and then so that Dev does not fall behind prod.

**Releases on GitHub.** The tag cannot say the build number, so the build says it back: after a successful archive `Planner/ci_scripts/ci_post_xcodebuild.sh` publishes a GitHub release on the tag that started the build, named like `v1.1-alpha.2 (build 14)`, with the notes of the build (below); GitHub writes them from the merged pull requests only when the changelog has none. A tag with a suffix (`-alpha.2`, every `nightly-` tag) gives a pre-release, a bare `v1.1` a full release. A build started by hand has no tag and gets no release. The script needs a token, set once on each workflow (Prod and Dev): GitHub > Settings > Developer settings > Fine-grained tokens, this repository only, Contents: Read and write; then in the workflow > Environment > Environment Variables add `GITHUB_RELEASE_TOKEN` with **Secret** ticked. Without it the script says so in the build log and the build still passes.

**Release notes.** One text, `CHANGELOG.md`, is shown in three places. `Planner/ci_scripts/release_notes.sh` picks the section of a build: a `v` tag gets the section of its version, by the rule of step 2 (`v1.1-alpha.2` gets `## 1.1`); a nightly tag, a build started by hand and a version without lines get `## Unreleased`. After a successful archive `ci_post_xcodebuild.sh` writes that section to `Planner/TestFlight/WhatToTest.en-US.txt`, which Xcode Cloud sends to TestFlight as "What to Test", and puts it in the GitHub release. The app carries the whole file and shows it as "What's New": once after its version changes, and from Settings > About. Nothing has to be set in Xcode Cloud or App Store Connect for this. To see what a tag would get: `sh Planner/ci_scripts/release_notes.sh CHANGELOG.md v1.1`.

Apple's page "Including notes for testers with a beta release of your app" (read on 2026-12-28) says the files are `WhatToTest.<LOCALE>.txt` in a folder named `TestFlight` "in the same folder as your Xcode project or workspace", and its own example writes the file from `ci_post_xcodebuild.sh`, so that stage is early enough. Not tried: no build has run with this script yet.

Build numbers are Xcode Cloud's; on the Mac they must keep rising, even across versions, so do not lower "Next Build Number" in the Xcode Cloud settings.

## What was checked

Checked on this machine, with signing off:

- The repository as it is: package tests, lint, the Mac build and the iOS build. The built apps carry the new `Info.plist` keys and the privacy manifest, and still have the identifier `me.wmbt.Planner`, because nothing reads the xcconfig files until step 4.
- Both xcconfig files parse and resolve to the values in the table of step 4.4 (`xcodebuild -showBuildSettings -xcconfig`).
- On a throwaway copy of the project with the Dev values written into the target: Mac and iOS builds give `Planner Dev.app` with `me.wmbt.Planner.dev`, the display name "Planner Dev", `AppIconDev` as the icon on both platforms, an orange Mac icon, and test targets that still build. The tests were not run there.

Read in Apple's documentation, not tried: the shared-scheme rule, start conditions and their names, the Archive action and its three Deployment Preparation choices, one product per bundle identifier, build numbering, the 25 hours and the prices, tester limits and the 90 days, what can and cannot be deleted or reused, the precedence of target values over a settings file, the reason codes of the privacy manifest.

Not verified at all:

- Every click in App Store Connect, the developer account and the Xcode Cloud workflow editor; some labels may differ from what is written here.
- That the calendars entitlement covers reminders in the sandbox, and that the Keychain and the key-value store work in a build signed for distribution.
- That TestFlight on the Mac installs two apps side by side when their file names differ (that is why the Dev archive has its own product name).
- The exact wording of "Duplicate "Release" Configuration", of the internal testing post-action, and of the Xcode version choice.
- The orange band of the running Mac app's Dock icon: it compiles, nobody has looked at it.
