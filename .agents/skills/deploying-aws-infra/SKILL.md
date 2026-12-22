---
name: deploying-aws-infra
description: Use when deploying or destroying NeO Gallery AWS infrastructure, when changing what the deployer user or the stage's CDK roles may do, when a deploy fails with an access or permission error, or when asked to run any aws or cdk command against a real account.
---

# Deploying AWS infrastructure

The constraints are in [.agents/rules/infra.md](../../rules/infra.md). This skill is the procedure.

Each stage has a permanent deployer user, `neo-<stage>-deployer`, that can do nothing but hand
work to the stage's own CDK roles. One CloudFormation template,
`infrastructure/aws/permissions/deployer.yaml`, holds the user, the cut-down CDK bootstrap (the
deploy role, the file-upload role, the role CloudFormation works as, the asset bucket, the version
parameter), the execution policy, the permissions boundary and the server's secret (P-31). The
admin applies it once; after that, deploys run in GitHub Actions with the deployer's key.

There are three levels (D-48): the deployer's commands on the admin's machine; the infrastructure
stack `neo-<stage>-infra`, which `up` and `down` handle; and the app stacks, the server stack
`neo-<stage>-server`, which `server deploy` handles, and the web stack `neo-<stage>-web` (D-62),
which `infrastructure/aws/scripts/deploy-web.sh` deploys. The last two levels run as the deployer,
in GitHub Actions only. The infrastructure stack holds the web version's hosting: the bucket, the
CloudFront distribution, and the role and log group of the helper that copies the site in.

## Before anything

Run these commands, and start these workflows, only when the owner asked for it in this
conversation. They change a real AWS account. Writing and checking infrastructure code needs no
permission.

## Commands

| Command | Who acts | Where | What it does |
|---|---|---|---|
| `just aws login` | admin | machine | signs in through the browser |
| `just aws whoami` | anyone | machine | shows the identity the scripts would use |
| `just aws deployer-create` | admin | machine | applies the template; if the user has no key, creates one and prints it once |
| `just aws deployer-rotate` | admin | machine | creates a new key, prints it once, deletes the old one after the owner answers `yes`; with two keys, creates nothing and deletes the older one on `yes` or the newer one on `lost` |
| `just aws deployer-delete` | admin, asks first | machine | refuses while `neo-<stage>-web`, `neo-<stage>-server` or `neo-<stage>-infra` exists and says to run "Infrastructure down"; otherwise deletes the keys, empties the asset bucket and removes the stack, the server's secret and its values with it |
| `just aws up` | the deployer | Actions: "Infrastructure up", on the owner's Mac (runner label `neo-deploy`) | `cdk deploy --exclusively` of the infrastructure stack |
| `just aws down` | the deployer | Actions: "Infrastructure down", on the owner's Mac (runner label `neo-deploy`) | `cdk destroy` of the web stack, then the server stack, then the infrastructure stack, and stops at the first failure; a stack that is not deployed counts as destroyed |
| `just server deploy` | the deployer | Actions: "Deploy server", on the owner's Mac (runner label `neo-deploy`) | `just server build`, then `cdk deploy --exclusively` of the server stack |
| `just web deploy` | the deployer | Actions: "Deploy web", on the owner's Mac (runner label `neo-deploy`) | `cdk deploy --exclusively` of the web stack, with the site already built by `just build-web`; it never builds; needs `NEO_SERVER_URL` (`https://`) |

`up`, `down`, `server deploy` and `web deploy` stop before any AWS call when the deployer's keys are not set or a
profile is, and say that they run in GitHub Actions. They are not run on the admin's machine.

The web stack's script, `deploy-web.sh`, is built and refuses like `server deploy`, and also when
`NEO_SERVER_URL` does not start with `https://`; its recipe `just web deploy` and its workflow "Deploy web" are
built, and have not run. Recorded for later, not built: `just desktop deploy macos`, `just desktop deploy
windows`, `just android deploy` (stage 3).

## The flow

Once per AWS account and stage, on the admin's machine:

```
just aws login            the browser opens, the owner signs in
just aws deployer-create  creates the user and the policies, bootstraps CDK, prints one access key:
                          its id and its secret
                          the owner pastes both into GitHub: Settings, Environments, aws
```

Then the owner starts `just runner-start` on the Mac and keeps it running: every workflow runs on
that runner (D-57). An agent does not start it: it is in "Ask the owner first" of `AGENTS.md`. Then in GitHub, Actions, each started by hand on `main`:

```
Infrastructure up         the role and the logs of the server
Deploy server             the Lambda and its address; again after every change to the server
Deploy web                the site; set the repository variable NEO_SERVER_URL to the server's address first
Infrastructure down       type the stage name: everything of the stage is deleted
```

The four share the concurrency group `aws`, which keeps only one pending run: GitHub replaces it
with a newer one, so start the next workflow only when the last has finished.

## When a deploy fails for a missing permission

The agent starts the workflow with `gh workflow run` and reads its log with `gh run view`, each run
with the owner's say-so. `gh` must be signed in to the owner's personal GitHub account, which owns
the repository (for example `GH_TOKEN=$(gh auth token --user <personal account>)`), and `gh` is
listed in the `runner` group of `dependencies`.

```
edit the template in infrastructure/aws/permissions/   add that action on that resource
just aws deployer-create                                updates the policy, prints nothing new
start the workflow again                                gh workflow run, with the owner's say-so
```

1. Read the error for the exact action and resource.
2. Add that action, scoped to that resource, to `infrastructure/aws/permissions/deployer.yaml`:
   to the execution policy when CloudFormation lacked it, to the deploy role or the file-upload
   role when the CLI did. An action AWS cannot scope sits alone in its statement under a comment
   that starts `# no resource scope:`.
3. `just test-scripts`: the template test refuses any wildcard action.
4. Record the change with the skill `recording-architecture-decisions`.
5. With the owner's say-so, the admin runs `just aws deployer-create`, then the workflow starts
   again. The template is applied from the admin's machine, so a missing right needs no commit
   before the next run; a change to the CDK app does.

## When a key leaks or is old

`just aws deployer-rotate`. Paste the new key into GitHub before answering `yes`. Answering
anything else keeps both keys. To finish later, run `just aws deployer-rotate` again: with two keys
it creates nothing, names the older and the newer key, and asks. `yes` (the newer key is in GitHub)
deletes the older key; `lost` (the newer key was never saved) deletes the newer key, so that the
next run can create one again. Never delete a key with a raw `aws` command.

If the AWS CLI history is on (`cli_history = enabled`), `deployer-create` and `deployer-rotate` refuse
to create a key, because the history file would store the secret. Turn it off first.

## When the first `deployer-create` fails

Run `just aws deployer-delete`, then `just aws deployer-create` again. `deployer-delete` also
clears a half-made stack that has no user or no asset bucket.

## Removing a stage

Start "Infrastructure down" and type the stage name, then run `just aws deployer-delete` on the
admin's machine. `down` reads the CDK app, which uses a placeholder for the Lambda zip and for the
site, so it needs no server build and no web build. `deployer-delete` refuses while any of the
three stacks exists.

## Never

- Run `cdk deploy` or `cdk destroy` past the stage's CDK roles, for example with `--role-arn` or
  with a plain `cdk bootstrap`, to get past an error.
- Write a key to a file, a stack output, a log or git, or create one in the template.
- Add a wildcard action, or widen a resource past the stage's `neo-<stage>-` names, to make a deploy pass.
- Put an account id or a region in code. They come from `.env`, or in Actions from the environment `aws`.
- Commit `.env`.
