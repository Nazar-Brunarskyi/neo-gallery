# Decision log

Every decision of the project, in date order: D- for decided, P- for proposed. Each row links to the full entry; ids are never reused or renumbered, and P-08 has no row because it became D-26.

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
| [D-12](infrastructure.md) | Deploys use a permanent admin plus a temporary deployer: permissions up, deploy, permissions down. | decided | 2026-12-19 | decisions/infrastructure |
| [D-13](repository.md) | All scripts are sh with Linux-style commands. | decided | 2026-12-19 | decisions/repository |
| [D-14](repository.md) | One `dependencies` file lists required tools per system and kind of work. | decided | 2026-12-19 | decisions/repository |
| [D-15](infrastructure.md) | The web version is hosted on S3. | decided | 2026-12-19 | decisions/infrastructure |
| [D-16](../features/viewing/decisions.md) | Viewing a photo or video works on web, desktop and Android. | decided | 2026-12-19 | features/viewing |
| [D-17](../features/thumbnails/decisions.md) | The client that uploads a file creates its thumbnail, on every client including the web. | decided | 2026-12-19 | features/thumbnails |
| [D-18](../features/metadata/decisions.md) | Folder structure is the only metadata for now; albums, tags and search come later. | decided | 2026-12-19 | features/metadata |
| [D-19](repository.md) | Agent files live in `.agents/`; tool-specific folders only link to it. | decided | 2026-12-19 | decisions/repository |
| [P-01](platforms.md) | Android app in Kotlin + Jetpack Compose. | proposed | 2026-12-19 | decisions/platforms |
| [P-02](infrastructure.md) | Web version built with Vite; CloudFront in front of the S3 hosting for HTTPS. | proposed | 2026-12-19 | decisions/infrastructure |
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
| [D-45](repository.md) | The rules for React and for the organisation of files are taken from another project of the owner: views and holders, `IProps`, one component or function per folder, placement by use. | decided | 2026-12-21 | decisions/repository |
| [P-18](repository.md) | The React code style is two rule files, changed only where the projects differ, for `packages/`, `apps/web` and `apps/desktop/src`. | proposed | 2026-12-21 | decisions/repository |
| [P-19](repository.md) | The code style is enforced by review until the first React project is generated; generating it wires the lint rules. | proposed | 2026-12-21 | decisions/repository |
| [P-20](repository.md) | `packages/shared` is created when the first thing two projects use and none owns appears. | proposed | 2026-12-21 | decisions/repository |
| [D-46](repository.md) | Every function is an arrow function assigned to a `const`, components, hooks and helpers included; a component is never typed with `React.FC`. | decided | 2026-12-21 | decisions/repository |
