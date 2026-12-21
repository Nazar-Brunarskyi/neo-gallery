---
paths:
  - "infrastructure/aws/**"
---

# AWS infrastructure

The CDK app, the deployer's permission set and the scripts behind `just aws ...`.

- **Touch a real AWS account only when the owner asked in this conversation.** `[review]` That
  covers `deployer-create`, `deployer-rotate`, `deployer-delete`, `up`, `down`,
  `just server deploy`, `just web deploy`, starting a workflow that runs one of them, and any `aws` or `cdk` command
  that changes something. Writing and checking code is always fine.
- **Three levels, three places.** (D-48) `[review]` The deployer's commands (`deployer-create`,
  `deployer-rotate`, `deployer-delete`) run on the admin's machine and nothing else does. `up`,
  `down`, `server deploy` and `web deploy` run as the deployer, in GitHub Actions only, and refuse to run without
  the deployer's keys or with a profile. The three stacks are deployed one at a time: every `cdk
  deploy` carries `--exclusively` and the stack's name, and the server stack and the web stack
  hold no role and no log group: they find the infrastructure stack's by name. (D-49, D-62)
  `[review]` `[check: just test-scripts, just aws test]`
- **Every deploy goes through the stage's CDK roles.** (I-13) `[review]` The deployer user can
  only assume the deploy role and the file-upload role of its stage; what a stack may create is the
  execution policy, and every role a stack creates carries the permissions boundary.
- **The deployer's key is printed once and stored nowhere.** `[review]` Not in a file, a stack
  output, a log or git. The template never creates a key; `deployer-create` and `deployer-rotate` do.
- **A missing right is added to the template, then `deployer-create`.** (D-25) `[review]` Add that
  action on that resource in `infrastructure/aws/permissions/deployer.yaml`, run `deployer-create`
  on the admin's machine, then run the workflow again. No wildcard, ever, including for the first deploy, except CloudFront's recorded one (D-66); names are exact, and a star
  stands only for a suffix that cannot be named in advance (a stack id, a change-set id, the objects
  in the bucket, the log streams). An action AWS cannot scope sits alone in its statement under a
  comment `# no resource scope:`; a CloudFront statement's comment starts `# no resource scope:
  CloudFront`, and only those statements may end a resource in a star with no name before it, as
  `distribution/*`. `[check: just test-scripts]`
- **Any account, any region.** `[review]` No account id and no region in code; both come from `.env`
  or, in GitHub Actions, from the environment `aws`. (I-14)
- **`.env` is never committed.** `[check: git status]`

For the step-by-step procedure use the skill [deploying-aws-infra](../skills/deploying-aws-infra/SKILL.md).

## Done means

Every script passes `sh -n`, and you say plainly what was run against AWS and what was not.
