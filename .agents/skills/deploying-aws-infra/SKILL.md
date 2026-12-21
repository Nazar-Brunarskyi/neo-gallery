---
name: deploying-aws-infra
description: Use when deploying or destroying NeO Gallery AWS infrastructure, when changing what the deployer role may do, when a deploy fails with an access or permission error, or when asked to run any aws or cdk command against a real account.
---

# Deploying AWS infrastructure

The constraints are in [.agents/rules/infra.md](../../rules/infra.md). This skill is the procedure.

Deploy rights exist only while a deploy runs. The admin creates a temporary deployer role, the
deployer deploys, the admin deletes the role.

## Before anything

Run these commands only when the owner asked for it in this conversation. They change a real AWS
account. Writing and checking infrastructure code needs no permission.

## Commands

| Command | Who acts | What it does |
|---|---|---|
| `just aws login` | admin | signs in through the AWS CLI |
| `just aws whoami` | - | shows the identity the scripts would use |
| `just aws deploy` | both | permissions-up, up, permissions-down |
| `just aws permissions-up` | admin | creates the deployer role |
| `just aws up` | deployer | deploys the stacks |
| `just aws permissions-down` | admin | deletes the deployer role |
| `just aws down` | both | destroys the stacks, asks first |

## Steps

1. `just aws whoami`. Tell the owner which account and identity you are about to use.
2. `just aws deploy`. Use the three separate commands only to debug one step.
3. When it ends, confirm the role is gone. This must report that the stack does not exist:

```
aws cloudformation describe-stacks --stack-name neo-<stage>-deployer
```

4. If the role is still there for any reason, run `just aws permissions-down`.
5. Report what was deployed, and that the permissions are down.

## When a deploy fails for a missing permission

1. Read the error for the exact action and resource.
2. Add that action, scoped to that resource, to the permission set under `infrastructure/aws/permissions`.
3. Record the change with the skill `recording-architecture-decisions`.
4. Deploy again.

## Never

- Run `cdk deploy` or `cdk destroy` with the admin profile to get past an error.
- Leave the deployer role in place "for the next deploy".
- Add a wildcard action or resource to make a deploy pass.
- Put an account id or a region in code. They come from `.env`.
- Commit `.env`.
