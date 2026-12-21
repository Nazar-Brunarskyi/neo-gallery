# AWS infrastructure

## Setup

Copy `.env.example` from the repo root to `.env` and fill in:

- `AWS_PROFILE`: the AWS CLI profile of the account admin;
- `AWS_REGION`: the region;
- `NEO_STAGE`: the name of the deployment, `dev` by default; 1 to 20 characters from `a-z`, `0-9` and `-`.

In GitHub Actions the environment `aws` gives the deployer's keys, `AWS_ACCESS_KEY_ID` and
`AWS_SECRET_ACCESS_KEY`, as secrets, and `AWS_REGION` and `NEO_STAGE` as variables. With a key in
the environment the scripts need no profile.

## What the owner sets in GitHub

Settings, Environments, `aws`, once per repository:

| Setting | Kind | Value |
|---|---|---|
| Deployment branches | environment rule | only `main` |
| `AWS_ACCESS_KEY_ID` | secret | printed once by `just aws deployer-up` |
| `AWS_SECRET_ACCESS_KEY` | secret | printed once by `just aws deployer-up` |
| `AWS_ACCOUNT_ID` | secret, optional | the 12-digit account id, so that GitHub hides it in the public log of a run; `just aws whoami` shows it, the number in the ARN |
| `AWS_REGION` | variable | the region, the same as in `.env` |
| `NEO_STAGE` | variable, optional | the stage `deployer-up` was run with; `dev` when left out |

Set the branch rule before pasting the keys: until it is set, a run started from any branch can read them.

`Validate` uses none of these. Both workflows are started by hand in Actions.

The logs of a run in a public repository are public, and GitHub hides only the values of secrets in
them. A deploy prints the account id in stack ARNs and in every "not authorized" error, so set
`AWS_ACCOUNT_ID` too; nothing reads it, and the deploy works the same without it.

Two repository settings, set once (D-46): Settings, General, Pull requests, "Collaborators only",
and Settings, Actions, General, "Approval for running fork pull request workflows from
contributors", "Require approval for all external contributors". For a pull request from a fork,
GitHub runs the workflow files of the pull request itself, not the ones on `main`, so the
hand-start rule of this repository cannot stop that run; with the first setting no one outside can
open such a pull request, and with the second its run would wait for the owner's approval.

## Deployment order

Once per account and stage, the admin:

```sh
just aws login              # the browser opens, the admin signs in
just aws deployer-up        # the user, the CDK bootstrap and the policies; prints one access key once
```

The owner pastes the key's id and secret into GitHub: Settings, Environments, `aws`. They are shown
once and stored nowhere. If the first `deployer-up` fails, run `just aws deployer-down`, then
`just aws deployer-up` again. Every deploy after that is the Deploy workflow, started by hand, or
`just server build` then `just aws up` from the owner's machine: the stack is made from the build in
`target/lambda/neo-server`, and without a fresh one `up` deploys whatever older build is there.

When a deploy fails for a missing right, add that action on that resource to
`permissions/deployer.yaml`, run `just aws deployer-up`, then `just aws up` again.

| Command | What it does |
|---|---|
| `just aws deployer-rotate` | a new key, printed once; the old one is deleted after you answer `yes`. Run again with two keys, it creates nothing and deletes the older one on `yes`, or the newer one on `lost` (never saved) |
| `just aws down` | destroys the stacks of the stage; asks first. Run `just server build` first: the stack is made from that build's folder, and without it the CDK app stops |
| `just aws deployer-down` | removes the user, its keys, the bootstrap and the policies; asks first, and refuses while the service stack exists |

## What is here

| Folder | What |
|---|---|
| `permissions/` | `deployer.yaml`: the deployer user, the stage's cut-down CDK bootstrap (three roles, the asset bucket, the version parameter), the execution policy and the permissions boundary |
| `scripts/` | the sh scripts that `just aws ...` calls |
| `app/` | the CDK app: the service stack, `just aws lint`, `test` and `build` (`cdk synth`) |

## Not done yet

- The workflows `Validate` and `Deploy` (`.github/workflows/`) exist, but neither has run yet.
- The scripts and the template pass a syntax check and the tests in `scripts/tests/`, but have never run against a real account. The execution policy is a first list that the first deploys will complete.
