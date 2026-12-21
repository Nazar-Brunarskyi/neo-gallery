# CDK app

A TypeScript CDK app in the pnpm workspace (package `neo-infrastructure`, versions pinned exactly).
It has three stacks: the infrastructure, the account server's skeleton and the web version.

- `neo-<stage>-infra`, deployed by `just aws up`: the server's role `neo-<stage>-server`, with the permissions boundary `neo-<stage>-boundary` and the right to write its own logs, and its log group `neo-<stage>-server`, a resource of its own with a retention of 30 days, so that CDK adds no helper function; and the web version's hosting (D-62, D-63): the bucket `neo-<stage>-web-<account>-<region>` (private, all public access blocked, TLS only, S3-managed encryption, removed with the stack), a CloudFront distribution over it with origin access control (`index.html` at the root, HTTPS only, the cheapest price class, tagged `neo-stage` with the stage), the role `neo-<stage>-web-deploy` of the helper that copies the site in (with the boundary; it reads the site's zip from the asset bucket, and lists, reads, writes and deletes in the hosting bucket) and its log group of the same name, and the output `WebUrl`, the site's address;
- `neo-<stage>-server`, deployed by `just server deploy`: the Lambda `neo-<stage>-server` (runtime `provided.al2023`, arm64) from the zip that `just server build` makes, and its function URL, public, with no AWS authentication;
- `neo-<stage>-web`, deployed by `scripts/deploy-web.sh`: one bucket deployment of the built site into the hosting bucket, every file with `Cache-Control: no-cache`, removing files that are no longer in the site, and emptying the bucket when the stack is deleted. CDK's helper function is named `neo-<stage>-web-deploy`, like its role and log group, so that the execution policy names it exactly.

The server stack and the web stack find the role, the log group and the bucket by their fixed names, with no CloudFormation export, and every deploy is `cdk deploy --exclusively` of one stack, so a deploy of one never changes another. Neither holds a role or a log group.

The bootstrap has no lookup role, so a stack must not use a context lookup (`fromLookup`): a value it needs is passed in instead.

There is no database or sign-in yet, and no storage stack: a storage bucket is created by hand (D-33).

The stack names no account and no region: they come from the environment when `cdk deploy` runs.
Its synthesizer uses the project's own bootstrap by name (the roles `neo-<stage>-cdk-deploy`,
`neo-<stage>-cdk-files` and `neo-<stage>-cdk-exec`, the asset bucket and the version parameter that
`permissions/deployer.yaml` creates), with the account, the region and the partition left as
CloudFormation placeholders. The names are in `lib/names.ts`, and they must match the template.

| File | What |
|---|---|
| `bin/app.ts` | reads `NEO_STAGE` (default `dev`), `NEO_SERVER_ASSET` (default `target/lambda/neo-server` at the repository root) and `NEO_WEB_ASSET` (default `apps/web/dist`); stops with one sentence when the stage is not a stage name; when the server folder has no `bootstrap` file, the server stack gets `placeholder-server/` instead, and when the site folder has no `index.html`, the web stack gets `placeholder-web/` |
| `lib/names.ts` | every name the stacks use, from the stage |
| `lib/infra-stack.ts` | the infrastructure stack |
| `lib/server-stack.ts` | the server stack |
| `lib/server-asset.ts` | chooses the built zip folder or the placeholder |
| `lib/web-stack.ts` | the web stack |
| `lib/web-asset.ts` | chooses the built site or the placeholder |
| `placeholder-server/` | stands in for the Lambda zip so that `up`, `down`, `synth` and the tests need no Rust build; it is never deployed, because `up` and `down` never deploy the server stack and `just server deploy` builds the zip first |
| `placeholder-web/` | a page that says the web version has not been built yet; it stands in for the site so that `up`, `down`, `synth` and the tests need no web build |
| `test/` | tests of the synthesized templates, made with the feature flags of `cdk.json` (`test/cdk-context.ts`), as `cdk synth` makes them |

| Command | What it does |
|---|---|
| `just aws lint` | `tsc --noEmit` |
| `just aws test` | the tests; they need no AWS credentials, `cargo lambda`, built server or built site |
| `just aws build` | `cdk synth` of the three stacks into `cdk.out/` (not in git); uses the built server zip and the built site when they exist, else the placeholders |

`just aws up` deploys the infrastructure stack, `just aws down` destroys the web stack, then the server stack, then the infrastructure stack, `just server deploy` deploys the server stack, and `scripts/deploy-web.sh` deploys the web stack; each runs `cdk` in this folder, only in GitHub Actions and only with the deployer's keys.
