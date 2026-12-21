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
parameter), the execution policy and the permissions boundary. The admin applies it once; after
that, deploys run in GitHub Actions with the deployer's key.

## Before anything

Run these commands only when the owner asked for it in this conversation. They change a real AWS
account. Writing and checking infrastructure code needs no permission.

## Commands

| Command | Who acts | What it does |
|---|---|---|
| `just aws login` | admin | signs in through the browser |
| `just aws whoami` | anyone | shows the identity the scripts would use |
| `just aws deployer-up` | admin | applies the template; if the user has no key, creates one and prints it once |
| `just aws deployer-rotate` | admin | creates a new key, prints it once, deletes the old one after the owner answers `yes`; with two keys, creates nothing and deletes the older one on `yes` or the newer one on `lost` |
| `just aws deployer-down` | admin, asks first | refuses while the service stack exists; otherwise deletes the keys, empties the asset bucket and removes the stack |
| `just aws up` | the deployer in Actions, or the admin locally | `cdk deploy --all`; extra arguments go to `cdk` |
| `just aws down` | admin, asks first | `cdk destroy --all` |

## The flow

Once per AWS account and stage:

```
just aws login          the browser opens, the owner signs in
just aws deployer-up    creates the user and the policies, bootstraps CDK, prints one access key:
                        its id and its secret
                        the owner pastes both into GitHub: Settings, Environments, aws
```

Every deploy after that:

```
GitHub, Actions, Deploy, Run workflow
```

## Steps for a deploy from this machine

1. `just aws whoami`. Tell the owner which account and identity you are about to use.
2. `just server build`, because the stack is made from its output in `target/lambda/neo-server`:
   without it, `up` deploys whatever older build is there.
3. `just aws up`.
4. Report what was deployed.

## When a deploy fails for a missing permission

```
edit the template in infrastructure/aws/permissions/   add that action on that resource
just aws deployer-up                                    updates the policy, prints nothing new
just aws up                                             or run the workflow again
```

1. Read the error for the exact action and resource.
2. Add that action, scoped to that resource, to `infrastructure/aws/permissions/deployer.yaml`:
   to the execution policy when CloudFormation lacked it, to the deploy role or the file-upload
   role when the CLI did. An action AWS cannot scope sits alone in its statement under a comment
   that starts `# no resource scope:`.
3. `just test-scripts`: the template test refuses any wildcard action.
4. Record the change with the skill `recording-architecture-decisions`.
5. With the owner's say-so, `just aws deployer-up`, then `just aws up`.

## When a key leaks or is old

`just aws deployer-rotate`. Paste the new key into GitHub before answering `yes`. Answering
anything else keeps both keys. To finish later, run `just aws deployer-rotate` again: with two keys
it creates nothing, names the older and the newer key, and asks. `yes` (the newer key is in GitHub)
deletes the older key; `lost` (the newer key was never saved) deletes the newer key, so that the
next run can create one again. Never delete a key with a raw `aws` command.

If the AWS CLI history is on (`cli_history = enabled`), `deployer-up` and `deployer-rotate` refuse
to create a key, because the history file would store the secret. Turn it off first.

## When the first `deployer-up` fails

Run `just aws deployer-down`, then `just aws deployer-up` again. `deployer-down` also clears a
half-made stack that has no user or no asset bucket.

## Removing a stage

`just server build`, then `just aws down`, then `just aws deployer-down`. `down` reads the CDK app,
which stops when `target/lambda/neo-server` holds no build, because the stack is made from that
folder. `deployer-down` refuses while the service stack exists.

## Never

- Run `cdk deploy` or `cdk destroy` past the stage's CDK roles, for example with `--role-arn` or
  with a plain `cdk bootstrap`, to get past an error.
- Write a key to a file, a stack output, a log or git, or create one in the template.
- Add a wildcard action, or widen a resource past the stage's `neo-<stage>-` names, to make a deploy pass.
- Put an account id or a region in code. They come from `.env`, or in Actions from the environment `aws`.
- Commit `.env`.
