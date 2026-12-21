# AWS infrastructure

## Setup

Copy `.env.example` from the repo root to `.env` and fill in:

- `AWS_PROFILE`: the AWS CLI profile of the account admin;
- `AWS_REGION`: the region;
- `NEO_STAGE`: the name of the deployment, `dev` by default; 1 to 20 characters from `a-z`, `0-9` and `-`.

In GitHub Actions the environment `aws` gives the deployer's keys, `AWS_ACCESS_KEY_ID` and
`AWS_SECRET_ACCESS_KEY`, as secrets, and `AWS_REGION` and `NEO_STAGE` as variables. With a key in
the environment the scripts need no profile.

## Deployment order

Once per account and stage, the admin:

```sh
just aws login              # the browser opens, the admin signs in
just aws deployer-up        # the user, the CDK bootstrap and the policies; prints one access key once
```

The owner pastes the key's id and secret into GitHub: Settings, Environments, `aws`. They are shown
once and stored nowhere. If the first `deployer-up` fails, run `just aws deployer-down`, then
`just aws deployer-up` again. Every deploy after that is the Deploy workflow, started by hand, or `just aws up`
from the owner's machine.

When a deploy fails for a missing right, add that action on that resource to
`permissions/deployer.yaml`, run `just aws deployer-up`, then `just aws up` again.

| Command | What it does |
|---|---|
| `just aws deployer-rotate` | a new key, printed once; the old one is deleted after you answer `yes`. Run again with two keys, it creates nothing and deletes the older one on `yes`, or the newer one on `lost` (never saved) |
| `just aws down` | destroys the stacks of the stage; asks first |
| `just aws deployer-down` | removes the user, its keys, the bootstrap and the policies; asks first, and refuses while the service stack exists |

## What is here

| Folder | What |
|---|---|
| `permissions/` | `deployer.yaml`: the deployer user, the stage's cut-down CDK bootstrap (three roles, the asset bucket, the version parameter), the execution policy and the permissions boundary |
| `scripts/` | the sh scripts that `just aws ...` calls |
| `app/` | the CDK app: the service stack |

## Not done yet

- The CDK app in `app/` does not exist. Until it does, `up` and `down` stop at once and change nothing in AWS.
- The GitHub workflows, Validate and Deploy, are not added yet.
- The scripts and the template pass a syntax check and the tests in `scripts/tests/`, but have never run against a real account. The execution policy is a first list that the first deploys will complete.
