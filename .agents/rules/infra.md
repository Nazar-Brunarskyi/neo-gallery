---
paths:
  - "infrastructure/aws/**"
---

# AWS infrastructure

The CDK app, the deployer's permission set and the scripts behind `just aws ...`.

- **Touch a real AWS account only when the owner asked in this conversation.** `[review]` That
  covers `deploy`, `up`, `down`, `permissions-up`, `permissions-down` and any `aws` or `cdk`
  command that changes something. Writing and checking code is always fine.
- **Deploy as the deployer, never as the admin.** `[check: just aws deploy]` The rights go up, the
  deploy runs, the rights come down, even on failure. (I-13)
- **Never leave the deployer role in place.** `[review]` After any failed run, `just aws permissions-down`.
- **Exact permissions.** `[review]` When a deploy lacks a right, add that action on that resource.
  No wildcard, ever, including for the first deploy. Record the change in the architecture file. (D-25)
- **Any account, any region.** `[review]` No account id and no region in code; both come from `.env`. (I-14)
- **The storage stack stands alone.** `[review]` A storage may live in a different AWS account from the service.
- **`.env` is never committed.** `[check: git status]`

For the step-by-step procedure use the skill [deploying-aws-infra](../skills/deploying-aws-infra/SKILL.md).

## Done means

Every script passes `sh -n`, and you say plainly what was run against AWS and what was not.
