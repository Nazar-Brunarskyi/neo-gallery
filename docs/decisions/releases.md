# Releases: decisions

Decisions about how the desktop and Android apps are released and how they update themselves, oldest first. They belong to no single feature yet; the release work is to add a feature `updates`. Sources: [the architecture file](../../.agents/ARCHITECTURE.md), the specs, which are kept out of git (D-31), and git history.

## D-37: The desktop app is released through GitHub Releases and updates itself

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about releasing or updating the apps. Under "Tooling" it said "**Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows." and "**Signing.** None for now: only the owner installs the apps." The desktop app was not generated yet.

**Decision.** The owner decided on 2026-12-21 that the desktop app is released through GitHub Releases and updates itself. The reason is the owner's aim: after the setup, a new version is published as a GitHub Release that the installed apps find and install themselves, with no need for the owner's machine to ship. The alternatives are not recorded.

**Agreed.** The work is stage 3, with a spec of its own, and needs the desktop app. The desktop app uses the Tauri updater: it checks on start, asks, downloads, verifies the updater signature, installs and restarts. It reads the update file of its own platform from the release `update-feed` (P-16), so a Windows release and a macOS release never touch each other's file. The Windows build runs on a GitHub Windows runner and the macOS build on a self-hosted runner (D-44), each in its own workflow (D-42). The Tauri updater's private key is a secret this stage adds. The desktop app stays unsigned for the operating system (D-24): the first install shows a system warning, and updates through the updater are expected not to.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-38: The Android app is released through GitHub Releases and updates itself in the app, as the owner's NeO app does

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about releasing or updating the apps; under "Tooling" it said "**Signing.** None for now: only the owner installs the apps." The Android app was not generated yet.

**Decision.** The owner decided on 2026-12-21 that the Android app is released through GitHub Releases and updates itself the way the owner's NeO app does: it shows that an update exists, the owner presses "Update", and it installs. The alternatives are not recorded.

**Agreed.** The work is stage 3, with a spec of its own, and needs the Android app. It follows the NeO app's `core/update` module and its `release.yml`. The app reads `android.json` from the release `update-feed` (P-16) when it is opened, and every six hours in the background while it is closed, when there is a network. A version code higher than the installed one is an update: the app shows it on its screens, and the background check posts one notification per version. On "Update" the app downloads the APK with a progress bar and checks its SHA-256 against the feed file; a mismatch stops the install. The app hands the APK to the system installer. The first time, the owner allows "Install unknown apps" for NeO Gallery in the system settings; after that Android may skip its own confirmation, because the app updates itself, and Play Protect may still ask. The system replaces the app and keeps its data, and on the next start the app says which version it moved from and to. The release workflow refuses to publish an APK signed with a key other than the recorded one, because a phone refuses such an update. The very first install is by hand: the owner downloads the APK from the release page. The Android signing key and its passwords are secrets this stage adds, and NeO Gallery gets its own Android key, not the NeO app's.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-42: Each app has its own version and its own release workflow

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about versions or releases. The repository had no workflow.

**Decision.** The owner decided on 2026-12-21 that each app has its own version and its own release workflow: Android, desktop for Windows, and desktop for macOS. The alternatives and the reason are not recorded.

**Agreed.** Three workflows, each started by hand (D-40), each release one app from the commit it is run on: `release-android.yml` on a GitHub runner publishes the APK; `release-desktop-windows.yml` on a GitHub Windows runner publishes the Windows installer; `release-desktop-macos.yml` on the owner's own Mac, registered as a self-hosted runner (D-44), publishes the macOS bundle. The web version has no release: it changes when it is deployed.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-43: A release is named by its date and time in the Ukrainian format

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about how a release or a version is named.

**Decision.** The owner decided on 2026-12-21 that a release is named by its date and time in the Ukrainian format, not by a number such as `v1.2`. The reason is not recorded. How the tag and the version inside the app are made is the author's call P-16.

**Agreed.** A release is shown as the app and the moment, for example "Android 21.12.2026 14:30". The app shows the owner the date, not a number. The owner types no tag and no version: one press releases the commit under the current date, and no version is stored in the repository, so there is nothing to forget to raise.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-44: The macOS desktop release will run on a self-hosted runner

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said "**Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows." Nothing ran in GitHub Actions.

**Decision.** The owner decided on 2026-12-21 that the macOS desktop release will run on a self-hosted runner. It is not built now; it is recorded in the documentation. The alternatives and the reason are not recorded.

**Agreed.** The runner is the owner's own Mac. When it is built, it is registered to this repository alone and used by the one workflow `release-desktop-macos.yml` (D-42). It is safe in a public repository only because no workflow can be started by a pull request (D-40, P-17).

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-16: A release workflow makes its own tag in Kyiv time, the version in the app sorts by time, and all update files live in one release update-feed

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said nothing about tags, versions or update files.

**Decision.** Two calls of the author, which the owner may overturn. The release workflow makes the tag itself, `<app>-DD.MM.YYYY-HH.MM` in Kyiv time, for example `android-21.12.2026-14.30`, and the version inside the app is a number made from the same moment that sorts by time. A tag cannot hold a colon or a space, and the Tauri updater and Android both decide "newer" by comparing numbers, which a day-first date does not do. The update files of all apps live in one fixed release, `update-feed`, and each release workflow replaces its own file there. GitHub's "latest release" is one per repository, so with three apps releasing apart, the address `releases/latest/` would point at whichever app was released last. No other approach is recorded.

**Agreed.** A workflow reads the clock in Kyiv time when it starts, and makes from that moment the tag, the release and the version. Android needs a whole number that only grows; the Tauri updater needs three numbers separated by dots; the exact form is for the stage 3 spec. The release `update-feed` holds one small file per app and platform: `android.json`, `desktop-windows-x86_64.json` and `desktop-darwin-aarch64.json`. A release workflow publishes its dated release with the binary, then replaces its own file in `update-feed`. The apps read the feed from that fixed address, and the desktop app asks for the file of its own platform.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
