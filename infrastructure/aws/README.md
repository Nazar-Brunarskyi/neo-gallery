# AWS infrastructure

## Setup

Copy `.env.example` from the repo root to `.env` and fill in:

- `AWS_PROFILE`: the AWS CLI profile of the account admin;
- `AWS_REGION`: the region;
- `NEO_STAGE`: the name of the deployment, `dev` by default.

## Deployment order

Deploy rights exist only while a deploy runs.

```sh
just aws login              # the admin signs in
just aws deploy             # permissions-up, up, permissions-down
```

`deploy` removes the rights even when the deploy fails. The separate steps (`permissions-up`, `up`, `permissions-down`) are only for debugging.

## What is here

| Folder | What |
|---|---|
| `permissions/` | the CloudFormation template with the deployer role |
| `scripts/` | the sh scripts that `just aws ...` calls |
| `app/` | the CDK app: the service stack and the storage stack |

## Not done yet

- The CDK app in `app/` does not exist. Until it does, `up`, `deploy` and `down` stop at once and change nothing in AWS.
- `cdk bootstrap` with a limited execution policy is not part of `permissions-up` yet. That policy defines what the stacks may create; the deployer role only hands the work to the CDK roles.
- The scripts and the template pass a syntax check, but have never run against a real account.
