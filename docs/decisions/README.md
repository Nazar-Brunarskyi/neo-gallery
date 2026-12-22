# Decision log

Every decision of the project, in date order: D- for decided, P- for proposed. Each row links to the full entry; ids are never reused or renumbered, and P-08 and P-02 have no row because they became D-26 and D-63.

An entry has six parts (before, decision, agreed, done, changed, outcome); how to write one is in [docs/README.md](../README.md).

| ID | Decision | Status | Date | Recorded in |
|---|---|---|---|---|
| [D-01](platforms.md) | Platforms: macOS and Windows 10+ desktop, Android, web. No iOS. | decided | 2026-12-19 | decisions/platforms |
| [D-02](repository.md) | Monorepo on native workspaces plus `just`; no Nx, moon, Turborepo or Bazel. | decided | 2026-12-19 | decisions/repository |
| [D-03](platforms.md) | Desktop on Tauri (Rust + React). | decided | 2026-12-19 | decisions/platforms |
| [D-04](platforms.md) | No native Windows 7 build; Windows 7 is served by the web version. Tauri and stable Rust both dropped Windows 7. | decided | 2026-12-19 | decisions/platforms |
| [D-05](platforms.md) | Windows desktop is 64-bit only. | decided | 2026-12-19 | decisions/platforms |
| [D-06](../features/storages/decisions.md) | Apps talk to S3 directly. Two ways to connect a storage: direct, and through an account. | decided | 2026-12-19 | features/storages |
| [D-07](../features/storages/decisions.md) | Account keys last one hour and refresh automatically; sign-out removes the account's storages from the device. | decided | 2026-12-19 | features/storages |
| [D-08](core.md) | One Rust core for all clients: direct on desktop, UniFFI on Android, WebAssembly on the web. | decided | 2026-12-19 | decisions/core |
| [D-09](infrastructure.md) | The account server is one Rust backend on AWS Lambda, not on Vercel. | decided | 2026-12-19 | decisions/infrastructure |
| [D-10](infrastructure.md) | The Lambda is a zip built with `cargo lambda`, not a container. | decided | 2026-12-19 | decisions/infrastructure |
| [D-11](infrastructure.md) | Infrastructure as code with AWS CDK in TypeScript, deployable to any account. | decided | 2026-12-19 | decisions/infrastructure |
| [D-12](infrastructure.md) | Deploys use a permanent admin plus a temporary deployer: permissions up, deploy, permissions down. | superseded by D-32 | 2026-12-19 | decisions/infrastructure |
| [D-13](repository.md) | All scripts are sh with Linux-style commands. | decided | 2026-12-19 | decisions/repository |
| [D-14](repository.md) | One `dependencies` file lists required tools per system and kind of work. | decided | 2026-12-19 | decisions/repository |
| [D-15](infrastructure.md) | The web version is hosted on S3. | decided | 2026-12-19 | decisions/infrastructure |
| [D-16](../features/viewing/decisions.md) | Viewing a photo or video works on web, desktop and Android. | decided | 2026-12-19 | features/viewing |
| [D-17](../features/thumbnails/decisions.md) | The client that uploads a file creates its thumbnail, on every client including the web. | decided | 2026-12-19 | features/thumbnails |
| [D-18](../features/metadata/decisions.md) | Folder structure is the only metadata for now; albums, tags and search come later. | decided | 2026-12-19 | features/metadata |
| [D-19](repository.md) | Agent files live in `.agents/`; tool-specific folders only link to it. | decided | 2026-12-19 | decisions/repository |
| [P-01](platforms.md) | Android app in Kotlin + Jetpack Compose. | proposed | 2026-12-19 | decisions/platforms |
| [P-03](infrastructure.md) | Two CDK stacks: service, and storage per bucket. | proposed | 2026-12-19 | decisions/infrastructure |
| [P-04](infrastructure.md) | Service stack: Lambda, DynamoDB, Cognito, S3 + CloudFront. | proposed | 2026-12-19 | decisions/infrastructure |
| [P-05](core.md) | What the core contains, as listed under "The core". | proposed | 2026-12-19 | decisions/core |
| [P-06](../features/thumbnails/decisions.md) | Thumbnail and viewing-copy details: core for photos, platform frame for videos, platform decoding for HEIC, stored under `.neo/`. | proposed | 2026-12-19 | features/thumbnails |
| [P-07](../features/storages/decisions.md) | Web works through an account only; sign-out also clears the local cache. | proposed | 2026-12-19 | features/storages |
| [P-09](repository.md) | Git Bash provides sh on Windows. | proposed | 2026-12-19 | decisions/repository |
| [P-10](platforms.md) | Shared UI on Tailwind v3 with `eslint-plugin-compat`. | proposed | 2026-12-19 | decisions/platforms |
| [P-11](repository.md) | The `dependencies` file format: group, command, macOS package, Windows package. | proposed | 2026-12-19 | decisions/repository |
| [D-20](repository.md) | All documentation in the project is written in English. | decided | 2026-12-20 | decisions/repository |
| [D-21](../features/viewing/decisions.md) | A client that can read a photo format browsers cannot show (HEIC, RAW) uploads a JPEG viewing copy with it. | decided | 2026-12-20 | features/viewing |
| [D-22](../features/metadata/decisions.md) | Albums, tags and search will be stored as files under `.neo/` in the bucket, not on the server. | decided | 2026-12-20 | features/metadata |
| [D-23](platforms.md) | The desktop app supports macOS 15 and later. | decided | 2026-12-20 | decisions/platforms |
| [D-24](platforms.md) | No app signing for now: only the owner installs the apps. | decided | 2026-12-20 | decisions/platforms |
| [D-25](infrastructure.md) | The deployer's permissions are exact from the first deploy, with no wildcards. | decided | 2026-12-20 | decisions/infrastructure |
| [D-26](../features/android-sync/decisions.md) | Android sync is one-way, phone to storage; deleting on the phone keeps the file in the storage. (Was P-08.) | decided | 2026-12-20 | features/android-sync |
| [D-27](process.md) | Documentation lives in `docs/`: per feature a `feature.md` and a `decisions.md`, plus a log of every decision. The log moves there from the architecture file. | decided | 2026-12-20 | decisions/process |
| [D-28](process.md) | Work larger than a small change goes spec and design artifact, approval, plan, approval, implementation, on a `work/<topic>` branch. Superpowers runs it, and each task gets two reviews: the repository's and Superpowers' own. | decided | 2026-12-20 | decisions/process |
| [D-29](process.md) | Every commit passes the mechanical checks; review findings are fixed in a second commit after the reviewed one. An approved plan authorises its commits. | decided | 2026-12-20 | decisions/process |
| [D-30](process.md) | A Graphify knowledge graph is kept per clone, outside git, and refreshed by git hooks. | decided | 2026-12-20 | decisions/process |
| [D-31](process.md) | Specs, plans and the other files the Superpowers plugin writes are kept out of git and out of the history of `main`. | decided | 2026-12-20 | decisions/process |
| [D-32](infrastructure.md) | Deploys run in GitHub Actions as a permanent deployer user that the admin creates once; its rights are exact. Supersedes D-12. | decided | 2026-12-21 | decisions/infrastructure |
| [D-33](../features/storages/decisions.md) | A storage bucket is created by hand; the repository holds the permission files and a guide. | decided | 2026-12-21 | features/storages |
| [D-34](../features/storages/decisions.md) | Everything is built for AWS S3 first; Cloudflare R2 through an account comes after. | decided | 2026-12-21 | features/storages |
| [D-35](infrastructure.md) | The database is Aurora Serverless v2 PostgreSQL, not DynamoDB. | decided | 2026-12-21 | decisions/infrastructure |
| [D-36](repository.md) | The repository is public and its GitHub Releases carry the apps. | decided | 2026-12-21 | decisions/repository |
| [D-37](releases.md) | The desktop app is released through GitHub Releases and updates itself. | decided | 2026-12-21 | decisions/releases |
| [D-38](releases.md) | The Android app is released through GitHub Releases and updates itself in the app, as the owner's NeO app does. | decided | 2026-12-21 | decisions/releases |
| [D-39](repository.md) | The folder `infra/` is named `infrastructure/`. | decided | 2026-12-21 | decisions/repository |
| [D-40](repository.md) | Every GitHub Actions workflow is started by hand. | decided | 2026-12-21 | decisions/repository |
| [D-41](repository.md) | A workflow `validate`, started by hand on any branch, runs the tests and builds what a deploy builds. | decided | 2026-12-21 | decisions/repository |
| [D-42](releases.md) | Each app has its own version and its own release workflow. | decided | 2026-12-21 | decisions/releases |
| [D-43](releases.md) | A release is named by its date and time in the Ukrainian format. | decided | 2026-12-21 | decisions/releases |
| [D-44](releases.md) | The macOS desktop release will run on a self-hosted runner. | decided | 2026-12-21 | decisions/releases |
| [P-12](infrastructure.md) | The deployer hands work to the stage's own CDK roles from the project's bootstrap template; roles carry a permissions boundary; resources are named `neo-<stage>-`. | proposed | 2026-12-21 | decisions/infrastructure |
| [P-13](infrastructure.md) | The deployer's keys live in the GitHub environment `aws`, usable from `main` only. | proposed | 2026-12-21 | decisions/infrastructure |
| [P-14](infrastructure.md) | The first deploy is a skeleton: the Lambda with `GET /health` behind a public function URL; `just aws up` also runs from the owner's machine (in part superseded by D-48). | proposed | 2026-12-21 | decisions/infrastructure |
| [P-15](infrastructure.md) | The database pauses to zero and is private in a VPC; the Lambda reaches AWS STS over IPv6, with an STS endpoint as the fallback. | proposed | 2026-12-21 | decisions/infrastructure |
| [P-16](releases.md) | A release workflow makes its own tag in Kyiv time, the version in the app is a sortable number from the same moment, and all update files live in one release `update-feed`. | proposed | 2026-12-21 | decisions/releases |
| [P-17](repository.md) | A check fails when a workflow has a trigger other than a start by hand. | proposed | 2026-12-21 | decisions/repository |
| [D-46](repository.md) | Only collaborators may open a pull request, and a workflow run from an outside contributor's pull request waits for the owner's approval. | decided | 2026-12-21 | decisions/repository |
| [D-47](releases.md) | The self-hosted runner is built now on the owner's Mac, in the git-ignored folder `github-runner/`, and runs only in the foreground while the owner runs `just runner-start`. | decided | 2026-12-21 | decisions/releases |
| [P-21](releases.md) | The self-hosted runner is `neo-mac`, with the one label `neo-macos-release` and no default label, and gets its tokens through `gh` as the owner's personal account; its second and third labels, `neo-deploy` and `neo-validate`, are P-24 and P-25. | proposed | 2026-12-21 | decisions/releases |
| [D-48](infrastructure.md) | The deployer, the infrastructure and each app have their own commands; everything that runs as the deployer runs in GitHub Actions only. | decided | 2026-12-21 | decisions/infrastructure |
| [D-49](infrastructure.md) | The server is a CDK stack of its own, apart from the infrastructure stack. | decided | 2026-12-21 | decisions/infrastructure |
| [P-22](infrastructure.md) | The names, the workflows and the rules of the three levels: stacks `neo-<stage>-infra` and `neo-<stage>-server`, three workflows, `--exclusively`, a placeholder zip. | proposed | 2026-12-21 | decisions/infrastructure |
| [D-51](platforms.md) | One shared React UI reaches the core through one platform interface with a Tauri and a web implementation; each app picks its implementation in its entry file. | decided | 2026-12-21 | decisions/platforms |
| [D-52](platforms.md) | On desktop a local file reaches the core by its path, read by `src-tauri`; file bytes never cross the Tauri IPC. | decided | 2026-12-21 | decisions/platforms |
| [D-53](platforms.md) | The TypeScript types of the core's data are generated from Rust by one generator for both implementations, not written by hand. | decided | 2026-12-21 | decisions/platforms |
| [D-54](platforms.md) | On the web the core runs in the main thread and thumbnails are made in a Web Worker. | decided | 2026-12-21 | decisions/platforms |
| [D-55](infrastructure.md) | Deploy server runs on the self-hosted runner on the owner's Mac; Infrastructure up and down stay on GitHub's machines. (in part superseded by D-57) | decided | 2026-12-21 | decisions/infrastructure |
| [P-24](infrastructure.md) | Deploy server reaches the runner by the label `neo-deploy` and keeps its checkout; `just runner-start` clears the admin's profile, region and stage. | proposed | 2026-12-21 | decisions/infrastructure |
| [D-50](repository.md) | Tests of the account server sit in their own `<name>_test.rs` file beside the code; each feature is a module or folder of its own. | decided | 2026-12-21 | decisions/repository |
| [P-23](repository.md) | A test file is a `#[cfg(test)] #[path]` child module; every feature exposes `router()`; a feature folder's root is `mod.rs`; shared test helpers are in `src/testing.rs`; the rule covers `apps/server` only. | proposed | 2026-12-21 | decisions/repository |
| [D-56](platforms.md) | The web passes the core's data to JavaScript in the same JSON form as Tauri: `null` for a missing value, plain objects for maps, `number` for 64-bit integers, string map keys. | decided | 2026-12-21 | decisions/platforms |
| [D-57](infrastructure.md) | Every workflow runs on the self-hosted runner on the owner's Mac; this supersedes the part of D-55 that kept Infrastructure up and down on GitHub's machines. | decided | 2026-12-21 | decisions/infrastructure |
| [P-25](infrastructure.md) | The AWS workflows ask for the runner label `neo-deploy` and Validate for `neo-validate`; each checks the Mac's tools instead of installing them. | proposed | 2026-12-21 | decisions/infrastructure |
| [D-45](repository.md) | The rules for React and for the organisation of files are taken from another project of the owner: views and holders, `IProps`, one component or function per folder, placement by use. | decided | 2026-12-21 | decisions/repository |
| [P-18](repository.md) | The React code style is two rule files, changed only where the projects differ, for `packages/`, `apps/web` and `apps/desktop/src`. | proposed | 2026-12-21 | decisions/repository |
| [P-19](repository.md) | The code style is enforced by review until the first React project is generated; generating it wires the lint rules. | proposed | 2026-12-21 | decisions/repository |
| [P-20](repository.md) | `packages/shared` is created when the first thing two projects use and none owns appears. | proposed | 2026-12-21 | decisions/repository |
| [D-58](repository.md) | Every function is an arrow function assigned to a `const`, components, hooks and helpers included; a component is never typed with `React.FC`. | decided | 2026-12-21 | decisions/repository |
| [D-59](platforms.md) | The first apps are skeletons, web, macOS desktop and Android, with one button that asks the server for a random number from 1 to 100. | decided | 2026-12-21 | decisions/platforms |
| [D-60](platforms.md) | The React UI uses shadcn. | decided | 2026-12-21 | decisions/platforms |
| [D-61](releases.md) | The web deploy and the macOS and Android releases run on the self-hosted runner, like every other workflow; this reverses the GitHub runner P-16 gave the Android release. | decided | 2026-12-21 | decisions/releases |
| [D-62](infrastructure.md) | The web version is a third CDK stack, `neo-<stage>-web`, deployed by `just web deploy` through the stage's CDK roles; the deployer gets no new role. | decided | 2026-12-21 | decisions/infrastructure |
| [D-63](infrastructure.md) | Web version built with Vite; CloudFront in front of the S3 hosting for HTTPS, at CloudFront's own address. (Was P-02.) | decided | 2026-12-21 | decisions/infrastructure |
| [D-64](platforms.md) | The apps are identified as `com.neogallery.app` on Android and `com.neogallery.desktop` on macOS. | decided | 2026-12-21 | decisions/platforms |
| [D-65](releases.md) | The skeletons' releases only publish; self-update is the next project, the feature `updates`. | decided | 2026-12-21 | decisions/releases |
| [D-66](infrastructure.md) | CloudFront's rights cover every distribution of the account, a recorded exception to D-25, narrowed by a stage tag where AWS allows it. | decided | 2026-12-21 | decisions/infrastructure |
| [D-67](platforms.md) | The macOS bundle carries an ad-hoc signature, with no certificate and no notarisation, within D-24. | decided | 2026-12-21 | decisions/platforms |
| [P-26](core.md) | The server is reached through the core, by a network trait each wrapper implements with an HTTP client; the core's error has three kinds; the TypeScript types are generated with `ts-rs`. | proposed | 2026-12-21 | decisions/core |
| [P-27](platforms.md) | A client learns the server's address and its build moment at build time, from `NEO_SERVER_URL`; the server sets the cross-origin header itself. | proposed | 2026-12-21 | decisions/platforms |
| [P-28](repository.md) | The React toolchain: shadcn in its Tailwind v3 form in `packages/ui/src/shadcn/`, exempt from the code style; the lint rules wired with the project's own ESLint plugin; packages `@neo/ui` and `@neo/platform`. | proposed | 2026-12-21 | decisions/repository |
| [P-29](platforms.md) | The Android app is Compose with Material 3 and a `ViewModel`, with no dependency-injection and no HTTP library, from Android 8.0, for `arm64-v8a` and `x86_64`. | proposed | 2026-12-21 | decisions/platforms |
| [P-30](releases.md) | How a release is made: the version numbers in UTC, the environment `release`, the label `neo-android-release`, `gh` with the workflow's token, Apple silicon only. | proposed | 2026-12-21 | decisions/releases |
| [P-31](infrastructure.md) | The server's secret is one Secrets Manager secret per stage, `neo-<stage>-server`, in the deployer template, created empty; only the server reads it, and the Lambda gets its name as `NEO_SERVER_SECRET`. | proposed | 2026-12-22 | decisions/infrastructure |
