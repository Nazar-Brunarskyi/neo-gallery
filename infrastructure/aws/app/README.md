# CDK app

A TypeScript CDK app in the pnpm workspace (package `neo-infrastructure`, versions pinned exactly).
It has one stack, `neo-<stage>-service`, with the skeleton of the account server:

- the Lambda `neo-<stage>-server` (runtime `provided.al2023`, arm64) from the zip that `just server build` makes;
- its function URL, public, with no AWS authentication;
- its log group `neo-<stage>-server`, a resource of its own with a retention of 30 days, so that CDK adds no helper function;
- its role `neo-<stage>-server`, with the permissions boundary `neo-<stage>-boundary` and the right to write its own logs.

The bootstrap has no lookup role, so a stack must not use a context lookup (`fromLookup`): a value it needs is passed in instead.

There is no database, sign-in or web hosting yet, and no storage stack: a storage bucket is created by hand (D-33).

The stack names no account and no region: they come from the environment when `cdk deploy` runs.
Its synthesizer uses the project's own bootstrap by name (the roles `neo-<stage>-cdk-deploy`,
`neo-<stage>-cdk-files` and `neo-<stage>-cdk-exec`, the asset bucket and the version parameter that
`permissions/deployer.yaml` creates), with the account, the region and the partition left as
CloudFormation placeholders. The names are in `lib/names.ts`, and they must match the template.

| File | What |
|---|---|
| `bin/app.ts` | reads `NEO_STAGE` (default `dev`) and `NEO_SERVER_ASSET` (default `target/lambda/neo-server` at the repository root); stops with one sentence when the stage is not a stage name or the folder has no `bootstrap` file |
| `lib/names.ts` | every name the stack uses, from the stage |
| `lib/service-stack.ts` | the stack |
| `test/` | tests of the synthesized template; `fixtures/server-asset/bootstrap` stands in for the Lambda zip |

| Command | What it does |
|---|---|
| `just aws lint` | `tsc --noEmit` |
| `just aws test` | the tests; they need no AWS credentials, `cargo lambda` or built server |
| `just aws build` | `cdk synth` into `cdk.out/` (not in git); needs the built server, `just server build` |

`just aws up` and `just aws down` run `cdk deploy --all` and `cdk destroy --all` in this folder.
