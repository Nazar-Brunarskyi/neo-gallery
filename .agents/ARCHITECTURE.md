# NeO Gallery architecture

How NeO Gallery is built, as it stands now. The history of why, decision by decision, is in
[docs/](../docs/README.md). Rules in [rules/](rules/) and skills in [skills/](skills/) refer to this
file; when they disagree with it, this file wins.

**State (2026-12-19):** the repository is a skeleton. Folders, commands, scripts and empty Rust
crates exist. The desktop, web and Android apps and the CDK app are not generated yet.

Every statement that is a choice carries a status:

- `[decided]` — confirmed by the owner. Do not work against it; ask first.
- `[proposed]` — in use, not confirmed. Follow it, but do not treat it as settled.

The full list is in the [decision log](../docs/decisions/README.md).

## What it is

NeO Gallery uploads photos and videos to S3 storage that the user owns, and lets the user browse
and view them. It runs as a desktop app (macOS, Windows), an Android app and a web version.

## What it is not

- **Not a hosted file service.** Files live in the user's own bucket and never pass through our server.
- **Not dependent on a server.** With a directly connected storage the app works with a bucket and nothing else.
- **Not on iOS**, and not a native Windows 7 app. Windows 7 is served by the web version only.

## Glossary

| Term | Meaning |
|---|---|
| Storage | One S3 bucket connected to the app. |
| Direct connection | The user types the bucket and its keys into the app. No account, no server. |
| Account connection | The user signs in; storages attached to the account become available on that device through temporary keys. |
| Core | The Rust crate `neo-core`: all shared logic. |
| Wrapper | A thin layer that exposes the core to one client: `src-tauri`, `neo-ffi`, `neo-wasm`. |
| Viewing | Opening one photo or video and showing it in the app. |
| Thumbnail | A small image shown in a file list instead of the file name. |
| Bucket layout | Where folders, thumbnails and metadata live inside a bucket. |
| Admin | The owner of an AWS account, signed in through AWS SSO. |
| Deployer | A role that exists only while a deploy runs. |
| Stage | The name of one deployment, for example `dev`. |

"Preview" is ambiguous in this project and is not used: say *viewing* or *thumbnail*.

## System overview

```
   desktop (Tauri)        Android (Kotlin)        web (browser)
     React UI               Compose UI              React UI
        |                       |                       |
    src-tauri            neo-ffi (UniFFI)      neo-wasm (WebAssembly)
        +-----------------------+-----------------------+
                                |
                            neo-core ------------------> storage (S3 bucket), directly
                                |
                                +--- account mode only ---> account server (AWS Lambda)
                                                            sign-in, one-hour keys
```

One core serves all three clients. Each client reaches S3 itself. The account server never sees a file.

## Platforms

| Platform | How | Status |
|---|---|---|
| macOS 15 and later | desktop app on Tauri | `[decided]` |
| Windows 10+, 64-bit only | the same desktop app | `[decided]` |
| Android | native app | `[decided]` |
| Web | the same React code as the desktop app | `[decided]` |
| Windows 7 | web version only | `[decided]` |
| iOS | not built | `[decided]` |

## Storages

A storage is connected in one of two ways. Both can be used on the same device at once. `[decided]`

| | Direct connection | Account connection |
|---|---|---|
| How | the user enters the bucket and keys in the app | the user signs in to an account that has storages attached |
| Server | not needed | needed only to sign in and to issue temporary keys |
| Keys on the device | long-lived, in the system's protected key storage | temporary, one hour, refreshed automatically |
| On sign-out | the storage stays | every storage that came from the account is removed from the device |
| Available on | desktop, Android | desktop, Android, web |

While the app is open and the user is signed in, the core fetches new keys before the old ones
expire. Temporary keys are issued by AWS STS, so the account connection works with AWS S3. A direct
connection works with any S3-compatible storage. `[proposed]`

Assumptions, `[proposed]`:

- On sign-out the local cache of those storages is deleted too.
- The web version works only through an account: long-lived keys are never stored in a browser.
- On Android, background sync always works for a direct storage; for an account storage it works while the sign-in session is alive.

## What the app does

All `[decided]` unless marked.

- **Upload.** Photos and videos of various types go to a storage.
- **Folders.** The user can create a folder (for an event, say) and upload into it, or add files to an existing folder.
- **Desktop and web.** A whole folder is uploaded with its subfolders. There is no automatic sync.
- **Android.** Automatic sync, like Google Photos: a new photo on the phone uploads by itself. The
  phone gets its own folder in the storage, named after the phone model or a name the user gives;
  the phone's folder structure is mirrored inside it.
- **Viewing.** On all three clients a photo or video opens and plays inside the app.
- **Thumbnails.** The client that uploads a file creates its thumbnail: Android, Windows desktop,
  macOS desktop, and the web version through the core in WebAssembly.
- **Photos a browser cannot show.** When a client that can read such a photo (HEIC, RAW) uploads
  it, it also uploads a JPEG copy for viewing, so the photo can be seen on every client.
- **Sync direction.** One-way, phone to storage. Deleting a photo on the phone does not delete it
  from the storage: the storage acts as a backup.
- **Metadata.** Plain folder structure is enough for now. Albums, tags and search come later. They
  will be stored as files under `.neo/` in the bucket itself, so they work with no server and no
  account; each client builds a local index from them.

## Components

```
/
├── apps/
│   ├── desktop/          React UI + src-tauri (macOS, Windows 10+)
│   ├── web/              web version (Vite + React)
│   ├── android/          Kotlin + Jetpack Compose, a standalone Gradle project
│   └── server/           account server (Rust, AWS Lambda): package neo-server
├── crates/
│   ├── core/             shared logic: package neo-core
│   ├── core-ffi/         UniFFI wrapper for Kotlin: package neo-ffi
│   ├── core-wasm/        WebAssembly wrapper for the browser: package neo-wasm
│   └── api/              types shared by the core and the server: package neo-api
├── packages/
│   ├── ui/               React screens shared by desktop and web
│   └── platform/         "what the platform can do" interface, with Tauri and web implementations
├── infra/aws/
│   ├── permissions/      the deployer's permission set (CloudFormation)
│   ├── app/              CDK app: service stack and storage stack
│   └── scripts/          sh scripts behind `just aws ...`
├── scripts/              repo-wide scripts: deps.sh, check-agents.sh, check-docs.sh, pre-commit.sh, graph-rebuild.sh, tests/
├── dependencies          the tools the project needs, by group and system
├── docs/                 feature catalog, decision history; specs and plans, out of git
├── .githooks/            tracked git hooks; each calls a script in scripts/
├── .agents/              this file, rules, skills and roles for coding agents
└── justfile              the single entry point for every command
```

A package cannot be named `core`: that is the name of Rust's built-in library.

### The core (`crates/core`) `[proposed]`

- **Storages.** The list of connected storages of both kinds, refreshing temporary keys, removing account storages on sign-out.
- **Account.** Sign-in, the session, fetching the account's storages and keys from the server.
- **S3 access.** Listing, upload (large files in parts, resumable after an interruption), download.
- **Viewing.** The core issues a short-lived signed link to a file; the platform shows the photo or plays the video from it, straight from S3.
- **Bucket layout.** Where folders live, how the phone's folder is named, and the reserved `.neo/` folder for thumbnails, viewing copies and metadata.
- **Sync.** Comparing local files with the bucket, the queue, retries, local state.
- **Thumbnails.** Scaling a photo, or a video frame, down to a small JPEG and uploading it next to the file.

### What stays on each platform

- **Android.** Noticing new photos, background work, permissions, the phone's model name, access to files, the Keystore.
- **Desktop.** The folder picker, drag and drop, the system key storage.
- **Every client.** Screens, showing a photo, the video player, and taking one frame of a video for its thumbnail. Android takes the frame through the system; desktop and web through the built-in video player.

### Thumbnails in detail `[proposed]`

- **Photos.** The core makes the thumbnail with the same code on every client. This covers the formats the core reads by itself: JPEG, PNG, WebP and similar.
- **Videos.** The platform supplies one frame and the core turns it into a thumbnail. If the platform cannot decode the video, there is no thumbnail.
- **Storage.** Thumbnails live under `.neo/` in the same bucket. A file with no thumbnail is shown by name.
- **Web.** Thumbnails are made one at a time, in the background, after the file itself has uploaded.
- **Viewing copies.** For a photo in a format browsers cannot show, the platform decodes it and the
  core encodes a JPEG copy stored under `.neo/`. Android and macOS can do this for HEIC; the web
  version cannot, so such a photo uploaded from the web is shown by name with an offer to download.
- **HEVC video.** There is no transcoding. It gets a thumbnail when the uploading platform can
  decode a frame, plays where the platform can play it, and is offered as a download elsewhere.

### The account server (`apps/server`) `[decided]`

One Rust backend on AWS Lambda. It starts when a request arrives and costs nothing while idle. It
does three things and only these:

1. signs a user in;
2. remembers which storages are attached to an account;
3. issues keys to a storage that last one hour.

Locally it runs as a plain program from the same code. It is packaged as a zip built with
`cargo lambda`, not as a container: faster cold start, no Docker on the developer's machine, no
image registry in AWS.

AWS was chosen over Vercel at equal cost (about $0 a month for one user) because the server, the
database, sign-in and the bucket then deploy together and need no third-party service.

## Invariants

The rules that keep the design intact. Each names what catches a violation: a command, or
`[review]` when only a reader can.

| ID | Invariant | Caught by |
|---|---|---|
| I-1 | Files never pass through the account server. | `[review]` |
| I-2 | A directly connected storage needs no account and no server. | `[review]` |
| I-3 | The core knows no platform. Network, files, key storage and local state reach it through traits the platform implements. | `[review]` |
| I-4 | The core always builds for `wasm32-unknown-unknown`. | `just core check-wasm` |
| I-5 | Wrappers (`src-tauri`, `neo-ffi`, `neo-wasm`) only forward calls to the core. | `[review]` |
| I-6 | The bucket layout is defined in the core only. It is the contract between all clients. | `[review]` |
| I-7 | The core and the server exchange only types from `neo-api`. | the compiler |
| I-8 | UI code, React or Compose, holds no business logic. | `[review]` |
| I-9 | React code reaches the platform only through `packages/platform`. | `[review]` |
| I-10 | Apps do not depend on each other. Shared code lives in `crates/` and `packages/`. | `[review]` |
| I-11 | Shared UI runs in Chrome 109 and Firefox ESR 115. | `[review]`, later a lint |
| I-12 | Long-lived keys never reach a browser. Keys that come from an account are temporary and leave the device on sign-out. | `[review]` |
| I-13 | Deploy rights exist only while a deploy runs, and deploys run as the deployer, never as the admin. | `just aws deploy` |
| I-14 | No AWS account id, region or absolute path in code. | `[review]` |
| I-15 | Every script is POSIX sh and quotes its paths. | `sh -n`, `[review]` |

## Tooling

- **Monorepo.** Each ecosystem uses its own workspace (Cargo, pnpm, Gradle), and `just` is the one
  command runner above them. Nx, moon, Turborepo and Bazel were considered and not chosen. `[decided]`
- **Modules.** Every zone has a `justfile` next to its code: `core` (`crates/`), `desktop`, `web`,
  `android`, `server`, `aws` (`infra/aws/`). The root `justfile` connects them and holds only
  recipes that span zones.
- **Verbs.** The same in every zone: `dev` or `run`, `build`, `test`, `lint`, `fmt`.
- **Cross-zone order.** `build-android` builds the core for Android and generates Kotlin bindings,
  then runs Gradle. `build-web` builds the core as WebAssembly, then the site.
- **Shell.** Every recipe and script is POSIX sh. `[decided]` On Windows it runs in Git Bash. `[proposed]`
- **Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows.
- **Language.** Code, comments, commit messages and all documentation are in English. `[decided]`
- **Code style.** The rules for React and for the organisation of files are taken from another
  project of the owner: a component is a view, its logic a holder and hooks; props are typed by
  `IProps`; a component, a hook and a helper each have a folder of their own; a file sits next to
  its only user. (D-45) `[decided]` Every function, a component included, is an arrow function
  assigned to a `const`, and no component is typed with `React.FC`. (D-46) `[decided]` The rules
  are two guides, [components.md](rules/components.md) and [code-style.md](rules/code-style.md),
  changed only where the projects differ, and they cover the React code and the TypeScript beside
  it in `packages/`, `apps/web` and `apps/desktop/src` (P-18). Review catches a violation until
  the first React project is generated, which wires the lint rules (P-19). `packages/shared` is
  created when the first thing two projects use and none owns appears (P-20). `[proposed]`
- **Signing.** None for now: only the owner installs the apps. Revisit before giving an app to anyone else. `[decided]`
- **Tools.** The `dependencies` file is a table: group, command, package on macOS, package on
  Windows. `scripts/deps.sh` checks or installs a group. `[decided]` for one file, `[proposed]` for its format.
- **Commit harness.** The review of the staged change is the skill `committing-changes`: the change
  is committed as it is, findings are fixed in a second commit, and a mechanical failure, a secret or
  a conflict with a `[decided]` item stops the commit. An approved plan authorises the commits it
  lists; pushing always asks. `--no-verify` is never used. (D-29) `[decided]` The mechanics are plain
  tracked hooks in `.githooks/`, turned on by `just hooks-install` (not lefthook); the `pre-commit`
  hook runs `scripts/pre-commit.sh`, which maps the staged paths to `sh -n`, `check-agents`,
  `check-docs` and lint, and tests stay out of the hook. `[proposed]`
- **Work flow.** Every request is sized first. A project goes spec and design artifact, approval,
  plan, approval, implementation, on a `work/<topic>` branch merged into `main` with a fast-forward
  when the owner says so; a small change gets one approval on a chat design and goes on `main`;
  the commit is asked of the owner, as outside any plan. Each task gets two reviews: the repository's and Superpowers' own. (D-28) `[decided]`
  Specs and plans are written under `docs/specs/` and `docs/plans/` and kept out of git, like
  everything else the Superpowers plugin writes. (D-31) `[decided]` No tracked file links to a spec
  or a plan, and implementer subagents do not commit; the session that runs the plan does.
  `[proposed]` The procedure is the skill `planning-a-change`.
- **Knowledge graph.** Graphify builds a graph of the code and of the structure of the Markdown
  files with `just graph`. It is local to each clone, kept out of git in `graphify-out/`, and
  refreshed in the background by the hooks in `.githooks/` through `scripts/graph-rebuild.sh`; the
  model-based pass is the owner's manual step, and Graphify's own installers are never run.
  (D-30) `[decided]` Two `PreToolUse` guards in `.claude/settings.json` add Graphify's note to
  query the graph first, which this repository treats as advice. `[proposed]` The procedure is
  the skill `using-the-code-graph`.

## AWS

The CDK app describes two stacks. The account and region come from an AWS CLI profile named in
`.env`, which is not committed. `[decided]`

**Service stack**, deployed once. `[proposed]`

| Part | Purpose |
|---|---|
| Lambda | the account server |
| DynamoDB | accounts and the storages attached to them |
| Cognito | sign-in; one user for now, registration closed |
| S3 + CloudFront | hosting of the web version |

**Storage stack**, deployed once per storage, in any AWS account. `[proposed]`

| Part | Purpose |
|---|---|
| S3 bucket | the files |
| CORS configuration | lets the web version reach the bucket directly |
| Role for temporary access | the server issues one-hour keys through it |
| Limited policy for direct connection | long-lived keys can see this bucket only |

For personal use both stacks live in one account.

### Access: an admin and a temporary deployer `[decided]`

| Level | What it is | When it exists |
|---|---|---|
| Admin | the account owner, signed in through AWS SSO with MFA | always |
| Deployer | a role with the exact rights the stacks need | only between `permissions-up` and `permissions-down` |

```
just aws login              # the admin signs in through the AWS CLI
just aws permissions-up     # the admin creates the deployer role
just aws up                 # the deployer deploys the stacks
just aws permissions-down   # the admin deletes the deployer role
just aws deploy             # all three; the rights are removed even if the deploy fails
just aws down               # destroy the stacks
```

The deployer's permission set is a separate CloudFormation template applied with the AWS CLI.
`[proposed]` The deployer itself only hands work to the roles created by `cdk bootstrap`; what the
stacks may create is limited by the execution policy given to that bootstrap, which is not written yet.

Permissions are exact from the first deploy: every action is listed and scoped, with no wildcards.
The first deploys will fail until the list is complete, and each failure adds one action. `[decided]`

**Cost.** The service fits inside AWS's permanent free limits. The one real cost is storing the
photos: about $0.023 per GB a month, roughly $2.30 for 100 GB.

## The web version on Windows 7

The web version must run on Windows 7, including a 2010-2011 machine with 2 GB of memory and a
dual-core CPU. It is not a priority, but the bar is set from the start.

- Target browsers: Chrome 109 and Firefox ESR 115, the last ones released for Windows 7.
- Shared UI stays within that bar: Tailwind v3, and `eslint-plugin-compat` in the lint. `[proposed]`
- A folder is chosen with `<input type="file" webkitdirectory>` or by drag and drop.
- Two or three files upload at a time; long lists are rendered in parts.
- Uploading runs only while the tab is open. After the folder is chosen again, files already uploaded are skipped.
- If the browser cannot show a photo or video format, the app offers to download the file.

## Decision log

The log of every decision, with its id, status and date, is in [docs/decisions/README.md](../docs/decisions/README.md).
The full record of each one is in [docs/](../docs/README.md), next to the feature it belongs to. The
`[decided]` and `[proposed]` marks in this file stay, and they are the quick way to see a status.

## Open questions

None that block the work. Three items are still to be worked out when their turn comes:

1. **The format of the metadata files under `.neo/`**, when albums, tags and search are built (D-22).
2. **The exact list of deployer permissions** and the execution policy for `cdk bootstrap`. The
   approach is decided (D-25); the list itself is written during the first deploy.
3. **HEVC video on clients that cannot play it.** For now it is offered as a download. Transcoding
   is not planned.

## Deferred

- **Thumbnail speed on the Windows 7 machine.** Deferred by the owner on 2026-12-19. Build as if
  there is no problem: no measurement, no off switch. Revisit when the web version runs on that machine.
