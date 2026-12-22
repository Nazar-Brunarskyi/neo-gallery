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
| `AWS_ACCESS_KEY_ID` | secret | printed once by `just aws deployer-create` |
| `AWS_SECRET_ACCESS_KEY` | secret | printed once by `just aws deployer-create` |
| `AWS_ACCOUNT_ID` | secret, optional | the 12-digit account id, so that GitHub hides it in the public log of a run; `just aws whoami` shows it, the number in the ARN |
| `AWS_REGION` | variable | the region, the same as in `.env` |
| `NEO_STAGE` | variable, optional | the stage `deployer-create` was run with; `dev` when left out |

`NEO_SERVER_URL` is a repository variable, set at Settings, Secrets and variables, Actions, Variables, not in the environment `aws`. Set it after Deploy server has run: its value is the output `ServerUrl` of that run, an address starting with `https://`. Deploy web refuses to build without it.

Set the branch rule before pasting the keys: until it is set, a run started from any branch can read them.

`Validate` uses none of these. All five workflows are started by hand in Actions.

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

There are three levels. The admin's machine runs only the deployer's commands; the infrastructure
and the server are deployed as the deployer, in GitHub Actions only.

Once per account and stage, the admin, on their machine:

```sh
just aws login              # the browser opens, the admin signs in
just aws deployer-create    # the user, the CDK bootstrap and the policies; prints one access key once
```

The order of the first deploy is: `deployer-create`, then Infrastructure up, then Deploy server, then
set `NEO_SERVER_URL`, then Deploy web.

The owner pastes the key's id and secret into GitHub: Settings, Environments, `aws`. They are shown
once and stored nowhere. If the first `deployer-create` fails, run `just aws deployer-delete`, then
`just aws deployer-create` again. Every workflow runs on the self-hosted runner on the owner's Mac
(D-57), so the owner starts `just runner-start` and keeps it running. Then, in GitHub, Actions, each started
by hand on `main`:

| Workflow | Runs | What it does |
|---|---|---|
| Infrastructure up | `just aws up` | deploys `neo-<stage>-infra`: the server's role and log group, and the web version's hosting (bucket, CloudFront, the helper's role and log group) |
| Deploy server | `just server deploy` | builds the Lambda zip and deploys `neo-<stage>-server`: the Lambda and its address; run again after every change to the server |
| Deploy web | `just web deploy` | checks `NEO_SERVER_URL`, builds the site without the keys (`just build-web`), then deploys `neo-<stage>-web` with the built site; needs Infrastructure up and `NEO_SERVER_URL`; run again after every change to the web version |
| Infrastructure down | `just aws down` | asks for the stage name and stops unless it matches; deletes the web stack, then the server stack, then the infrastructure stack |

The four share one concurrency group, `aws`, so two runs against AWS never overlap. The same group
is why a second queued run is lost: GitHub keeps one pending run per group and replaces it with a
newer one, so start the next workflow only when the last has finished.
`up`, `down`, `just server deploy` and `just web deploy` stop at once when the deployer's keys are not set or a profile
is, so they do not run on the admin's machine.

When a deploy fails for a missing right, add that action on that resource to
`permissions/deployer.yaml`, run `just aws deployer-create` on the admin's machine, then start the
workflow again.

| Command (the admin's machine) | What it does |
|---|---|
| `just aws deployer-rotate` | a new key, printed once; the old one is deleted after you answer `yes`. Run again with two keys, it creates nothing and deletes the older one on `yes`, or the newer one on `lost` (never saved) |
| `just aws deployer-delete` | removes the user, its keys, the bootstrap, the policies and the server's secret with its values; asks first, and refuses while `neo-<stage>-web`, `neo-<stage>-server` or `neo-<stage>-infra` exists: run "Infrastructure down" first |

To remove a stage: "Infrastructure down", then `just aws deployer-delete`.

The web version is the third stack, `neo-<stage>-web` (D-62). Its hosting is in the
infrastructure stack, which `Infrastructure up` deploys: a private bucket behind CloudFront, whose
address is the stack's output `WebUrl`. Its script, `scripts/deploy-web.sh`, deploys the built site
from `apps/web/dist` and refuses without the deployer's keys, with a profile, or when
`NEO_SERVER_URL` does not start with `https://`. The recipe `just web deploy` and the workflow
"Deploy web" call it; they are built and have not run.

The apps' releases touch no AWS account: `just desktop deploy macos` and `just android deploy`
publish a GitHub Release, from the workflows "Release desktop macOS" and "Release Android" (see
`apps/desktop/README.md` and `apps/android/README.md`). `just desktop deploy windows` is not built
yet.

## The server's secret

Each stage has one Secrets Manager secret, `neo-<stage>-server`, for the server's own secrets
later (sign-in, keys). `permissions/deployer.yaml` creates it with the value `{}`, so it lives as
long as the deployer: values entered in AWS outlive "Infrastructure down" and "Infrastructure up".
The server's role may read it (`secretsmanager:GetSecretValue`, nothing else), and the Lambda gets
its name, never a value, as the environment variable `NEO_SERVER_SECRET`. Nothing reads it yet, and
no recipe writes values: that comes with the first real secret.

Values never go into git, `.env`, the template or a GitHub variable. Never change `SecretString`
in the template: CloudFormation would replace the values entered in AWS. `just aws
deployer-delete` deletes the secret and its values at once, with no recovery window
(CloudFormation deletes it with `ForceDeleteWithoutRecovery`), so its name is free for the next
`deployer-create`. `NEO_SERVER_URL` is not a secret: it stays a GitHub variable, since it is
public and the builds read it.

## What is here

| Folder | What |
|---|---|
| `permissions/` | `deployer.yaml`: the deployer user, the stage's cut-down CDK bootstrap (three roles, the asset bucket, the version parameter), the execution policy, the permissions boundary and the server's secret; CloudFront's statements are the one recorded exception to exact names (D-66) |
| `scripts/` | the sh scripts that `just aws ...` calls |
| `app/` | the CDK app: the infrastructure stack, the server stack and the web stack, `just aws lint`, `test` and `build` (`cdk synth`) |

## Not done yet

- `Infrastructure up`, `Validate` and `Deploy server` have passed on the owner's Mac (D-57), and the server of stage `dev` answers `GET /health`. `Infrastructure down` has run once, on GitHub's machines, when only the infrastructure stack existed: it has not run on the owner's Mac, and it has never deleted a server stack.
- `Deploy server` has run once and created the server stack; a run that updates it is untried.
- No run of `just aws deployer-delete` against the account is recorded.
- The deployer of stage `dev` exists, and the infrastructure and server stacks were created with the rights in the template as they were then. The execution policy is still a first list, which the untried steps above may complete.
- The server's secret is in the template and has never been created: the deployer of stage `dev` was made before it, so `just aws deployer-create` runs again before the next "Infrastructure up": it creates the secret and lets the boundary allow the server role's new right.
- The web hosting and the web stack have never been deployed, and "Deploy web" has never run. Their rights in `permissions/deployer.yaml` are a first list, read from the synthesized templates and not yet tried; the deployer of stage `dev` does not have them until `just aws deployer-create` runs again.
