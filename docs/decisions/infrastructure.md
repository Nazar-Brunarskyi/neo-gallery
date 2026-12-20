# Infrastructure: decisions

Decisions about the account server, AWS and hosting that belong to no single feature, oldest first. Sources: [the architecture file](../../.agents/ARCHITECTURE.md) and git history.

## D-09: The account server is one Rust backend on AWS Lambda, not on Vercel

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The account server is one Rust backend on AWS Lambda. It starts when a request arrives and costs nothing while idle. AWS was chosen over Vercel at equal cost, about $0 a month for one user, because the server, the database, sign-in and the bucket then deploy together and need no third-party service.

**Agreed.** The server does three things and only these: it signs a user in, remembers which storages are attached to an account, and issues keys that last one hour. Locally it runs as a plain program from the same code. Invariant I-1, that files never pass through it, is related to this.

**Done.** Commit e391999 created `apps/server` as a stub (package `neo-server`) with a `justfile`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-10: The Lambda is a zip built with cargo lambda, not a container

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The Lambda is packaged as a zip built with `cargo lambda`, not as a container. The reasons recorded are a faster cold start, no Docker on the developer's machine and no image registry in AWS.

**Agreed.** `cargo-lambda` is a required tool of the `infra` group.

**Done.** Commit e391999 added `cargo-lambda` to the `dependencies` file. Nothing is built or deployed.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-11: Infrastructure is code, written with AWS CDK in TypeScript and deployable to any account

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Infrastructure is described as code with AWS CDK in TypeScript, and can be deployed to any AWS account. The alternatives and the reason are not recorded.

**Agreed.** The account and region come from an AWS CLI profile named in `.env`, which is not committed. Invariant I-14, that no AWS account id, region or absolute path appears in code, is related to this.

**Done.** Commit e391999 created `infra/aws` with a README, a `justfile` and a placeholder for the CDK app. The CDK app is not generated yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-12: Deploys use a permanent admin and a temporary deployer

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** There are two levels of access: a permanent admin, the account owner signed in through AWS SSO with MFA, and a deployer role that exists only between `permissions-up` and `permissions-down`. Deploys run as the deployer, never as the admin. The alternatives and the reason are not recorded.

**Agreed.** The flow is `just aws login`, `permissions-up`, `up`, `permissions-down`; `just aws deploy` runs all three and removes the rights even if the deploy fails; `just aws down` destroys the stacks. Invariant I-13 is related to this. How it is carried out is still proposed: the deployer's permission set is a separate CloudFormation template applied with the AWS CLI (proposed); the deployer itself only hands work to the roles created by `cdk bootstrap`, and what the stacks may create is limited by the execution policy given to that bootstrap, which is not written yet (proposed).

**Done.** Commit e391999 added the permission template `infra/aws/permissions/deployer.yaml` and the scripts behind the `just aws` recipes. They have not been run against a real account.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-15: The web version is hosted on S3

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The web version is hosted on S3. The alternatives and the reason are not recorded.

**Agreed.** Nothing beyond the decision itself. How it is carried out is still proposed: HTTPS comes from CloudFront in front of the S3 hosting (proposed, P-02), and the hosting is part of the service stack (proposed, P-04).

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-02: The web version is built with Vite, with CloudFront in front of the S3 hosting

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The web version is built with Vite, and CloudFront sits in front of the S3 hosting to provide HTTPS. Proposed, not confirmed by the owner. The alternatives are not recorded.

**Agreed.** The web app is `apps/web` (Vite and React). It uses the same React code as the desktop app.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-03: Two CDK stacks, one for the service and one per storage

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The CDK app describes two stacks. The service stack is deployed once. The storage stack is deployed once per storage, in any AWS account. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** The storage stack holds the S3 bucket for the files, a CORS configuration that lets the web version reach the bucket directly, a role for temporary access through which the server issues one-hour keys, and a limited policy for direct connection, so that long-lived keys can see that bucket only. For personal use both stacks live in one account.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-04: The service stack holds Lambda, DynamoDB, Cognito and S3 with CloudFront

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The service stack holds a Lambda for the account server, DynamoDB for accounts and the storages attached to them, Cognito for sign-in, and S3 with CloudFront for hosting the web version. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** Cognito has one user for now and registration is closed. The service fits inside AWS's permanent free limits. The one real cost is storing the photos: about $0.023 per GB a month, roughly $2.30 for 100 GB.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-25: The deployer's permissions are exact from the first deploy, with no wildcards

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 described the deployer as "a role with the exact rights the stacks need" and listed open question 5: the deployer's exact permission list and the execution policy for `cdk bootstrap`, "to be settled during the first deploy". The infrastructure rules said "No wildcard to make a deploy pass. Record the change in the architecture file."

**Decision.** The deployer's permissions are exact from the first deploy: every action is listed and scoped, with no wildcards. The alternatives and the reason are not recorded.

**Agreed.** The first deploys will fail until the list is complete, and each failure adds one action. The list itself is still to be written during the first deploy; the execution policy for `cdk bootstrap` is also still open.

**Done.** Commit 217fcdc added the paragraph to the architecture file, changed the infrastructure rule to "No wildcard, ever, including for the first deploy", and reworded open question 5.

**Changed.** The approach is decided; only the list is left open.

**Outcome.** Nothing yet.
