# CDK app

A TypeScript CDK app in the pnpm workspace (package `neo-infrastructure`, versions pinned exactly).
It has two stacks, with the skeleton of the account server split between them:

- `neo-<stage>-infra`, deployed by `just aws up`: the server's role `neo-<stage>-server`, with the permissions boundary `neo-<stage>-boundary` and the right to write its own logs, and its log group `neo-<stage>-server`, a resource of its own with a retention of 30 days, so that CDK adds no helper function;
- `neo-<stage>-server`, deployed by `just server deploy`: the Lambda `neo-<stage>-server` (runtime `provided.al2023`, arm64) from the zip that `just server build` makes, and its function URL, public, with no AWS authentication.

The server stack finds the role and the log group by their fixed names, with no CloudFormation export, and every deploy is `cdk deploy --exclusively` of one stack, so a deploy of one never changes the other. The server stack holds no role and no log group.

The bootstrap has no lookup role, so a stack must not use a context lookup (`fromLookup`): a value it needs is passed in instead.

There is no database, sign-in or web hosting yet, and no storage stack: a storage bucket is created by hand (D-33).

The stack names no account and no region: they come from the environment when `cdk deploy` runs.
Its synthesizer uses the project's own bootstrap by name (the roles `neo-<stage>-cdk-deploy`,
`neo-<stage>-cdk-files` and `neo-<stage>-cdk-exec`, the asset bucket and the version parameter that
`permissions/deployer.yaml` creates), with the account, the region and the partition left as
CloudFormation placeholders. The names are in `lib/names.ts`, and they must match the template.

| File | What |
|---|---|
| `bin/app.ts` | reads `NEO_STAGE` (default `dev`) and `NEO_SERVER_ASSET` (default `target/lambda/neo-server` at the repository root); stops with one sentence when the stage is not a stage name; when the folder has no `bootstrap` file, the server stack gets `placeholder-server/` instead |
| `lib/names.ts` | every name the stacks use, from the stage |
| `lib/infra-stack.ts` | the infrastructure stack |
| `lib/server-stack.ts` | the server stack |
| `lib/server-asset.ts` | chooses the built zip folder or the placeholder |
| `placeholder-server/` | stands in for the Lambda zip so that `up`, `down`, `synth` and the tests need no Rust build; it is never deployed, because `up` and `down` never deploy the server stack and `just server deploy` builds the zip first |
| `test/` | tests of the synthesized templates |

| Command | What it does |
|---|---|
| `just aws lint` | `tsc --noEmit` |
| `just aws test` | the tests; they need no AWS credentials, `cargo lambda` or built server |
| `just aws build` | `cdk synth` of both stacks into `cdk.out/` (not in git); uses the built server zip when there is one, else the placeholder |

`just aws up` deploys the infrastructure stack, `just aws down` destroys the server stack and then the infrastructure stack, and `just server deploy` deploys the server stack; each runs `cdk` in this folder, only in GitHub Actions and only with the deployer's keys.
