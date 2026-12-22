# Releases: decisions

Decisions about how the desktop and Android apps are released and how they update themselves, oldest first. They belong to no single feature yet; the release work is to add a feature `updates`. Sources: [the architecture file](../../.agents/ARCHITECTURE.md), the specs, which are kept out of git (D-31), and git history.

## D-37: The desktop app is released through GitHub Releases and updates itself

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about releasing or updating the apps. Under "Tooling" it said "**Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows." and "**Signing.** None for now: only the owner installs the apps." The desktop app was not generated yet.

**Decision.** The owner decided on 2026-12-21 that the desktop app is released through GitHub Releases and updates itself. The reason is the owner's aim: after the setup, a new version is published as a GitHub Release that the installed apps find and install themselves, with no need for the owner's machine to ship. The alternatives are not recorded.

**Agreed.** The owner chose GitHub Releases and that the app updates itself; that it stays unsigned for the operating system is D-24. How it updates is the author's (P-16), which the owner may overturn. The work is stage 3, with a spec of its own, and needs the desktop app. The desktop app uses the Tauri updater: it checks on start, asks, downloads, verifies the updater signature, installs and restarts. It reads the update file of its own platform from the release `update-feed`, so a Windows release and a macOS release never touch each other's file. Each platform is released by its own workflow (D-42), the macOS one on a self-hosted runner (D-44). The Tauri updater's private key is a secret this stage adds. The first install shows a system warning, and updates through the updater are expected not to.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-38: The Android app is released through GitHub Releases and updates itself in the app, as the owner's NeO app does

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about releasing or updating the apps; under "Tooling" it said "**Signing.** None for now: only the owner installs the apps." The Android app was not generated yet.

**Decision.** The owner decided on 2026-12-21 that the Android app is released through GitHub Releases and updates itself the way the owner's NeO app does: it shows that an update exists, the owner presses "Update", and it installs. The alternatives are not recorded.

**Agreed.** The owner chose GitHub Releases and the NeO app's way: the app shows that an update exists, the owner presses "Update", and it installs. The details below are how the author reads the NeO app's `core/update` module and its `release.yml`, and the author's own calls: the key of NeO Gallery's own and the workflow's refusal of an APK signed with another key. They are proposed (P-16), and the owner may overturn them. The work is stage 3, with a spec of its own, and needs the Android app. The app reads `android.json` from the release `update-feed` (P-16) when it is opened, and every six hours in the background while it is closed, when there is a network. A version code higher than the installed one is an update: the app shows it on its screens, and the background check posts one notification per version. On "Update" the app downloads the APK with a progress bar and checks its SHA-256 against the feed file; a mismatch stops the install. The app hands the APK to the system installer. The first time, the owner allows "Install unknown apps" for NeO Gallery in the system settings; after that Android may skip its own confirmation, because the app updates itself, and Play Protect may still ask. The system replaces the app and keeps its data, and on the next start the app says which version it moved from and to. The release workflow refuses to publish an APK signed with a key other than the recorded one, because a phone refuses such an update. The very first install is by hand: the owner downloads the APK from the release page. The Android signing key and its passwords are secrets this stage adds, and NeO Gallery gets its own Android key, not the NeO app's.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-42: Each app has its own version and its own release workflow

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about versions or releases. The repository had no workflow.

**Decision.** The owner decided on 2026-12-21 that each app has its own version and its own release workflow: Android, desktop for Windows, and desktop for macOS. The alternatives and the reason are not recorded.

**Agreed.** The owner chose the three apps and that each has its own workflow; the runners other than the macOS one, and that the web version has no release, are the author's (P-16). Three workflows, each started by hand (D-40), each release one app from the commit it is run on: `release-android.yml` on a GitHub runner publishes the APK; `release-desktop-windows.yml` on a GitHub Windows runner publishes the Windows installer; `release-desktop-macos.yml` on the owner's own Mac, registered as a self-hosted runner (D-44), publishes the macOS bundle. The web version has no release: it changes when it is deployed.

**Done.** Nothing yet.

**Changed.** 2026-12-21: `release-android.yml` runs on the self-hosted runner on the owner's Mac, not on a GitHub runner (D-61). The Windows release keeps the runner named here until a spec of its own says where it is built.

**Outcome.** Nothing yet.

## D-43: A release is named by its date and time in the Ukrainian format

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about how a release or a version is named.

**Decision.** The owner decided on 2026-12-21 that a release is named by its date and time in the Ukrainian format, not by a number such as `v1.2`. The reason is not recorded. How the tag and the version inside the app are made is the author's call P-16.

**Agreed.** The owner chose the date and time in the Ukrainian format. The rest is the author's (P-16), which the owner may overturn. A release is shown as the app and the moment, for example "Android 21.12.2026 14:30". The app shows the owner the date, not a number. The owner types no tag and no version: one press releases the commit under the current date, and no version is stored in the repository, so there is nothing to forget to raise.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-44: The macOS desktop release will run on a self-hosted runner

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said "**Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows." Nothing ran in GitHub Actions.

**Decision.** The owner decided on 2026-12-21 that the macOS desktop release will run on a self-hosted runner. It is not built now; it is recorded in the documentation. The alternatives and the reason are not recorded.

**Agreed.** The owner chose only that the macOS release will use a self-hosted runner and that it is not built now. The rest is the author's, which the owner may overturn: the runner is the owner's own Mac (P-16), used by the one workflow `release-desktop-macos.yml` (D-42); when it is built, it is registered to this repository alone. The hand-start rule (P-17) does not make it safe in a public repository, because a pull request from a fork can bring its own workflow file; before the runner is added, it must be closed to pull requests from forks, and how is an open question for stage 3.

**Done.** 2026-12-21: the runner is built on the owner's Mac and registered to this repository, by D-47. The workflow `release-desktop-macos.yml` does not exist yet.

**Changed.** 2026-12-21: how the runner is closed to pull requests from forks is answered for now by D-46: only collaborators may open a pull request. 2026-12-21: the runner is no longer "not built now": D-47 builds it, and it runs only while the owner runs it by hand.

**Outcome.** Nothing yet.

## P-16: A release workflow makes its own tag in Kyiv time, the version in the app sorts by time, and all update files live in one release update-feed

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about tags, versions or update files.

**Decision.** Two calls of the author, which the owner may overturn. The release workflow makes the tag itself, `<app>-DD.MM.YYYY-HH.MM` in Kyiv time, for example `android-21.12.2026-14.30`, and the version inside the app is a number made from the same moment that sorts by time. A tag cannot hold a colon or a space, and the Tauri updater and Android both decide "newer" by comparing numbers, which a day-first date does not do. The update files of all apps live in one fixed release, `update-feed`, and each release workflow replaces its own file there. GitHub's "latest release" is one per repository, so with three apps releasing apart, the address `releases/latest/` would point at whichever app was released last. No other approach is recorded.

**Agreed.** A workflow reads the clock in Kyiv time when it starts, and makes from that moment the tag, the release and the version. Android needs a whole number that only grows; the Tauri updater needs three numbers separated by dots; the exact form is for the stage 3 spec. The release `update-feed` holds one small file per app and platform: `android.json`, `desktop-windows-x86_64.json` and `desktop-darwin-aarch64.json`. A release workflow publishes its dated release with the binary, then replaces its own file in `update-feed`. The apps read the feed from that fixed address, and the desktop app asks for the file of its own platform. This entry also carries the rest of the author's sketch of the releases, recorded in D-37, D-38, D-42, D-43 and D-44 as the author's: the Tauri updater's steps; the Android app's checks, every six hours in the background, and the SHA-256 check against the feed, as the author reads the NeO app; NeO Gallery's own Android key, and the workflow's refusal of an APK signed with another key; the runners of the release workflows, the macOS one being the owner's own Mac; that the web version has no release; and that the app shows the date and no version is typed or stored.

**Done.** Nothing yet.

**Changed.** 2026-12-21: the runner of the macOS release is no longer only the author's call: the owner decided in D-47 that it is the owner's own Mac, and built it.

2026-12-21: the Android release no longer runs on a GitHub runner: the owner decided that it runs on the self-hosted runner (D-61), which it reaches by the label `neo-android-release` (P-30). The exact form of the version numbers, left here to a later spec, is P-30.

**Outcome.** Nothing yet.

## D-47: The self-hosted runner is built now, lives in github-runner/ and runs only while the owner runs it

Status: decided, 2026-12-21

**Before.** D-44 said the macOS release will run on a self-hosted runner, the owner's own Mac, and that it is not built now. D-46 let only collaborators open a pull request. No runner was registered to the repository, and both workflows ran on `ubuntu-latest`.

**Decision.** The owner decided on 2026-12-21 to build the runner now, on the owner's Mac, in a folder `github-runner/` at the root of the repository whose name has no space and which git ignores. The runner runs only in the foreground while the owner runs it with `just runner-start`, and stops on Ctrl+C; it is never installed as a service. `just runner-setup` registers it and `just runner-remove` unregisters it and deletes the folder. The reason: only the workflows the owner starts are to run on the owner's machine. The author first proposed a folder next to the repository; the owner chose the folder inside it.

**Agreed.** The owner approved the design with these calls of the author, which the owner may overturn. One script, `scripts/runner.sh setup|start|remove`, behind the three recipes. Setup runs only on macOS on Apple silicon, downloads the runner 2.338.2 and refuses it unless its SHA-256 matches, and changes nothing when the runner is already registered. The GitHub tokens come from `gh` as the owner's personal account, whichever `gh` account is active, so no token is copied by hand; `gh` is a row of a new group `runner` in `dependencies`. The runner is named `neo-mac` and has one label, `neo-macos-release`, and none of GitHub's default labels, so a job that asks for `self-hosted` does not reach it; the release workflow will ask for `neo-macos-release`. The runner updates itself, because GitHub stops giving jobs to a runner that falls too far behind. `.graphifyignore` and `scripts/check-agents.sh` skip `github-runner/` as well, because the runner keeps its own checkout of the repository there. The limit: while it runs, the runner takes any queued job with its label, including one from an outside contributor's pull request that the owner approved, so the owner approves no such run.

**Done.** 2026-12-21: `scripts/runner.sh` with its tests in `scripts/tests/runner.test.sh`, the recipes `runner-setup`, `runner-start` and `runner-remove` in the root `justfile`, the `runner` group in `dependencies`, and the ignore entries. On the owner's Mac the runner was registered, started and seen online and listening for jobs, stopped by an interrupt as Ctrl+C sends, removed from GitHub, and registered again. Commit 09dd44a.

2026-12-21: the review fixes are in 166ca95. The runner's name, label and token source are recorded as the author's calls in P-21.

**Changed.** The repository has one self-hosted runner, `neo-mac`, offline except while the owner runs `just runner-start`. No workflow uses it yet.

2026-12-21: Deploy server uses the runner, by a second label `neo-deploy` (D-55, P-24); `just runner-start` now clears the admin's AWS profile, region and stage before it starts the runner.

2026-12-21: `scripts/runner.sh` named the repository `Nazar-Brunarskyi/neo`, another repository of the owner's, so `neo-mac` was registered there and no workflow of NeO Gallery could reach it. It now names `Nazar-Brunarskyi/neo-gallery`; the runner is to be removed with `just runner-remove` and registered again with `just runner-setup`, which also gives it both labels.

2026-12-21: every workflow of the repository runs on the runner (D-57); it has a third label, `neo-validate`.

2026-12-21: the first run on the runner failed: the runner passes the path of each run step's script to bash unquoted, and the path of the project folder, `NeO Gallery`, had a space. The owner decided to rename the folder to `NeO_Gallery`; the workflows keep the runner's default shell.

2026-12-21: the registration again to `neo-gallery`, asked for above, is done: `neo-mac` is registered to `Nazar-Brunarskyi/neo-gallery` with the labels `neo-macos-release`, `neo-deploy` and `neo-validate`, and GitHub shows it online while it runs.

2026-12-21: the project folder is renamed `NeO_Gallery`, so no part of the runner's path has a space. As far as the files in `github-runner/` show, the runner was not registered again for it: its registration files are older than the rename.

**Outcome.** 2026-12-21: a folder whose own name has no space is not enough: the path of the repository on the owner's Mac has one, and the first workflow run on the runner failed on it (D-57).

2026-12-21: with the folder renamed, Infrastructure up, Validate and Deploy server passed on the runner (D-57).

## P-21: The self-hosted runner is neo-mac, with the one label neo-macos-release, and gets its tokens through gh

Status: proposed, 2026-12-21

**Before.** D-47 built the self-hosted runner on the owner's Mac and recorded these choices in its *Agreed* as calls of the author, with no entry of their own.

**Decision.** Three calls of the author, which the owner may overturn. The runner is named `neo-mac`. It has the one label `neo-macos-release` and none of GitHub's default labels, so a job that asks for `self-hosted` does not reach it, and the release workflow asks for `neo-macos-release`. `scripts/runner.sh` takes the registration and removal tokens from `gh` as the owner's personal account, whichever `gh` account is active, so no token is copied from the GitHub page by hand. No other approach is recorded.

**Agreed.** Not confirmed on their own; the owner approved D-47's design, which held these calls. The label is the one name a workflow uses to reach the runner, so renaming it means changing the release workflow too. `gh` is a row of the group `runner` in `dependencies`.

**Done.** 2026-12-21: built in commit 09dd44a, with D-47.

**Changed.** 2026-12-21: the runner `neo-mac` with the label `neo-macos-release` was built and registered to the repository (D-47).

2026-12-21: the runner has a second label, `neo-deploy`, for Deploy server (P-24); the release keeps `neo-macos-release`.

2026-12-21: the runner has a third label, `neo-validate`, for Validate (P-25).

2026-12-22: the runner has a fourth label, `neo-android-release`, for Release Android (P-30); `scripts/runner.sh` registers all four, and its test checks them. The runner registered before gets it once, by registering again or through the GitHub API.

**Outcome.** Nothing yet.

## D-61: The web deploy and the macOS and Android releases run on the self-hosted runner, like every other workflow

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 had, under "Releases", the table of release workflows: "`release-android.yml` | a GitHub runner | the APK", "`release-desktop-windows.yml` | a GitHub Windows runner | the Windows installer" and "`release-desktop-macos.yml` | a self-hosted runner (D-44) `[decided]`: the owner's own Mac (D-47) `[decided]` | the macOS bundle". Under "GitHub Actions" it said: "All four workflows run on that runner, so none starts until the owner runs `just runner-start`, and a run waits in the queue until then. (D-57) `[decided]`" The runner of the Android release was the author's call in P-16. No release workflow and no workflow that deploys the web version existed.

**Decision.** The owner decided on 2026-12-21 that there are GitHub Actions workflows that deploy the web version, release the Tauri app and release the Android app, and that all of them run on the self-hosted runner, like every other workflow (D-57). This reverses the runner P-16 gave the Android release, a GitHub runner. The alternatives are not recorded, and no reason is recorded beyond "like every other workflow".

**Agreed.** The owner chose the three workflows and their runner. Their names, labels and environments are the author's (P-30), which the owner may overturn: "Deploy web", `deploy-web.yml`, with the label `neo-deploy`, the environment `aws` and the concurrency group `aws`; "Release desktop macOS", `release-desktop-macos.yml`, with `neo-macos-release`; "Release Android", `release-android.yml`, with a new label, `neo-android-release`. Each is started by hand (D-40), waits in the queue until the owner runs `just runner-start` (D-57), and checks the Mac's tools instead of installing them (P-25). The Windows release is not part of this decision: the spec makes no Windows build, because a Mac cannot build its installer, and leaves where it is built to a spec of its own.

**Done.** 2026-12-21: "Release desktop macOS" (`release-desktop-macos.yml`, label `neo-macos-release`) exists and has not run; "Release Android" does not exist yet.

2026-12-22: "Release Android" (`release-android.yml`, label `neo-android-release`, environment `android-release`) exists and has not run. "Validate" also builds the debug APK (`just build-android`).

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-65: The skeletons' releases only publish; self-update is the next project

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, under "Releases": "Planned: nothing here is built yet but the self-hosted runner." and "**Desktop.** The desktop app updates itself. (D-37) `[decided]`" and "**Android.** The app updates itself the way the owner's NeO app does: it shows that an update exists, the owner presses 'Update', and it installs. (D-38) `[decided]`". The Tauri updater, the in-app Android update and the release `update-feed` were proposed in P-16 and not built.

**Decision.** The owner decided on 2026-12-21, answering yes to question 3 of the spec, that the release workflows built now only publish, and that self-update is the next project, not this one. Two approaches were weighed. A, publish only: build, sign where needed, and publish a dated GitHub Release with the file. B, publish and update: the same, plus the Tauri updater, the Android in-app update and the feed. A was chosen, with the parts of B that cannot be added later without a reinstall. The reason, the author's call d: the owner asked for apps that can be deployed, with no functionality, and updates are a feature with a design of their own: the NeO app's way, the feed, a second key.

**Agreed.** The owner's yes covers (d): no Tauri updater, no in-app Android update and no `update-feed` release are built here; D-37 and D-38 stand and become the next project, the feature `updates`. Two calls of the author, approved with the spec, which the owner may overturn. (e) The release workflows already follow D-43 and P-16 in what they publish: a dated tag, a dated release, and a version number inside the app made from the same moment, because the first installed build must already carry a number that a later one beats, or the first self-update cannot install over it. (f) The Android APK is signed with NeO Gallery's own permanent key from the first release, and the workflow refuses an APK signed with another (P-16), because a phone refuses an update signed with a different key, so a first release under a throwaway key would force an uninstall later. How the tag and the numbers are made is P-30.

**Done.** 2026-12-21: the workflow "Release desktop macOS" exists (`release-desktop-macos.yml`) and only publishes the `.dmg`, with no updater and no `update-feed`; "Release Android" does not exist yet.

2026-12-22: the workflow "Release Android" exists (`release-android.yml`) and only publishes the APK, with no in-app update and no `update-feed`. (f) is built: a release build is signed with NeO Gallery's own key and stops without it, and `apps/android/scripts/check-cert.sh` refuses an APK whose certificate is not `ANDROID_CERT_SHA256` before anything is published. The key itself is not made yet; `just android keystore-create` makes it.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-30: How a release is made: the numbers in UTC, the environment release, the label neo-android-release, gh with the workflow's token, Apple silicon only

Status: proposed, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, under "Releases": "The workflow makes the tag itself when it starts, `<app>-DD.MM.YYYY-HH.MM` in Kyiv time, for example `android-21.12.2026-14.30`, shown as 'Android 21.12.2026 14:30'. The version inside the app is a number from the same moment that sorts by time. Nobody types a tag or a version, and none is stored in the repository. (P-16) `[proposed]`" P-16 left the exact form of the numbers to a later spec. The runner had three labels, `neo-macos-release`, `neo-deploy` and `neo-validate` (P-21, P-24, P-25). The only GitHub environment was `aws` (P-13).

**Decision.** Calls of the author, approved with the spec, which the owner may overturn. (p) "Release Android" asks for a new runner label, `neo-android-release`; "Deploy web" uses `neo-deploy` and "Release desktop macOS" uses `neo-macos-release`. The reason: one label per kind of work, as P-21, P-24 and P-25 do; the new label needs the runner registered again, once. (q) The two release workflows run in a new GitHub environment, `release`, usable from `main` only, which holds the Android signing secrets. The reason: releases then come from `main` only, as deploys do through the environment `aws` (P-13). (u) The macOS app is built for Apple silicon only. The reason: the runner is an Apple-silicon Mac, and P-16 names one macOS update file, `desktop-darwin-aarch64.json`; an Intel build is added when someone needs it. Section 8 of the spec: one script, with tests, reads the clock once and prints everything a release needs. The tag is `<app>-DD.MM.YYYY-HH.MM` in Kyiv time, for example `android-21.12.2026-14.30` and `desktop-macos-21.12.2026-14.30`; the title is the app and the moment, "Android 21.12.2026 14:30"; the app shows the moment. The Android version code is `YYDDDHHMM` of the same instant in UTC, year, day of the year, hour and minute, for example `263551230`; the desktop version is `YYYY.MMDD.HHMM` of the same instant in UTC, three numbers, for example `2026.1221.1230`. The numbers use UTC because Kyiv's clock repeats an hour each autumn and a number must only grow; the version code stays under Android's limit until 2100. A release is published with `gh` and the workflow's own token, with no third-party action: the tag and the release are made in one step, after the build and every check have passed, from the commit the workflow runs on. No other approach is recorded for these calls.

**Agreed.** No version is typed or stored in the repository (D-43). The deploy recipes of the two apps refuse to run unless `GITHUB_ACTIONS` is `true` and the workflow has handed them its token: a guard against a slip, in the spirit of D-48, not a wall, since a release has no key like the deployer's and `gh` on the Mac is signed in as the owner. A recipe makes the Android keystore once, outside the repository, and prints what goes into GitHub; the environment `release` holds the keystore, its passwords and its alias as secrets, and the certificate's SHA-256 as a variable. The key and its passwords are never in the repository or in a log. `scripts/runner.sh` registers the fourth label. The file names of the release assets are left to the builder.

**Done.** 2026-12-21: `scripts/release.sh <app> <file>` creates the release with `gh` and the workflow's token, after it checks `GITHUB_ACTIONS`, `GH_TOKEN`, `GITHUB_SHA`, the moment and an `https://` `NEO_SERVER_URL`; `just desktop deploy macos` runs it for the `.dmg`, copied to `NeO-Gallery-<stamp>-macos-arm64.dmg`, and the workflow "Release desktop macOS" (`release-desktop-macos.yml`, label `neo-macos-release`, environment `desktop-release`) builds without the token and publishes with it. The recipe does not build: the build step has no token. `apps/desktop/scripts/build.sh` refuses a `NEO_VERSION` that is not three numbers. Tests in `scripts/tests/release.test.sh`.

2026-12-21: `scripts/build-moment.sh` reads the clock once (or `NEO_NOW`) and prints the four values in the form `$GITHUB_ENV` takes, with tests in `scripts/tests/build-moment.test.sh`. In `NEO_VERSION` the month-and-day part and the hour-and-minute part carry no leading zeros: `2026.1025.30` for 00:30 UTC on 25 October, never `2026.1025.0030`. The tool `wasm-pack` moved to a new group `web` of `dependencies`, and the group `desktop` is gone, since the Tauri CLI is a pnpm dependency.

2026-12-22: the Android release. `just android keystore-create` (`apps/android/scripts/keystore.sh`) makes the key once with `keytool`, a PKCS12 store with an RSA 4096 key under the alias `neo-gallery`, valid 100 years, in `$HOME/.neo-gallery/android-release.jks` or `NEO_ANDROID_KEYSTORE_FILE`; it refuses an existing file, takes the password from `NEO_ANDROID_KEYSTORE_PASSWORD` when it is set and otherwise lets `keytool` ask, and prints the certificate's SHA-256 and the names of the four secrets and the variable, never a password. `app/build.gradle.kts` signs a release build from `NEO_ANDROID_KEYSTORE_FILE`, `NEO_ANDROID_KEYSTORE_PASSWORD`, `NEO_ANDROID_KEY_ALIAS` and `NEO_ANDROID_KEY_PASSWORD`, and stops, naming them, when one is missing; `just android build-release` runs it with no Gradle or Kotlin daemon. `just android deploy` never builds: after `scripts/release.sh android --check`, `apps/android/scripts/publish.sh` checks the release APK with `check-cert.sh` (the newest `apksigner` of the SDK, case and colons ignored) and publishes it as `NeO-Gallery-<stamp>.apk`. "Release Android" (`release-android.yml`, label `neo-android-release`, environment `android-release`, concurrency `release-android`) checks the server address before the build, decodes the key from the environment into `$RUNNER_TEMP`, builds without the token with the passwords in that step only, publishes with the token and the variable `ANDROID_CERT_SHA256`, and deletes the key with `if: always()`. `scripts/runner.sh` registers the fourth label. `*.jks` and `*.keystore` are ignored by git. Tests in `scripts/tests/android-scripts.test.sh` and `scripts/tests/runner.test.sh`. It has not run, and no key exists yet.

2026-12-22: the review fixes. "Release Android" builds the core's bindings in a step of its own, without the signing values, so only Gradle gets them; its pre-build step also refuses an empty `ANDROID_CERT_SHA256`. The release-signing guard of `app/build.gradle.kts` covers the bundle (`bundleRelease`) as well as the APK. `keystore.sh` makes the key's folder readable by its owner only even when it exists. `*.p12` and `*.pfx` are ignored by git.

**Changed.** 2026-12-21: the owner renamed the GitHub environment (q) `release` into two: `desktop-release` for the macOS release, which holds no secret yet and only limits the workflow to `main` (it will hold the Tauri updater key and an Apple certificate), and `android-release` for the Android signing secrets. Wherever this entry says the environment `release`, read those two.

**Outcome.** Nothing yet.
