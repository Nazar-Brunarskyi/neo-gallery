# NeO Gallery architecture

How NeO Gallery is built, as it stands now. The history of why, decision by decision, is in
[docs/](../docs/README.md). Rules in [rules/](rules/) and skills in [skills/](skills/) refer to this
file; when they disagree with it, this file wins.

**State (2026-12-21):** the repository is a skeleton. Folders, commands and scripts exist. The Rust crates are stubs, except
`neo-api`, `neo-core`, `neo-wasm` and `neo-ffi`, which hold the `GET /random` types, the call and its
WebAssembly and UniFFI wrappers. The account server answers `GET /health` and `GET /random` (the skeletons' scaffolding endpoint), and nothing else, and the CDK app has
three stacks, the infrastructure, the server and the web version; the web stack and the web
hosting have not been deployed yet. Seven GitHub workflows, Validate, Infrastructure up,
Infrastructure down, Deploy server, Deploy web, Release desktop macOS and Release Android, exist. The first four have run; the other three have not. Infrastructure up, Validate and
Deploy server passed on the owner's Mac on 2026-12-21, once the project folder had no space in
its name (see D-57), and left both stacks of stage `dev` deployed, with the server answering
`GET /health`. Infrastructure down has run once, on GitHub's machines, before the workflows moved
to the Mac.
The web version exists, a Vite + React site that mounts the random number screen over the
WebAssembly core. The desktop app exists, a Tauri 2 app for macOS (Apple silicon) that mounts the
same screen over a Tauri command into the core. The Android app exists, Kotlin and Jetpack
Compose with one screen of the same four states over the core's Kotlin bindings; it has run in
its unit tests, not yet on a device or an emulator.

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
| Admin | The owner of an AWS account, signed in through the browser (`aws login` or AWS SSO) on their own machine. Sets up each stage's deployer once. |
| Deployer | The IAM user `neo-<stage>-deployer` that deploys from GitHub Actions. It can only hand work to the stage's CDK roles. |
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
│   ├── desktop/          React UI + src-tauri (macOS, Windows 10+): package @neo/desktop, crate neo-desktop; macOS only so far
│   ├── web/              web version (Vite + React): package @neo/web
│   ├── android/          Kotlin + Jetpack Compose, a standalone Gradle project: modules app (com.neogallery.app) and core-bindings (generated, not in git)
│   └── server/           account server (Rust, AWS Lambda): package neo-server
├── crates/
│   ├── core/             shared logic: package neo-core
│   ├── core-ffi/         UniFFI wrapper for Kotlin: package neo-ffi
│   ├── core-wasm/        WebAssembly wrapper for the browser: package neo-wasm
│   └── api/              types shared by the core and the server: package neo-api
├── packages/
│   ├── ui/               React screens shared by desktop and web: package @neo/ui
│   └── platform/         "what the platform can do" interface, with Tauri and web implementations: package @neo/platform
├── tools/
│   └── eslint/           the project's own ESLint plugin, with its tests: `just test-lint-rules`
├── infrastructure/aws/
│   ├── permissions/      deployer.yaml: the deployer user, the cut-down CDK bootstrap, the policies and the server's secret (CloudFormation)
│   ├── app/              CDK app: the infrastructure stack, the server stack and the web stack
│   └── scripts/          sh scripts behind `just aws ...`
├── .github/workflows/    validate.yml, infrastructure-up.yml, infrastructure-down.yml, deploy-server.yml, deploy-web.yml, release-desktop-macos.yml and release-android.yml, all started by hand only
├── scripts/              repo-wide scripts: deps.sh, check-agents.sh, check-docs.sh, check-workflows.sh, pre-commit.sh, graph-rebuild.sh, runner.sh, tests/
├── github-runner/        the self-hosted GitHub runner on the owner's Mac, out of git (D-47)
├── dependencies          the tools the project needs, by group and system
├── docs/                 feature catalog, decision history; specs and plans, out of git
├── .githooks/            tracked git hooks; each calls a script in scripts/
├── .agents/              this file, rules, skills and roles for coding agents
└── justfile              the single entry point for every command
```

A package cannot be named `core`: that is the name of Rust's built-in library. The infrastructure
folder is `infrastructure/`, not `infra/`. (D-39) `[decided]`

### The core (`crates/core`) `[proposed]`

- **Storages.** The list of connected storages of both kinds, refreshing temporary keys, removing account storages on sign-out.
- **Account.** Sign-in, the session, fetching the account's storages and keys from the server.
- **S3 access.** Listing, upload (large files in parts, resumable after an interruption), download.
- **Viewing.** The core issues a short-lived signed link to a file; the platform shows the photo or plays the video from it, straight from S3.
- **Bucket layout.** Where folders live, how the phone's folder is named, and the reserved `.neo/` folder for thumbnails, viewing copies and metadata.
- **Sync.** Comparing local files with the bucket, the queue, retries, local state.
- **Thumbnails.** Scaling a photo, or a video frame, down to a small JPEG and uploading it next to the file.
- **The server call (built).** `Core::new(server_url, http)` takes the server's address and an
  implementation of the trait `HttpClient` (one async `get`, which returns a status and a body or a
  network error). Its one call, `random_number`, asks `GET /random`, reads `RandomNumber` from
  `neo-api` and refuses a value outside 1 to 100. `CoreError` has three kinds, `network`,
  `server` and `bad-answer`, each with a short English message. The trait is implemented by each
  wrapper, never in the core. The feature `ts` generates the TypeScript types. (P-26) `[proposed]`

### What stays on each platform

- **Android.** Noticing new photos, background work, permissions, the phone's model name, access to files, the Keystore.
- **Desktop.** The folder picker, drag and drop, the system key storage.
- **Every client.** Screens, showing a photo, the video player, and taking one frame of a video for its thumbnail. Android takes the frame through the system; desktop and web through the built-in video player.

### The platform interface (`packages/platform`) `[decided]`

- **One UI, two implementations.** The screens in `packages/ui` are the same on desktop and web.
  They call one TypeScript interface in `packages/platform`, which has two implementations: Tauri
  (`invoke` → `src-tauri` → `neo-core`) and web (`neo-wasm` → `neo-core`). Each app picks its
  implementation once, in its entry file. A screen never asks where it runs: what a platform cannot
  do, the interface reports as a capability. The web build carries no Tauri code, and the desktop
  build no WebAssembly. The interface's methods come with the first feature that needs them.
  (D-51) `[decided]`
- **What exists today.** `packages/platform` has three entry points: `@neo/platform` (the
  `IPlatform` interface, `PlatformProvider`, `usePlatform`, `toCoreError` and the generated types),
  `@neo/platform/web` (`createWebPlatform`, which loads `neo-wasm`) and `@neo/platform/tauri`
  (`createTauriPlatform`, which calls a Tauri command). The only method is `randomNumber`, the
  skeletons' scaffolding call (D-59). Every rejection of a call is a `CoreError`: an implementation
  passes what it caught through `toCoreError`, which turns anything else into a `bad-answer` error
  with the message `Something went wrong.` The two implementations import nothing of each other:
  the web one nothing from `@tauri-apps`, the Tauri one nothing from `wasm/`. (P-28) `[proposed]`
- **Local files.** On desktop the app hands over a file's path, and `src-tauri`, which implements
  the core's file trait (I-3), reads the disk; file bytes never cross the Tauri IPC. On the web
  `neo-wasm` implements that trait over a browser `File` and reads it in parts. Screens pass a local
  file on as one opaque type. (D-52) `[decided]`
- **Types.** The TypeScript types of the core's data are generated from Rust by one generator for
  both implementations; `wasm-bindgen` makes only the web's function glue. The interface itself is
  written in `packages/platform`. (D-53) `[decided]` The generator is `ts-rs`, switched on by the
  cargo feature `ts` of `neo-core`, which also switches on that of `neo-api`. (P-26) `[proposed]`
  `neo-wasm` passes data in the same JSON form
  as Tauri: `null` for a missing value, plain objects for maps, `number` for 64-bit integers, and
  string map keys only. (D-56) `[decided]`
- **WebAssembly on the web.** The core runs in the main thread; making thumbnails runs in a Web
  Worker so the screen does not stall. The video frame is taken in the main thread and handed over,
  and the core still decides what is made when. (D-54) `[decided]`

### Thumbnails in detail `[proposed]`

- **Photos.** The core makes the thumbnail with the same code on every client. This covers the formats the core reads by itself: JPEG, PNG, WebP and similar.
- **Videos.** The platform supplies one frame and the core turns it into a thumbnail. If the platform cannot decode the video, there is no thumbnail.
- **Storage.** Thumbnails live under `.neo/` in the same bucket. A file with no thumbnail is shown by name.
- **Web.** Thumbnails are made one at a time, in the background, after the file itself has
  uploaded, in a Web Worker (D-54).
- **Viewing copies.** For a photo in a format browsers cannot show, the platform decodes it and the
  core encodes a JPEG copy stored under `.neo/`. Android and macOS can do this for HEIC; the web
  version cannot, so such a photo uploaded from the web is shown by name with an offer to download.
- **HEVC video.** There is no transcoding. It gets a thumbnail when the uploading platform can
  decode a frame, plays where the platform can play it, and is offered as a download elsewhere.

### The account server (`apps/server`) `[decided]`

One Rust backend on AWS Lambda. It starts when a request arrives and costs nothing while idle. It
does three things and only these (`GET /random` is temporary scaffolding of the app skeletons, D-59, until the first real feature replaces it):

1. signs a user in;
2. remembers which storages are attached to an account;
3. issues keys to a storage that last one hour.

Locally it runs as a plain program from the same code. It is packaged as a zip built with
`cargo lambda`, not as a container: faster cold start, no Docker on the developer's machine, no
image registry in AWS.

AWS was chosen over Vercel at equal cost (about $0 a month for one user) because the server, the
database, sign-in and the bucket then deploy together and need no third-party service.
The cost and the bucket parts of that reason no longer hold: the database is now Aurora, which
adds a few dollars a month (D-35, see "Cost" under "AWS"), and the bucket is made by hand (D-33).

**Database.** Accounts and the storages attached to them are kept in PostgreSQL on Aurora
Serverless v2, not DynamoDB. (D-35) `[decided]` It has a minimum of 0 ACU and pauses by itself when
idle. It is private in a VPC: the Lambda joins the VPC and reaches AWS STS over IPv6 through an
egress-only gateway, with an STS VPC endpoint as the fallback. No NAT gateway and no public
address. (P-15) `[proposed]` The first request after a pause waits up to about 15 seconds, so the
Lambda's timeout and the clients' sign-in allow for it. None of it is built yet: it comes with the
account feature.

**Code layout.** Each test file sits beside the file it tests, in its own `<name>_test.rs` file, and
each feature is a module or folder of its own. (D-50) `[decided]` Each feature exposes `router()`,
which `app.rs` joins; the mechanics are in the server rules. (P-23) `[proposed]` This holds for
`apps/server` only; `crates/` is not covered.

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
| I-13 | Every deploy goes through this stage's CDK roles. The deployer user can do nothing but hand work to them, their rights are exact lists with no wildcard, except CloudFront's (D-66), and every role a stack creates carries the permissions boundary. | `just test-scripts` (`scripts/tests/aws-scripts.test.sh`, `aws-permissions.test.sh`), the CDK app's test of the synthesized template (`just aws test`), `[review]` |
| I-14 | No AWS account id, region or absolute path in code; a system tool's fixed install location is not such a path. | `[review]` |
| I-15 | Every script is POSIX sh and quotes its paths. | `sh -n`, `[review]` |
| I-16 | Every GitHub Actions workflow is started by hand. | `just check-workflows` |

## Tooling

- **Monorepo.** Each ecosystem uses its own workspace (Cargo, pnpm, Gradle), and `just` is the one
  command runner above them. Nx, moon, Turborepo and Bazel were considered and not chosen. `[decided]`
- **Modules.** Every zone has a `justfile` next to its code: `core` (`crates/`), `desktop`, `web`,
  `android`, `server`, `aws` (`infrastructure/aws/`). The root `justfile` connects them and holds only
  recipes that span zones.
- **Verbs.** The same in every zone: `dev` or `run`, `build`, `test`, `lint`, `fmt`.
- **Cross-zone order.** `build-android` builds the core for Android and generates Kotlin bindings,
  then runs Gradle. `build-web` generates the core's TypeScript types, builds the core as WebAssembly, then the site;
  `just lint` and `just test` generate the same two inputs before `web lint` and `web test`, and the
  Kotlin bindings before `android lint` and `android test`.
- **Shell.** Every recipe and script is POSIX sh. `[decided]` On Windows it runs in Git Bash. `[proposed]`
- **Desktop builds.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows.
  Only the macOS build exists so far: it is for Apple silicon, an `.app` and a `.dmg` with an ad-hoc signature (D-67), and
  `apps/desktop/scripts/build.sh` runs it.
- **Language.** Code, comments, commit messages and all documentation are in English. `[decided]`
- **Code style.** The rules for React and for the organisation of files are taken from another
  project of the owner: a component is a view, its logic a holder and hooks; props are typed by
  `IProps`; a component, a hook and a helper each have a folder of their own; a file sits next to
  its only user. (D-45) `[decided]` Every function, a component included, is an arrow function
  assigned to a `const`, and no component is typed with `React.FC`. (D-58) `[decided]` The rules
  are two guides, [components.md](rules/components.md) and [code-style.md](rules/code-style.md),
  changed only where the projects differ, and they cover the React code and the TypeScript beside
  it in `packages/`, `apps/web` and `apps/desktop/src` (P-18). The lint rules are wired
  (P-19): a root ESLint config and the plugin in `tools/eslint/`; review covers what lint cannot see. `packages/shared` is
  created when the first thing two projects use and none owns appears (P-20). `[proposed]`
- **Signing.** No operating-system signing of the desktop app for now: only the owner installs the
  apps. Revisit before giving an app to anyone else. (D-24) `[decided]` The macOS bundle carries an
  ad-hoc signature, the identity `-`: no certificate, no Apple account and no notarisation, which
  is within D-24. (D-67) `[decided]` Android has one permanent release key of its own, made once
  by `just android keystore-create` outside the repository; a release build reads it from four
  `NEO_ANDROID_*` variables and stops without them. The Tauri updater will get a key of its own
  when the desktop app updates itself. (P-16, P-30) `[proposed]`
- **Tools.** The `dependencies` file is a table: group, command, package on macOS, package on
  Windows. `scripts/deps.sh` checks or installs a group. `[decided]` for one file, `[proposed]` for its format.
- **Commit harness.** The review of the staged change is the skill `committing-changes`: the change
  is committed as it is, findings are fixed in a second commit, and a mechanical failure, a secret or
  a conflict with a `[decided]` item stops the commit. An approved plan authorises the commits it
  lists; pushing always asks. `--no-verify` is never used. (D-29) `[decided]` The mechanics are plain
  tracked hooks in `.githooks/`, turned on by `just hooks-install` (not lefthook); the `pre-commit`
  hook runs `scripts/pre-commit.sh`, which maps the staged paths to `sh -n`, `check-agents`,
  `check-docs`, `check-workflows` and lint, and tests stay out of the hook. `[proposed]`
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

The CDK app describes three stacks, the infrastructure, the server and the web version; a storage
bucket is made by hand, not by a stack.
The account and region come from an AWS CLI profile named in `.env`, which is not committed.
`[decided]` In GitHub Actions they come from the deployer's keys and the variable `AWS_REGION` of
the GitHub environment `aws`. (P-13) `[proposed]`

**Three stacks per stage.** The infrastructure stack `neo-<stage>-infra` holds what outlives a deploy
of the server; the server stack `neo-<stage>-server` holds the server. (D-49) `[decided]` The web
version is the third, `neo-<stage>-web`, deployed by `just web deploy` through the stage's CDK
roles, with no new role for the deployer. (D-62) `[decided]` The stack, its script
`deploy-web.sh`, the recipe `just web deploy` and its workflow "Deploy web" are built; none has run yet. In
stage 1 the infrastructure stack holds the server's execution role `neo-<stage>-server`, which
carries the boundary, and its log group `neo-<stage>-server`; the server stack holds the Lambda
`neo-<stage>-server` and its public function URL. The server stack finds the role and the log
group by their fixed names, with no CloudFormation export, and every deploy is `cdk deploy
--exclusively` of one stack, so a deploy of one never changes the other. When the Lambda zip has
not been built, the CDK app gives the server stack a placeholder, which `up` and `down` never
deploy. (P-22) `[proposed]`

**The server's secret.** Each stage has one Secrets Manager secret, `neo-<stage>-server`, for the
server's own secrets (sign-in, keys). It is a resource of the deployer template, not of a stack,
created with the value `{}`, so values entered in AWS outlive "Infrastructure down"; deleting the
deployer deletes it with no recovery window. The server's role may only `GetSecretValue` on it,
which the boundary allows and nothing else does, and the Lambda gets its name, never a value, as
`NEO_SERVER_SECRET`. Values never go into git. Nothing reads it yet. (P-31) `[proposed]`

The infrastructure stack also holds the web version's hosting (D-62, D-63) `[decided]`: the bucket
`neo-<stage>-web-<account>-<region>`, private, TLS only, read only by the CloudFront distribution
through origin access control; the distribution, HTTPS only, the cheapest price class,
`index.html` as the root, tagged `neo-stage` with the stage; the role `neo-<stage>-web-deploy` of
the helper that copies the site in, which carries the boundary, and its log group of the same
name; and the output `WebUrl`, the site's address at CloudFront's own domain. The web stack holds
only the bucket deployment: CDK's helper function, which the stack names `neo-<stage>-web-deploy`
too, with the built site as its asset. It finds the bucket, the role and the log group by their
fixed names, stores every file with `Cache-Control: no-cache`, removes files that are no longer in
the site, and empties the bucket when it is deleted. When `apps/web/dist` has no `index.html`, the
CDK app gives the web stack a placeholder page. (P-22) `[proposed]` The pieces of the service and when each arrives (P-04) `[proposed]`:

| Part | Purpose | When |
|---|---|---|
| Lambda `neo-<stage>-server`, a zip, with a public function URL and its role and log group | the account server | stage 1: a skeleton that answers `GET /health` with its version (P-14) `[proposed]` and `GET /random`, a number from 1 to 100, for the app skeletons (D-59) `[decided]`; the stack outputs the function URL as `ServerUrl` |
| Secrets Manager secret `neo-<stage>-server`, empty until a value is entered in AWS | the server's own secrets | in the deployer template; read by nothing yet (P-31) `[proposed]` |
| Aurora Serverless v2, PostgreSQL, private in a VPC | accounts and the storages attached to them | with the account feature (D-35) `[decided]`, (P-15) `[proposed]` |
| Cognito | sign-in; one user for now, registration closed | with the account feature (P-04) `[proposed]` |
| S3 + CloudFront | hosting of the web version: a private bucket behind CloudFront, at CloudFront's own address; the stack outputs it as `WebUrl` | in the infrastructure stack, written and not deployed yet (D-62, D-63) `[decided]` |

**Storages.** A storage bucket is created by hand, in any AWS account. The repository will hold
the permission files to copy and a setup guide, written with the owner from the owner's
screenshots. (D-33) `[decided]` None of it is written yet. Everything is built for AWS S3 first;
R2 through an account is deferred. (D-34) `[decided]`

### Access: an admin, a deployer user and the stage's CDK roles

Deploys run in GitHub Actions as the deployer. The admin signs in through the browser on their
own machine and runs one script, which creates the deployer user and shows its keys; the owner
pastes them into GitHub. The deployer may do only what the stacks need. (D-32) `[decided]`
Nothing runs as the deployer on the admin's machine, and the admin's machine runs nothing but the
deployer's commands. (D-48) `[decided]`

| Level | What it is | When it exists |
|---|---|---|
| Admin | the account owner, signed in through the browser (`aws login` or AWS SSO) with MFA, on their machine | always |
| Deployer | an IAM user `neo-<stage>-deployer` with one access key | from `deployer-create` until `deployer-delete` |
| CDK roles | three roles of this stage's bootstrap: deploy, file upload, and the one CloudFormation works as | from `deployer-create` |

The deployer can do nothing but hand work to the CDK roles: its whole policy is to assume this
stage's deploy role and file-upload role, by their exact names, and to read this stage's bootstrap
version parameter. The bootstrap is the project's own template, cut down from the stock CDK one,
one per stage: the asset bucket for the Lambda zip, the deploy role (CloudFormation actions on the
stacks `neo-<stage>-infra`, `neo-<stage>-server` and `neo-<stage>-web` only), the file-upload role (writes to that bucket only), the role
CloudFormation works as, and the version parameter. It has no lookup role, no image role and no
container registry. What a stack may create is the execution policy `neo-<stage>-cdk-execution`,
attached to the role CloudFormation works as. Every role a stack creates carries the permissions
boundary `neo-<stage>-boundary`. The execution policy denies removing a boundary from a role and
denies changing or deleting the boundary and the execution policy themselves, and it lets a role
be passed only to Lambda and only when the role is `neo-<stage>-server` or
`neo-<stage>-web-deploy`. Every resource a stack
creates is named `neo-<stage>-...`, and the rights name each one exactly: a star stands only for a
suffix that cannot be named in advance (a stack id, a change-set id, the objects in the asset
bucket, the log streams), so one stage cannot touch another's resources. (P-12) `[proposed]`

Permissions are exact from the first deploy: every action is listed and scoped, with no wildcards.
The first deploys will fail until the list is complete, and each failure adds one action. (D-25)
`[decided]` The action goes into the template, then `deployer-create` runs on the admin's machine and the
workflow runs again; the agent starts and reads the workflow with `gh`, each run with the owner's
say-so. (P-22) `[proposed]`
One exception is recorded: a CloudFront distribution and an origin access control have no name in
their ARN, so the execution policy's CloudFront statement covers every distribution of the
account, under a comment of its own, narrowed by a stage tag where AWS allows it. (D-66) `[decided]`
AWS allows it for a distribution: creating, tagging, reading, updating and deleting one require
its tag `neo-stage` to be the stage. An origin access control has no tags, so its actions are
not narrowed. (D-66) `[decided]` The rights are five statements, split by the condition each
action takes, each under a comment `# no resource scope: CloudFront`. (P-12) `[proposed]`

The deployer's keys are secrets of the GitHub environment `aws`, which only the branch `main` may
use; the environment also holds the variables `AWS_REGION` and `NEO_STAGE`. (P-13) `[proposed]` A
key is printed to the terminal once and written nowhere else: not to a file, a stack output, a log
or git. (P-12) `[proposed]`

There are three levels, each with its own commands. (D-48) `[decided]`

```
just aws login              # the admin signs in through the browser
just aws whoami             # show which AWS identity the scripts would use
just aws deployer-create    # the admin's machine: policies, bootstrap and user; a new key is printed once
just aws deployer-rotate    # the admin's machine: a new key, printed once; the old one goes once the new one is in GitHub
just aws deployer-delete    # the admin's machine, asks first: refuses while any of the three stacks exists
just aws up                 # the deployer, in Actions: deploys the infrastructure stack only
just aws down               # the deployer, in Actions: deletes the web stack, then the server stack, then the infrastructure stack
just server deploy          # the deployer, in Actions: builds the zip, deploys the server stack only
just web deploy             # the deployer, in Actions: deploys the web stack only, with the site built before it
```

`up`, `down`, `server deploy` and `web deploy` stop before any AWS call when `AWS_ACCESS_KEY_ID` is not set or
`AWS_PROFILE` is set, and say that they run in GitHub Actions. `down` destroys the web stack,
then the server stack, then the infrastructure stack, and stops at the first failure; a stack that is not
deployed counts as destroyed, as the first run of "Infrastructure down" showed. When `server deploy` fails, it adds a line to run
"Infrastructure up" if `neo-<stage>-infra` does not exist yet. `deployer-create` is safe to run
again: a second run updates the policies and prints no key. The names of the commands and what
each does are the author's calls (P-22) `[proposed]`; the three levels, and that the commands of
the second and third run only in Actions, are the owner's (D-48) `[decided]`.

Each thing that ships has its own deploy command. `just web deploy` is built, with the
workflow "Deploy web", and so are `just desktop deploy macos` and `just android deploy`, with the
release workflows (see Releases); `just desktop deploy windows` is recorded and not built, because
the Windows app does not exist yet. (D-48, P-22) `[decided]`/`[proposed]` The web's script: `deploy-web.sh` refuses, before any AWS
call, without the deployer's keys or with a profile, and deploys the web stack alone with `cdk
deploy --exclusively`. (D-62) `[decided]` It also refuses when `NEO_SERVER_URL` does not start with
`https://` or `apps/web/dist/index.html` is missing, and with `--check` it checks the keys and
`NEO_SERVER_URL` only and exits, so that a recipe can refuse before it builds. (P-22) `[proposed]`

### GitHub Actions

Every workflow is started by hand: its one trigger is `workflow_dispatch`, and none runs on a push,
a pull request, a tag or a schedule. (D-40) `[decided]` `just check-workflows` fails on any other
trigger, and on a third-party action not pinned to a full commit SHA. It runs in `just ci` and in
the pre-commit hook. (P-17, I-16) `[proposed]`

That rule covers the workflow files of this repository only. For a pull request from a fork, GitHub
runs the workflow files of the pull request itself, with a read-only token and no secrets, and
`just check-workflows` cannot see them. So only collaborators may open a pull request, and a run
from an outside contributor's pull request waits for the owner's approval; both are repository
settings. (D-46) `[decided]` A pull request is checked by starting `validate` by hand on its
branch. (D-40, D-41) `[decided]`

- **validate**, started on any branch, runs the tests and builds what a deploy builds, so the
  owner can look before deploying. (D-41) `[decided]` That is `just ci`, the Lambda zip and
  `cdk synth` of the stacks; it uses no secret and changes nothing, and no deploy workflow runs it
  first. (P-14, D-49) `[proposed]` It also builds the web version (`just build-web`), the desktop
  app and the debug APK (`just build-android`).
- **Infrastructure up** runs `just aws up` as the deployer user: the infrastructure stack. It
  installs no Rust. (D-48) `[decided]`
- **Infrastructure down** asks for the stage name and stops, before any step has the keys, unless
  it matches the stage of the environment; then it runs `just aws down`, which deletes the three stacks.
  (D-48) `[decided]`, (P-22) `[proposed]`
- **Deploy server** builds the Lambda zip in a step without the keys, then runs `just server deploy`
  with them: the server stack.
  (D-48) `[decided]` It runs on the self-hosted runner on the owner's Mac, not on GitHub's
  machines, so a deploy compiles only what changed and waits in the queue until the owner starts
  the runner. (D-55) `[decided]` It reaches the runner by the label `neo-deploy`; the checkout keeps
  `target/` between runs, and with it whatever earlier runs left in ignored folders, and the tools
  are the Mac's own, checked and never installed by the run. (P-24) `[proposed]` A job there runs
  as the owner's macOS user and could read the admin's AWS session in `~/.aws`; the deploy scripts
  use only the deployer's keys, so that separation is a rule of the scripts, not of the machine.
  (D-55) `[decided]`
- **Deploy web** fixes the build moment, builds the site in a step without the keys, with the
  repository variable `NEO_SERVER_URL` (the output `ServerUrl` of Deploy server) in it, then runs
  `just web deploy` with the keys: the web stack. It refuses before it deploys when the keys are
  missing or `NEO_SERVER_URL` does not start with `https://`. It runs on the same runner and by
  the same label as Deploy server. (D-62) `[decided]`

All seven workflows run on that runner, so none starts until the owner runs `just runner-start`,
and a run waits in the queue until then. (D-57) `[decided]` The four AWS workflows ask for the
label `neo-deploy` and Validate for `neo-validate`; each checks out with `clean: false` and checks
the Mac's tools with `just deps-check` instead of installing any. (P-25) `[proposed]`

The four run in the environment `aws`, so from `main` only (P-13) `[proposed]`, and share one
concurrency group, `aws`, so that two runs against AWS never overlap. The same group keeps only one
pending run: GitHub replaces it with a newer one, so start the next workflow only when the last has
finished. (P-22) `[proposed]`

Because no workflow of this repository runs on a pull request, GitHub cannot refuse a merge for
failing checks. The checks before a merge are the pre-commit hook, `just ci` on the machine, and
`validate` when the owner starts it.

**Cost.** About $0 a month until the database exists. The database then adds a few dollars a
month, because it pauses when idle; about $44 a month if it never paused (D-35, P-15). The one
other real cost is storing the photos: about $0.023 per GB a month, roughly $2.30 for 100 GB.

## Releases

Built so far: the self-hosted runner, `scripts/release.sh` and the workflows `release-desktop-macos.yml`
and `release-android.yml` (P-30) `[proposed]`; neither has run yet. The Windows release and the
update feed are not built. The release workflows only publish; the apps do not update themselves yet. (D-65) `[decided]`

The repository is public, and its GitHub Releases carry the apps. (D-36) `[decided]` Each app has
its own version and its own release workflow (D-42), started by hand like every workflow (D-40).
`[decided]` A workflow releases its app from the commit it is run on, on the runner below. (P-16)
`[proposed]`

| Workflow | Runs on | Publishes |
|---|---|---|
| `release-android.yml` | the self-hosted runner (D-61) `[decided]` | the APK |
| `release-desktop-windows.yml` | a GitHub Windows runner | the Windows installer |
| `release-desktop-macos.yml` | a self-hosted runner (D-44) `[decided]`: the owner's own Mac (D-47) `[decided]` | the macOS bundle |

The web version has no release: it changes when it is deployed. (P-16) `[proposed]`

`release-desktop-macos.yml` ("Release desktop macOS") runs on the label `neo-macos-release` in the
GitHub environment `desktop-release`, which holds no secret yet and only limits the run to `main`;
the Android release uses the environment `android-release` for its signing secrets. (P-30)
`[proposed]` The workflow builds the app for Apple silicon without the token, with `CI=true` because
the `.dmg` step cannot reach a Finder session on the runner, then `just desktop deploy macos`
publishes the `.dmg` through `scripts/release.sh` with the workflow's own token. The version inside
the app is `NEO_VERSION` (`YYYY.MDD.HMM`, UTC), which `apps/desktop/scripts/build.sh` refuses when it
is not three numbers. (P-30) `[proposed]`

`release-android.yml` ("Release Android") runs on the label `neo-android-release` in the
environment `android-release`, which holds the release key and its passwords as the secrets
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and
`ANDROID_KEY_PASSWORD`, and the certificate's SHA-256 as the variable `ANDROID_CERT_SHA256`. It
checks the server address and that `ANDROID_CERT_SHA256` is set before the build, decodes the key
into the run's temporary folder, builds the core's bindings with neither the token nor the signing
values, then the release APK without the token, with the signing values only in that Gradle step,
then `just android deploy`, which never builds, checks
the APK's certificate against `ANDROID_CERT_SHA256` with `apksigner` and publishes it through
`scripts/release.sh`; a last step deletes the key whatever happened. The version code is
`NEO_VERSION_CODE` (`YYDDDHHMM`, UTC). (P-30) `[proposed]`

- **Names.** A release is named by its date and time in the Ukrainian format, not by a number such
  as `v1.2`. (D-43) `[decided]` The workflow makes the tag itself when it starts,
  `<app>-DD.MM.YYYY-HH.MM` in Kyiv time, for example `android-21.12.2026-14.30`, shown as
  "Android 21.12.2026 14:30". The version inside the app is a number from the same moment that
  sorts by time. Nobody types a tag or a version, and none is stored in the repository. (P-16) `[proposed]`
- **Update feed.** One release with the fixed tag `update-feed` holds one file per app and
  platform: `android.json`, `desktop-windows-x86_64.json`, `desktop-darwin-aarch64.json`. A release
  workflow publishes its dated release, then replaces its own file there. (P-16) `[proposed]`
- **Desktop.** The desktop app updates itself. (D-37) `[decided]` It uses the Tauri updater, which
  checks on start, asks, downloads, verifies the updater signature, installs and restarts, and
  reads the file of its own platform. (P-16) `[proposed]`
- **Android.** The app updates itself the way the owner's NeO app does: it shows that an update
  exists, the owner presses "Update", and it installs. (D-38) `[decided]` As the author reads the
  NeO app: the app checks the feed when it is opened and every six hours in the background, checks
  the downloaded APK's SHA-256 against the feed, and hands it to the system installer, which keeps
  the app's data; the first install is by hand, from the release page. (P-16) `[proposed]`
- **Keys.** The desktop app stays unsigned for the operating system. (D-24) `[decided]` The macOS
  bundle carries an ad-hoc signature, the identity `-`: no certificate, no Apple account and no
  notarisation, which is within D-24. (D-67) `[decided]` The Tauri
  updater has a key of its own, and the APK is signed with one permanent key of NeO Gallery's own,
  because a phone refuses an update signed with another key; the workflow refuses an APK signed
  with any other. (P-16) `[proposed]`
- **Self-hosted runner.** The macOS release will run on one. (D-44) `[decided]` It is built: the
  owner's Mac, registered by `just runner-setup` into the git-ignored folder `github-runner/`, and
  online only while the owner runs `just runner-start`, until Ctrl+C; never a service. (D-47)
  `[decided]` It is named `neo-mac`, has no default label, and gets its GitHub tokens through
  `gh` as the owner's personal account. (P-21) `[proposed]` It has four labels:
  `neo-macos-release` for the macOS release (P-21) `[proposed]`, `neo-deploy` for the AWS
  workflows (P-24, P-25) `[proposed]`, `neo-validate` for Validate (P-25) `[proposed]` and
  `neo-android-release` for the Android release (P-30) `[proposed]`. The runner registered before
  the fourth label gets it once, by registering again or through the GitHub API.
  `just runner-start` clears the admin's AWS profile, the region and the stage that just loads
  from `.env`, and any AWS keys of the shell, so a job takes them from GitHub. (P-24) `[proposed]`
  It is registered to this repository alone. The hand-start rule does not
  make it safe in a public repository: a pull request from a fork can bring its own workflow file,
  and a run of that file could ask for the runner, so the runner must be closed to pull requests
  from forks. (P-17) `[proposed]` The settings of D-46 close it:
  only collaborators may open a pull request. (D-46) `[decided]` While it runs, it takes any queued
  job with its label, so the owner approves no run from an outside contributor's pull request. (D-47)
  `[decided]`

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
2. **The exact statements of the execution policy and the boundary**, found during the first
   deploys. The approach is decided (D-25); the access model is D-32 and P-12. Creating both
   stacks passed with the first list; deleting the server stack and a deploy that updates a stack
   are untried.
3. **HEVC video on clients that cannot play it.** For now it is offered as a download. Transcoding
   is not planned.

## Deferred

- **Thumbnail speed on the Windows 7 machine.** Deferred by the owner on 2026-12-19. Build as if
  there is no problem: no measurement, no off switch. Revisit when the web version runs on that machine.
- **Cloudflare R2 through an account.** Deferred by the owner on 2026-12-21: everything is built for
  AWS S3 first, and R2 through an account comes after S3 is complete. (D-34) `[decided]` Meanwhile
  R2 works through a direct connection, as any S3-compatible storage does. The server's key issuer
  is to be written behind one interface, so that a second issuer on Cloudflare's API can be added:
  the author's note, kept in D-34 without an id of its own. `[proposed]`
