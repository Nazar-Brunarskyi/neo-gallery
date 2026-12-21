---
paths:
  - "infrastructure/aws/**"
---

# AWS infrastructure

The CDK app, the deployer's permission set and the scripts behind `just aws ...`.

- **Touch a real AWS account only when the owner asked in this conversation.** `[review]` That
  covers `deployer-up`, `deployer-rotate`, `deployer-down`, `up`, `down` and any `aws` or `cdk`
  command that changes something. Writing and checking code is always fine.
- **Every deploy goes through the stage's CDK roles.** (I-13) `[review]` The deployer user can
  only assume the deploy role and the file-upload role of its stage; what a stack may create is the
  execution policy, and every role a stack creates carries the permissions boundary.
- **The deployer's key is printed once and stored nowhere.** `[review]` Not in a file, a stack
  output, a log or git. The template never creates a key; `deployer-up` and `deployer-rotate` do.
- **A missing right is added to the template, then `deployer-up`.** (D-25) `[review]` Add that
  action on that resource in `infrastructure/aws/permissions/deployer.yaml`, run `deployer-up`,
  then `up` again. No wildcard, ever, including for the first deploy; names are exact, and a star
  stands only for a suffix that cannot be named in advance (a stack id, a change-set id, the objects
  in the bucket, the log streams). An action AWS cannot scope sits alone in its statement under a
  comment `# no resource scope:`. `[check: just test-scripts]`
- **Any account, any region.** `[review]` No account id and no region in code; both come from `.env`
  or, in GitHub Actions, from the environment `aws`. (I-14)
- **`.env` is never committed.** `[check: git status]`

For the step-by-step procedure use the skill [deploying-aws-infra](../skills/deploying-aws-infra/SKILL.md).

## Done means

Every script passes `sh -n`, and you say plainly what was run against AWS and what was not.
