# Infrastructure: decisions

Decisions about the account server, AWS and hosting that belong to no single feature, oldest first. Sources: [the architecture file](../../.agents/ARCHITECTURE.md) and git history.

## D-09: The account server is one Rust backend on AWS Lambda, not on Vercel

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The account server is one Rust backend on AWS Lambda. It starts when a request arrives and costs nothing while idle. AWS was chosen over Vercel at equal cost, about $0 a month for one user, because the server, the database, sign-in and the bucket then deploy together and need no third-party service.

**Agreed.** The server does three things and only these: it signs a user in, remembers which storages are attached to an account, and issues keys that last one hour. Locally it runs as a plain program from the same code. Invariant I-1, that files never pass through it, is related to this.

**Done.** Commit e391999 created `apps/server` as a stub (package `neo-server`) with a `justfile`.

**Changed.** 2026-12-21: the bucket no longer deploys with the rest: a storage bucket is created by hand (D-33). The database adds a few dollars a month to "about $0" (D-35), because it pauses when idle (P-15).

**Outcome.** 2026-12-21: the skeleton runs on Lambda in stage `dev`: the function URL of `neo-dev-server` answered `GET /health` with `200` and `neo-server 0.1.0`, in about 0.15 seconds.

## D-10: The Lambda is a zip built with cargo lambda, not a container

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The Lambda is packaged as a zip built with `cargo lambda`, not as a container. The reasons recorded are a faster cold start, no Docker on the developer's machine and no image registry in AWS.

**Agreed.** `cargo-lambda` is a required tool of the `infra` group.

**Done.** Commit e391999 added `cargo-lambda` to the `dependencies` file.

**Changed.** 2026-12-21: `cargo-lambda` is installed through uv as one ready binary pinned to 1.9.2 on every system, because the brew formula builds from source and did not build on the owner's machine; the workflows install the same PyPI package at the same version through pip, into a Python the workflow sets up. The build needs `zig`, which is now a tool of the group `infra` too, as is `uv`. The winget ids of `zig` and `uv` are not checked on Windows yet.

**Outcome.** 2026-12-21: the zip that `cargo lambda` built on the owner's Mac was deployed as the Lambda `neo-dev-server` by the first run of Deploy server, and it answers `GET /health`.

## D-11: Infrastructure is code, written with AWS CDK in TypeScript and deployable to any account

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Infrastructure is described as code with AWS CDK in TypeScript, and can be deployed to any AWS account. The alternatives and the reason are not recorded.

**Agreed.** The account and region come from an AWS CLI profile named in `.env`, which is not committed. Invariant I-14, that no AWS account id, region or absolute path appears in code, is related to this.

**Done.** Commit e391999 created `infra/aws` with a README, a `justfile` and a README for the CDK app folder. The CDK app is not generated yet.

2026-12-21: the folder is `infrastructure/aws` since D-39. The CDK app is generated in commit 116407b, with the review fixes in be1bef1, and split into the infrastructure stack and the server stack in 0e19cd4 and 4c75881 (D-49).

**Changed.** 2026-12-22: invariant I-14 reads "No AWS account id, region or absolute path in code; a system tool's fixed install location is not such a path." since commit ade5305, and the tooling rule names that one exception: a system tool's fixed install location, quoted, such as `/usr/libexec/java_home` or the JDK bundled in `/Applications/Android Studio.app`. Such a location is the same on every machine of that system, while a path into the repository or a user's folder is not; `apps/android/scripts/env.sh` needs the two to find a JDK 21 on macOS.

**Outcome.** Nothing yet.

## D-12: Deploys use a permanent admin and a temporary deployer

Status: superseded by D-32, 2026-12-21 (decided 2026-12-19)

**Before.** Nothing was built; this is part of the first design.

**Decision.** There are two levels of access: a permanent admin, the account owner signed in through AWS SSO with MFA, and a deployer role that exists only between `permissions-up` and `permissions-down`. Deploys run as the deployer, never as the admin. The alternatives and the reason are not recorded.

**Agreed.** The flow is `just aws login`, `permissions-up`, `up`, `permissions-down`; `just aws deploy` runs all three and removes the rights even if the deploy fails; `just aws down` destroys the stacks. Invariant I-13 is related to this. How it is carried out is still proposed: the deployer's permission set is a separate CloudFormation template applied with the AWS CLI (proposed); the deployer itself only hands work to the roles created by `cdk bootstrap`, and what the stacks may create is limited by the execution policy given to that bootstrap, which is not written yet (proposed).

**Done.** Commit e391999 added the permission template `infra/aws/permissions/deployer.yaml` and the scripts behind the `just aws` recipes.

**Changed.** 2026-12-21: superseded by D-32. Deploys run in GitHub Actions as a permanent deployer user that the admin creates once; the temporary role, `permissions-up`, `permissions-down` and `deploy` are to be removed. Until they are, the scripts in `infrastructure/aws/scripts` still carry out this flow. 2026-12-21: commit 4e37edf replaced the template and the scripts; the flow of D-12 is no longer in the repository.

**Outcome.** Nothing yet.

## D-15: The web version is hosted on S3

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The web version is hosted on S3. The alternatives and the reason are not recorded.

**Agreed.** Nothing beyond the decision itself. How it is carried out is still proposed: HTTPS comes from CloudFront in front of the S3 hosting (proposed, P-02), and the hosting is part of the service stack (proposed, P-04).

**Done.** Nothing yet.

**Changed.** 2026-12-21: P-02, cited above as proposed, is decided as D-63: a private bucket behind CloudFront, at the address CloudFront gives. The web version is a CDK stack of its own (D-62).

**Outcome.** Nothing yet.

## D-63: The web version is built with Vite, with CloudFront in front of the S3 hosting

Status: decided, 2026-12-21 (was P-02, proposed 2026-12-19)

**Before.** Nothing was built; this is part of the first design.

**Decision.** The web version is built with Vite, and CloudFront sits in front of the S3 hosting to provide HTTPS. Proposed, not confirmed by the owner. The alternatives are not recorded.

**Agreed.** The web app is `apps/web` (Vite and React). It uses the same React code as the desktop app.

**Done.** 2026-12-21: Task 11 of the plan "App Skeletons and Deploys", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31: the infrastructure stack holds the hosting: the bucket `neo-<stage>-web-<account>-<region>`, private, all public access blocked, TLS only, S3-managed encryption, removed with the stack; a CloudFront distribution over it through origin access control, with `index.html` as the root, `redirect-to-https`, the price class `PriceClass_100`, and the tag `neo-stage`; the bucket policy lets only that distribution read. The output `WebUrl` is `https://` and the distribution's domain. Not deployed yet.

**Changed.** 2026-12-21: confirmed by the owner, who answered yes to question 4 of the spec "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31; the proposal P-02 is now D-63. What the question put to the owner: the hosting is a private S3 bucket behind CloudFront, at the address CloudFront gives (`<id>.cloudfront.net`), with no domain of the project's own, since no domain is decided (the author's call h); and a yes makes this entry decided, Vite included. Where the hosting sits and how the site's files reach it is D-62; CloudFront's rights are D-66.

**Outcome.** Nothing yet.

## P-03: Two CDK stacks, one for the service and one per storage

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The CDK app describes two stacks. The service stack is deployed once. The storage stack is deployed once per storage, in any AWS account. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** The storage stack holds the S3 bucket for the files, a CORS configuration that lets the web version reach the bucket directly, a role for temporary access through which the server issues one-hour keys, and a limited policy for direct connection, so that long-lived keys can see that bucket only. For personal use both stacks live in one account.

**Done.** Nothing yet.

**Changed.** 2026-12-21: the storage stack is replaced by D-33. A storage bucket is created by hand, and the repository holds the permission files to copy and a guide; the CDK app has one stack, the service.

**Outcome.** Nothing yet.

## P-04: The service stack holds Lambda, DynamoDB, Cognito and S3 with CloudFront

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The service stack holds a Lambda for the account server, DynamoDB for accounts and the storages attached to them, Cognito for sign-in, and S3 with CloudFront for hosting the web version. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** Cognito has one user for now and registration is closed. The service fits inside AWS's permanent free limits. The one real cost is storing the photos: about $0.023 per GB a month, roughly $2.30 for 100 GB.

**Done.** Nothing yet.

**Changed.** 2026-12-21: DynamoDB is replaced by D-35. The database is PostgreSQL on Aurora Serverless v2, which pauses when idle (P-15); the service then costs about $0 a month until the database exists, and a few dollars a month after. The rest of the stack stays proposed.

2026-12-21: the hosting of the web version no longer sits in a single service stack: the bucket and CloudFront go into the infrastructure stack, and the site's files are put there by a stack of their own, `neo-<stage>-web` (D-62); the hosting itself is decided as D-63.

**Outcome.** Nothing yet.

## D-25: The deployer's permissions are exact from the first deploy, with no wildcards

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 described the deployer as "a role with the exact rights the stacks need" and listed open question 5: the deployer's exact permission list and the execution policy for `cdk bootstrap`, "to be settled during the first deploy". The infrastructure rules said "No wildcard to make a deploy pass. Record the change in the architecture file."

**Decision.** The deployer's permissions are exact from the first deploy: every action is listed and scoped, with no wildcards. The alternatives and the reason are not recorded.

**Agreed.** The first deploys will fail until the list is complete, and each failure adds one action. The list itself is still to be written during the first deploy; the execution policy for `cdk bootstrap` is also still open.

**Done.** Commit 217fcdc added the paragraph to the architecture file, changed the infrastructure rule to "No wildcard, ever, including for the first deploy", and reworded open question 5.

**Changed.** The approach is decided; only the list is left open.

2026-12-21: one recorded exception: the execution policy's CloudFront statement covers every distribution of the account, because a distribution and an origin access control have no name in their ARN (D-66).

**Outcome.** 2026-12-21: the first deploy of the infrastructure stack of stage `dev`, by the workflow Infrastructure up, passed with the rights in the template as they were, and Infrastructure down deleted the stack; no right had to be added. The server stack has not been deployed yet, so its rights are untried.

2026-12-21: the first deploy of the server stack, by the workflow Deploy server, passed as well: the Lambda, its two permissions and its function URL were created with the rights as they were, and no right had to be added. Still untried: deleting the server stack, and a deploy that updates a stack that exists.

## D-32: Deploys run in GitHub Actions as a permanent deployer user that the admin creates once

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1, under "Access: an admin and a temporary deployer `[decided]`", had two levels: the admin, "the account owner, signed in through AWS SSO with MFA", and the deployer, "a role with the exact rights the stacks need", which existed "only between `permissions-up` and `permissions-down`". The flow was `just aws login`, `permissions-up`, `up`, `permissions-down`, and `just aws deploy` ran all three and removed the rights "even if the deploy fails" (D-12). Invariant I-13 read "Deploy rights exist only while a deploy runs, and deploys run as the deployer, never as the admin." Every deploy needed the admin's machine. Permissions were to be exact from the first deploy, with no wildcards (D-25).

**Decision.** The owner decided on 2026-12-21 that deploys run in GitHub Actions; that the admin signs in through the browser on their machine and runs one script, which creates a deployer user, not a role, and shows its keys, and the owner pastes them into GitHub; and that the deployer may do only what the stacks need, so D-25 stays. Three approaches were weighed for how GitHub Actions gets rights in AWS. A is a permanent IAM user whose access key is stored as a GitHub secret: simple to understand and to set up by hand, but a long-lived secret exists and must be rotated by hand. B is GitHub OIDC, a role that trusts only this repository: no secret to store or rotate, but one more concept, and its trust policy must be exact. C is the temporary role of D-12, created before each deploy, which needs the admin's machine for every deploy, the very thing the owner wants to stop. The owner chose A. The reason is the owner's aim: to set the project up once from their own machine and after that never need that machine to ship. The permissions boundary and the GitHub environment limit what a leaked key can do; both are the author's calls (P-12, P-13). This supersedes D-12.

**Agreed.** Of what follows, the owner chose the three points above. The rest is the author's design in sections 2, 3 and 5 of the spec, including the recipe names and what each recipe does; it stays proposed, as P-12, P-13 and P-14, which the owner may overturn. There are three levels of access: the admin, always; the deployer, an IAM user `neo-<stage>-deployer` with one access key, from `deployer-up` until `deployer-down`; and the three CDK roles of the stage's bootstrap, from `deployer-up` (P-12). The deployer has no console password. The access key is not created in a template, because a key that CloudFormation creates can be read from the stack. The recipes: `just aws login` and `just aws whoami` stay as they are; `deployer-up` (the admin) applies the templates, and when the user has no access key it creates one and prints it once, with the names of the GitHub secrets to paste it into; `deployer-rotate` (the admin) creates a new key, prints it once, and deletes the old one after the owner confirms that the new one is in GitHub; `deployer-down` (the admin, asks to confirm) refuses while the service stack exists and says to run `down` first, and otherwise deletes the user's keys, empties the asset bucket, and removes the user, the bootstrap and the policies in the order IAM allows; `up` runs `cdk deploy --all` and passes extra arguments to `cdk`; `down` (the admin, asks to confirm) runs `cdk destroy --all`. `permissions-up`, `permissions-down`, `deploy` and the function `assume_deployer` in `common.sh` are removed. `deployer-up` is safe to run again: a second run updates the policies and prints no key. A key is printed to the terminal and nowhere else: not to a file, a stack output, the log of a workflow or git. When a deploy fails for a missing right, the action goes into the template, then `deployer-up` runs, then `up` runs again (D-25). The workflow `deploy.yml` runs in the GitHub environment `aws`, builds the Lambda zip and runs `just aws up`; it does not run `validate` first. The script does not write the keys into GitHub; the owner pastes them. GitHub OIDC is not used. Invariant I-13 becomes: "Every deploy goes through this stage's CDK roles. The deployer user can do nothing but hand work to them, their rights are exact lists with no wildcard, and every role a stack creates carries the permissions boundary."

**Done.** The spec stages the work by two calls of the author, which the owner may overturn. The work is done in four stages: stage 1 is this decision with the public repository, the rename, the decisions, the deployer user, the CDK app with a skeleton stack and the two workflows; stage 2 is the bucket made by hand; stage 3 is the releases; stage 4 is the rest of the service stack. Stages 2 to 4 each get a spec of their own, because they need code that does not exist yet. Stage 1 is done in two parts: built and checked without AWS on a `work/` branch, then run against the real account in a session with the owner, because the owner asked to go through the AWS and GitHub setup together and the permission list can only be finished against a real account (D-25). The plan "Delivery, Stage 1: Deploys from GitHub Actions", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31, carries out stage 1. 2026-12-21: Task 5 of that plan replaced the temporary deployer role with the deployer user: `infrastructure/aws/permissions/deployer.yaml` now holds the user, and the scripts `deployer-up.sh`, `deployer-rotate.sh` and `deployer-down.sh` with their recipes replace `permissions-up`, `permissions-down`, `deploy` and `assume_deployer`; `up` runs with a profile or with the deployer's keys. Tested with a fake `aws` in `scripts/tests/aws-scripts.test.sh`; never run against a real account.

2026-12-21: the deployer of stage `dev` exists in the owner's account, and its key is in the GitHub environment `aws`: the workflows Infrastructure up and Infrastructure down ran as that deployer, on GitHub's machines.

**Changed.** 2026-12-21: the owner decided that the admin may sign in with `aws login` as well as with AWS SSO, because the owner's profiles are made by `aws login`. `just aws login` runs `aws login` when the profile has a login session and `aws sso login` otherwise; it used to run `aws sso login` only, which fails for such a profile.

2026-12-21: `deployer-up` is renamed `deployer-create` and `deployer-down` is renamed `deployer-delete`, and `up` runs only in GitHub Actions (D-48); `up` no longer runs `cdk deploy --all`, and `down` no longer asks the admin to confirm (P-22).

**Outcome.** 2026-12-21: the first runs as the deployer, Infrastructure up and Infrastructure down, worked on the first try.

2026-12-21: the deployer also deploys from the owner's Mac: Infrastructure up and Deploy server ran as the deployer on the self-hosted runner (D-57), with the keys from the environment `aws`, and both passed.

## D-35: The database is Aurora Serverless v2 PostgreSQL, not DynamoDB

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 listed in the service stack, as `[proposed]` (P-04), "DynamoDB | accounts and the storages attached to them". The section "The account server" said "AWS was chosen over Vercel at equal cost (about $0 a month for one user)", and the cost paragraph under "AWS" said "The service fits inside AWS's permanent free limits."

**Decision.** The owner decided on 2026-12-21 that the database of the account server is PostgreSQL on Aurora Serverless v2, not DynamoDB. The alternative was DynamoDB, as proposed in P-04. The owner's reason is not recorded.

**Agreed.** The owner chose the engine only. The rest is the author's: the minimum of 0 ACU with automatic pause and where the database sits in the network are P-15, and the figures below are the spec's. It is built in stage 4, with the account feature. The prices are for us-east-1 and are confirmed for the owner's region when stage 4 is designed: $0.12 per ACU-hour, with a minimum of 0.5 ACU while awake, so each wake costs about half a cent; storage costs cents. With the pause of P-15 that makes a few dollars a month, and about $44 a month if it never pauses. The first request after a pause waits up to about 15 seconds, so the Lambda's timeout and the clients' sign-in must allow for it. The claim "about $0 a month" in the architecture file becomes "about $0 until the database exists, then a few dollars".

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-12: The deployer hands work to the stage's own CDK roles, every role carries a permissions boundary, and resources are named neo-<stage>-

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said: "The deployer's permission set is a separate CloudFormation template applied with the AWS CLI. `[proposed]` The deployer itself only hands work to the roles created by `cdk bootstrap`; what the stacks may create is limited by the execution policy given to that bootstrap, which is not written yet." Its open question 2 was "The exact list of deployer permissions and the execution policy for `cdk bootstrap`". Nothing fixed how resources are named, and nothing limited the roles a stack could create.

**Decision.** Five calls of the author, which the owner may overturn. The deployer user can do one thing: hand work to two CDK roles, the one that deploys and the one that uploads files; what the stacks may create is the execution policy. This is how CDK deploys anyway, and it keeps one list of rights for a deploy from GitHub and a deploy from the owner's machine. Every role a stack creates must carry a permissions boundary, because the deployer's keys sit in GitHub, and without a boundary whoever holds them can create a role with any rights. Every resource a stack creates is named `neo-<stage>-...`, so that rights can be scoped by name instead of `*`. The CDK roles come from the project's own bootstrap template, cut down from the stock one, not from a plain `cdk bootstrap`, because the stock roles break D-25: the stock deploy role has CloudFormation actions on every stack, and the stock lookup role can read the whole account, photo buckets included. Each stage has its own bootstrap, named for the stage, because `.env.example` promises several deployments in one account, and a shared bootstrap would let one stage's `deployer-up` replace another's execution policy. No other approach is recorded.

**Agreed.** The deployer user's whole policy is to assume this stage's deploy role and file-upload role, by their exact names, and to read this stage's bootstrap version parameter. The bootstrap holds only what a deploy of these stacks uses: the asset bucket for the Lambda zip; the deploy role, whose CloudFormation actions are scoped to the stacks `neo-<stage>-*`; the file-upload role, which may write to that asset bucket only; the role CloudFormation works as, which carries the execution policy; and the version parameter. It has no lookup role, no image role and no container registry, because the stacks look nothing up in the account and build no images. The CDK app is told the names of these roles and of the bucket. The execution policy is a customer-managed policy, `neo-<stage>-cdk-execution`, attached to the role CloudFormation works as. For stage 1 it lists exactly what the skeleton needs: the Lambda function and its URL, its log group, its execution role, and reading the asset bucket. Every statement names its actions and scopes its resources to `neo-<stage>-*` names; where AWS offers no resource scope for an action, the statement says so in a comment and holds that action alone. Creating or changing a role is allowed only when the role carries the boundary `neo-<stage>-boundary`. The boundary lists what the service's own roles may ever do; in stage 1 that is writing logs. For the boundary to hold, the execution policy also denies removing a boundary from a role, denies changing or deleting the boundary policy and the execution policy themselves, and allows passing a role only to Lambda, and only a role named `neo-<stage>-*`. A test of the synthesized template asserts that every resource that can carry a name has one starting `neo-<stage>-`, and that every role has the boundary. Left to the builder: whether the user, the policies and the bootstrap are one template or two, whether the bootstrap is applied with `cdk bootstrap --template` or with the AWS CLI, the names of the bootstrap's roles and bucket, and any limit they impose on the length of a stage name. The exact statements of the execution policy and the boundary are found by deploying (D-25). The recipes that carry this out, `deployer-up`, `deployer-rotate`, `deployer-down`, `up` and `down` as D-32 lists them, and the rule that a key is printed once and written nowhere else, are part of this call.

**Done.** 2026-12-21: Task 5 of the plan "Delivery, Stage 1: Deploys from GitHub Actions" wrote one template, `infrastructure/aws/permissions/deployer.yaml`, applied with the AWS CLI: the user, the bootstrap cut down from the stock CDK one at version 34 (the roles `neo-<stage>-cdk-deploy`, `neo-<stage>-cdk-files` and `neo-<stage>-cdk-exec`, the bucket `neo-<stage>-cdk-assets-<account>-<region>`, the parameter `/neo/<stage>/cdk-bootstrap-version`), the execution policy and the boundary, with a first list of rights. A stage name is limited to 20 characters so that the bucket name fits in 63. The recipes `deployer-up`, `deployer-rotate`, `deployer-down`, `up` and `down` exist; `scripts/tests/aws-permissions.test.sh` refuses a wildcard action and an unexplained `Resource: '*'`. Never run against a real account.

**Changed.** 2026-12-21: the rights name each resource exactly instead of the pattern `neo-<stage>-*`: the deploy role acts on the stack `neo-<stage>-service` only, and only the role `neo-<stage>-server` may be passed to Lambda. A stage name may contain a hyphen, so `neo-dev-*` would also match the resources of a stage `dev-2`. A star stands only for a suffix that cannot be named in advance: a stack id, a change-set id, the objects in the asset bucket, the log streams.

2026-12-21: the deploy role's CloudFormation actions name the two stacks `neo-<stage>-infra` and `neo-<stage>-server` exactly, in place of `neo-<stage>-service` (D-49). The recipes are `deployer-create`, `deployer-rotate`, `deployer-delete`, `up` and `down` (D-48).

**Outcome.** 2026-12-21: both stacks of stage `dev` were created through the stage's CDK roles with the first list of rights: the role `neo-dev-server`, which the execution policy lets a stack create only with the boundary, its log group, the Lambda and its function URL. No right was added (D-25).

## P-13: The deployer's keys live in the GitHub environment aws, usable from main only

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 said: "The account and region come from an AWS CLI profile named in `.env`, which is not committed. `[decided]`" Nothing ran in GitHub, and no key was stored there.

**Decision.** A call of the author, which the owner may overturn: the deployer's keys are stored in a GitHub environment named `aws` that only the branch `main` may use. The repository is public, so a workflow on another branch or a fork must not reach the keys. Plain repository secrets are not used, because they would give up that limit. No other approach is recorded.

**Agreed.** The owner sets the environment once, under Settings, Environments, `aws`: the secrets `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`, both printed by `deployer-up`; the variable `AWS_REGION`, the same as in `.env`; and the variable `NEO_STAGE`, the same as in `.env`, which may be left out, and the scripts then use `dev`. Neither variable is a secret. The region says where in AWS the resources live; the keys do not carry it, and I-14 keeps it out of the code. The stage is part of every resource name and of the names of the CDK roles, so the workflow must use the stage that `deployer-up` was run with. The environment allows only the branch `main`. On GitHub's free plan an environment exists only in a public repository, which is one reason the repository is made public before the keys are pasted (D-36).

**Done.** 2026-12-21: `.github/workflows/deploy.yml` runs in the environment `aws` and reads the two secrets and the variables `AWS_REGION` and `NEO_STAGE` (default `dev`) from it, in the `env` of the one step that runs `just aws up` only. The environment itself, with its restriction to `main`, is set by the owner in GitHub; the workflow has not run yet.

**Changed.** 2026-12-21: the keys are given to the one step that deploys, not to the whole job, so that no other step can read them.

2026-12-21: three workflows read the environment `aws`, not one: `infrastructure-up.yml`, `infrastructure-down.yml` and `deploy-server.yml` replace `deploy.yml` (D-48, P-22). Each gives the keys to the one step that runs its recipe.

**Outcome.** 2026-12-21: the three AWS workflows have run from `main` in the environment `aws`. In the log of Deploy server the step that runs `just server deploy` got the keys, masked, the region from a GitHub variable, and the stage `dev`, which the workflow also uses when `NEO_STAGE` is not set, so the log does not show whether that variable exists; the account id in the stack's ARN is masked too, by the optional secret `AWS_ACCOUNT_ID`.

## P-14: The first deploy is a skeleton behind a public function URL, and just aws up also runs from the owner's machine

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** Nothing was deployed, and the CDK app did not exist. The architecture file at e5bd7f1 described a service stack of a Lambda, DynamoDB, Cognito and S3 with CloudFront, all `[proposed]` (P-04), and `just aws up` as the step in which "the deployer deploys the stacks" between `permissions-up` and `permissions-down`. `apps/server` was a stub.

**Decision.** Three calls of the author, which the owner may overturn. Three approaches were weighed for what stage 1 deploys. A is a walking skeleton, the Lambda with `GET /health`: a little server code before the account feature exists, and in return the path is proved end to end and the permission list starts from a real deploy. B deploys nothing yet: the scripts and workflows are written and deployed once the server exists, so they stay untested against a real account, as they were. C is the whole service stack with a database and sign-in, which costs money and designs the account feature inside an infrastructure change. A was chosen, because the exact permission list is found by failing deploys (D-25), and a real, tiny deploy finds the first part of the list and proves the whole path from a click in GitHub to AWS. `just aws up` stays usable on the owner's machine, because finding the permission list by failing deploys is far quicker locally than through Actions, and it goes through the same bootstrap roles, so the rights are the same. The function URL is public, with no AWS authentication, because clients will call the account server from anywhere and prove who they are with a sign-in token, and `GET /health` shows only the version.

**Agreed.** The CDK app in `infrastructure/aws/app/` is a TypeScript CDK app in the pnpm workspace with one stack, `neo-<stage>-service`. It holds the Lambda `neo-<stage>-server`, built for arm64 from the zip that `just server build` makes; a function URL for it; and its log group, declared as a resource of its own with a retention period, so that CDK adds no helper function for it. The account and the region come from the environment, never from code (I-14). `apps/server` answers `GET /health` with `200` and the version; it runs as a Lambda and, from the same code, as a plain local program (`just server dev`). The zone `aws` gains `lint`, `test` and `build` (`cdk synth`) and joins the root `lint` and `test`; the tests synthesize with a placeholder in place of the Lambda zip, so `lint`, `test` and the pre-commit hook need neither `cargo lambda` nor a built server. `up` needs no profile when `AWS_ACCESS_KEY_ID` is set, so the same script runs in Actions and locally. Stage 1 has no database, no sign-in, no web hosting and no second stage such as `prod`. It is done when the Deploy workflow, started by hand, deploys the skeleton, the function URL answers `GET /health`, and `deployer-down` after `down` leaves nothing of the project in the account. The workflow `validate` of D-41 runs `just ci`, builds the Lambda zip and runs `cdk synth`; it uses no secret and changes nothing anywhere, and the workflow `deploy` does not run it first. The log retention period and the HTTP crate of the server are left to the builder.

**Done.** 2026-12-21: commit 0663877 made the server answer `GET /health` with axum 0.8 (features `http1` and `tokio` only), served through `lambda_http` on Lambda and on `127.0.0.1:8787` or `NEO_SERVER_ADDR` otherwise; the HTTP crate is the builder's choice.

2026-12-21: the CDK app in `infrastructure/aws/app/` is built: one stack, `neo-<stage>-service`, with the Lambda, its public function URL, its log group (30 days) and its role under the boundary, as the Agreed part says. It names no account and no region. Its synthesizer names the project's own bootstrap roles, bucket and version parameter, with CloudFormation placeholders for the account, region and partition, and the version report is off, so the template has no `AWS::CDK::Metadata`. The role's one policy is inline, so CDK makes no `AWS::IAM::Policy`. `just aws lint`, `test` and `build` exist and `lint` and `test` join the root ones. Nothing has run against an account.

**Changed.** 2026-12-21: `just aws up` no longer runs on the owner's machine: it runs as the deployer in GitHub Actions only, and refuses to run without the deployer's keys or with a profile (D-48). The one stack `neo-<stage>-service` becomes two, `neo-<stage>-infra` and `neo-<stage>-server` (D-49), and the workflow `deploy` becomes three (P-22). The skeleton itself, the Lambda with `GET /health` behind a public function URL, stays.

**Outcome.** 2026-12-21: the skeleton is deployed in stage `dev`. Deploy server, started by hand, created the stack `neo-dev-server`, and its function URL, looked up from the admin's machine with a read-only call, answers `GET /health` with `200` and `neo-server 0.1.0`, and another path with `404`. Of what *Agreed* calls done, one part is untried: removing the deployer after `down` and finding nothing of the project left in the account.

## P-15: The database pauses to zero and is private in a VPC, and the Lambda reaches AWS STS over IPv6, with an STS endpoint as the fallback

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The architecture file at e5bd7f1 described no VPC and no network for the service: its database was DynamoDB (P-04), which needs none.

**Decision.** Two calls of the author, which the owner may overturn, recorded now because they set the cost; they are built in stage 4. The database has a minimum of 0 ACU and pauses by itself when idle, so that it costs a few dollars a month instead of about $44; no other approach is recorded for this. Four approaches were weighed for where the database sits. A is a public address with the Lambda outside the VPC: the simplest, but AWS documents that a connection attempt with invalid credentials still resumes a paused instance, so internet scanners would keep it awake, at about $44 a month instead of a few dollars. B keeps the database private in a VPC, with the Lambda in the VPC reaching AWS STS over IPv6 through an egress-only gateway: no extra monthly cost, and the combination is documented piece by piece but was not tested here. C is the same with an STS VPC endpoint instead of IPv6: about $7.50 a month, and certain to work. D keeps the database private with the Lambda outside the VPC, querying through the RDS Data API: no VPC work, but the server cannot use an ordinary PostgreSQL client, and running it locally needs a second code path. B was chosen, with C as the fallback if B does not work in the chosen region. A NAT gateway was not chosen: it costs about $33 a month.

**Agreed.** No NAT gateway and no public address for the database. The Lambda joins the VPC. The first request after a pause waits up to about 15 seconds, so the Lambda's timeout and the clients' sign-in must allow for it.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-48: The deployer, the infrastructure and each app have their own commands, and everything that runs as the deployer runs in GitHub Actions only

Status: decided, 2026-12-21
Spec: "Deploy commands: the deployer, the infrastructure and one deploy per app: design", `2026-12-21-deploy-commands.md`, kept out of git by D-31

**Before.** One command, `just aws up`, deployed everything at once with `cdk deploy --all`, and it ran on the owner's machine as well as in GitHub Actions (P-14). The deployer's commands were `deployer-up`, `deployer-rotate` and `deployer-down` (D-32), and `just aws down` destroyed every stack from the owner's machine and asked first. One workflow, `deploy`, deployed.

**Decision.** The owner decided on 2026-12-21 that there are three levels, each with its own commands. First, the deployer: the admin creates the deployer user, rotates its key and deletes it, from their own machine, with `deployer-create`, `deployer-rotate` and `deployer-delete`. Second, the infrastructure: one command brings it up and one takes it down, and both run as the deployer user. Third, the apps: each thing that ships has its own deploy command, for the server, the web version, the desktop app for macOS and for Windows, and the Android app. Everything that runs as the deployer, the infrastructure and the deploys of the apps, runs only in GitHub Actions; the admin's machine runs only the deployer's commands. This supersedes the part of P-14 that keeps `just aws up` usable on the owner's machine. No other approach is recorded.

**Agreed.** The commands, which are the author's calls (P-22) within the owner's decision: `just aws deployer-create`, `deployer-rotate`, `deployer-delete`; `just aws up` and `just aws down`; `just server deploy`, `just web deploy`, `just desktop deploy macos`, `just desktop deploy windows` and `just android deploy`. The server and the web version go to AWS as the deployer; the desktop and Android apps go to GitHub Releases (D-37, D-38, D-42). The web, desktop and Android deploys are recorded and not built, because those apps do not exist yet: the web deploy is stage 4, the others stage 3.

**Done.** 2026-12-21: Tasks 1 to 4 of the plan "Deploy commands", `2026-12-21-deploy-commands.md`, kept out of git by D-31, on the branch `work/deploy-commands`: commits ed59c30 (the renames, with the fix 33f3727), 1affd86 (`up`, `down` and `server deploy` refuse to run without the deployer's keys, with the fix b6db5ad) and a519093 (the workflows `infrastructure-up.yml`, `infrastructure-down.yml` and `deploy-server.yml` replace `deploy.yml`). Tested with a fake `aws` and the workflow checks; never run against a real account. `just web deploy`, `just desktop deploy` and `just android deploy` are not built.

2026-12-21: correction to the line above: the branch was `worktree-deploy-commands`, a linked worktree, not `work/deploy-commands`; it is merged without rebasing, so the commit ids hold.

**Changed.** 2026-12-21: Deploy server runs on the self-hosted runner on the owner's Mac (D-55); it is still GitHub Actions, so everything that runs as the deployer still runs there only.

**Outcome.** 2026-12-21: the first runs of `just aws up` and `just aws down`, in their workflows on GitHub's machines, deployed and deleted only the infrastructure stack, as the deployer and with no profile.

2026-12-21: the first run of `just server deploy`, in the workflow Deploy server on the owner's Mac, deployed only the server stack, as the deployer and with no profile; `just aws up` ran there as well and deployed only the infrastructure stack.

## D-49: The server is a CDK stack of its own, apart from the infrastructure stack

Status: decided, 2026-12-21
Spec: "Deploy commands: the deployer, the infrastructure and one deploy per app: design", `2026-12-21-deploy-commands.md`, kept out of git by D-31

**Before.** The CDK app had one stack, `neo-<stage>-service`, with the Lambda, its function URL, its log group and its role (P-14).

**Decision.** The owner decided on 2026-12-21 that the server is a CDK stack of its own, apart from the infrastructure stack. Two approaches were weighed for how `just server deploy` puts the server's code into AWS. A: the infrastructure creates the Lambda, and `server deploy` only uploads a new zip into it; it takes seconds and uses no CloudFormation, and the web deploy would work the same way, but it needs one more role with the right to change the Lambda's code, and invariant I-13 would gain "or through the app-deploy role". B: the server is a stack of its own and `server deploy` deploys that stack; everything still goes through CloudFormation and the CDK roles and no role is added, at about a minute per deploy, and the Lambda exists only after the first `server deploy`. The owner chose B and turned A down.

**Agreed.** The stacks are `neo-<stage>-infra`, deployed by `just aws up`, and `neo-<stage>-server`, deployed by `just server deploy`; `just aws down` deletes the server stack and then the infrastructure stack. What each holds, how they find each other, and the placeholder zip are the author's calls (P-22). `neo-<stage>-service` goes. I-13 is unchanged.

**Done.** 2026-12-21: Task 2 of the plan "Deploy commands", `2026-12-21-deploy-commands.md`, kept out of git by D-31: commits 0e19cd4 and the fix 4c75881 split the CDK app into `InfraStack` and `ServerStack`, and `infrastructure/aws/permissions/deployer.yaml` names the two stacks exactly in the deploy role. Tested by synthesizing both stacks; never deployed.

**Changed.** 2026-12-21: the web version is a third stack, `neo-<stage>-web`, deployed by `just web deploy` through CloudFormation and the stage's CDK roles, with no role added, as the owner chose B here (D-62). It is not built yet.

**Outcome.** 2026-12-21: the infrastructure stack `neo-dev-infra` was deployed and deleted on its own, with no server stack: Infrastructure down found `neo-dev-server` not deployed and went on to the infrastructure stack.

2026-12-21: the server stack `neo-dev-server` was deployed on its own, after the infrastructure stack and by another workflow: the Lambda, its two permissions and its function URL, in 24 seconds of `cdk deploy`, against the "about a minute per deploy" the decision counted on. That was a first deploy; one that updates the stack is untried.

## P-22: The names, the workflows and the rules of the three levels

Status: proposed, 2026-12-21
Spec: "Deploy commands: the deployer, the infrastructure and one deploy per app: design", `2026-12-21-deploy-commands.md`, kept out of git by D-31

**Before.** The commands, the stacks and the workflow were named as in D-32 and P-14; nothing fixed what an app's deploy command is called, what the stacks hold, or how a missing right is found without `just aws up` on the owner's machine.

**Decision.** Thirteen calls of the author, which the owner may overturn, that carry out D-48 and D-49. No approach other than those of D-49 is recorded for any of them. (a) The commands are named `just <zone> <verb>` (D-02): the infrastructure belongs to the zone `aws`, an app's deploy to the app's zone. (b) The stacks are `neo-<stage>-infra` and `neo-<stage>-server`, so that names say what each holds and every name starts `neo-<stage>-` (P-12). (c) In stage 1 the infrastructure stack holds the server's role and its log group, and the server stack holds the Lambda and its function URL: a stack with no resource cannot be deployed, nothing shared exists yet, and the role and the logs outlive a deploy of the server. Aurora, the VPC and the web bucket join the infrastructure stack in stage 4. (d) `up`, `down` and `server deploy` refuse to run with a profile or without the deployer's keys, so the same check holds in Actions and on the machine. (e) One workflow per command, each started by hand (D-40), in the environment `aws` when it needs AWS: `infrastructure-up.yml` "Infrastructure up", `infrastructure-down.yml` "Infrastructure down" and `deploy-server.yml` "Deploy server", and later `deploy-web.yml` and the three release workflows of D-42. (f) "Infrastructure down" asks for the stage name and stops unless it matches, because `down` deletes everything of the stage and a click on the wrong workflow must not do that. (g) `deployer-delete` refuses while either stack exists and says to run "Infrastructure down" first. (h) Missing rights (D-25) are found through Actions: the agent starts the workflow with `gh workflow run` and reads its log with `gh run view`, each run with the owner's say-so; the fix goes into `deployer.yaml`; the admin runs `deployer-create`; the agent starts the workflow again. The template is applied from the admin's machine, so a missing right needs no commit before the next run; a change to the CDK app does. (i) The web, desktop and Android deploys are recorded now and built with the apps. (j) The server stack finds the role and the log group by their fixed names, with no CloudFormation export, and every deploy uses `cdk deploy --exclusively`: an export would make a deploy of one stack pull in the other and would block replacing the role while the server uses it. (k) When the Lambda zip has not been built, the CDK app gives the server stack a placeholder; `up` and `down` never deploy the server stack, so the placeholder never reaches AWS, and `server deploy` builds the zip first. Without this, "Infrastructure up" and "Infrastructure down" would need Rust and a full build of the server. (l) `server deploy` does not check beforehand that the infrastructure stack exists, because the deployer user has no CloudFormation right of its own (D-32, I-13) and a check would need a role-assume helper back in `common.sh` for one message; when `cdk deploy` fails, the script adds one line to run "Infrastructure up" if `neo-<stage>-infra` does not exist yet. (m) `down` succeeds when a stack is already gone and says which one it skipped, so that it can be run again after a deletion that failed halfway.

**Agreed.** All three workflows share one concurrency group, `aws`, so two runs against AWS never overlap; GitHub keeps one pending run per group, so a second run queued behind a running one replaces the pending one. The deployer's CloudFormation rights name the two stacks exactly. The execution policy gains the delete actions that `down` uses, found against the account (D-25). The tests of the CDK app check that every named resource starts `neo-<stage>-` and every role has the boundary, for both stacks, and that the infrastructure stack holds no Lambda and the server stack no role and no log group.

**Done.** 2026-12-21: Tasks 1 to 4 of the plan "Deploy commands", `2026-12-21-deploy-commands.md`, kept out of git by D-31, built calls a to g and j to m, as the commits named under D-48 and D-49 show. Calls h and i are rules for later runs and for apps that do not exist yet. Not recorded: the delete actions of the execution policy that `down` needs are not yet found, because nothing has run against the real account.

2026-12-21: correction to the line above: call m is not built: down.sh relies on CDK to report an already-gone stack without failing, which is confirmed against the account in part B; if it does not hold, down.sh gains a check.

**Changed.** Nothing yet.

**Outcome.** 2026-12-21: `cdk destroy` treats a stack that is not deployed as success: the first run of Infrastructure down printed `neo-dev-server: not deployed, nothing to destroy`, then deleted `neo-dev-infra`. The architecture file and the skill `deploying-aws-infra` no longer call this to be confirmed.

2026-12-21: call (j) held on the first deploy of the server stack: `cdk deploy --exclusively` deployed that stack alone, and the Lambda was created with the role `neo-dev-server`, found by its fixed name. Call (h) was not needed, because no right was missing. `down` has not yet deleted a server stack that exists.

## D-55: Deploy server runs on the self-hosted runner on the owner's Mac

Status: decided, 2026-12-21

**Before.** The workflow Deploy server ran on `ubuntu-latest`: every run installed Rust, Node, Python and cargo-lambda and compiled the server from nothing (D-48, P-22). The self-hosted runner `neo-mac` was built for the macOS release, and no workflow used it (D-44, D-47).

**Decision.** The owner decided on 2026-12-21 that Deploy server runs on the self-hosted runner on the owner's Mac. The reason: the Mac keeps the Rust build between runs, so a deploy compiles only what changed, and nothing is installed per run. The cost: a deploy runs only while the owner runs `just runner-start`, and waits in the queue until then. Infrastructure up and Infrastructure down stay on `ubuntu-latest`, because they build no Rust. The author's calls are P-24. No other approach is recorded.

**Agreed.** The owner approved the design with the risk stated: a job on the runner runs as the owner's macOS user, so a build script or proc macro of a dependency could read the admin's AWS session in `~/.aws` and the `gh` tokens. The owner already builds the same code on the same Mac, so the risk added is small, but the rule that the admin's credentials never meet the deploy is kept by the scripts, which use only the deployer's keys, not by the machine. A separate macOS user for the runner is possible later.

**Done.** 2026-12-21: `.github/workflows/deploy-server.yml` asks for the label `neo-deploy`, checks the Mac's tools instead of installing them, and keeps the checkout between runs; `scripts/runner.sh` registers the label and clears the admin's profile, region and stage on start (P-24). Not run yet.

**Changed.** 2026-12-21: Infrastructure up, Infrastructure down and Validate run on the runner as well (D-57), which supersedes the part of this decision that kept Infrastructure up and down on `ubuntu-latest`.

**Outcome.** 2026-12-21: the first run of Deploy server on the runner passed in 33 seconds for the whole job. `cargo` found the server already built and finished in 0.1 seconds, because Validate had built the zip in the same checkout half a minute earlier, and no tool was installed: the reason of the decision held.

## P-24: Deploy server reaches the runner by the label neo-deploy, keeps its checkout, and the runner starts without the admin's profile

Status: proposed, 2026-12-21

**Before.** The runner `neo-mac` had one label, `neo-macos-release`, for the release workflow (P-21). `just runner-start` runs under just, which loads `.env`, so the runner and every job inherited the admin's `AWS_PROFILE`, `AWS_REGION` and `NEO_STAGE`, and `just server deploy` refuses while a profile is set (P-22).

**Decision.** The author's calls within D-55, which the owner may overturn. The runner gets a second label, `neo-deploy`, which Deploy server asks for; the release keeps `neo-macos-release`, so each workflow names what it is for. `scripts/runner.sh` registers both labels; the runner already registered got the new one through the GitHub API, without registering again. `just runner-start` unsets `AWS_PROFILE`, `AWS_DEFAULT_PROFILE`, `AWS_REGION`, `AWS_DEFAULT_REGION` and `NEO_STAGE` before it starts the runner, so a job takes the region and the stage from its GitHub environment. The checkout runs with `clean: false`, so `target/` and `node_modules/` stay as the build cache. The workflow checks the groups `base` and `infra` with `just deps-check` and installs nothing. The other approach was one label, `neo-mac`, for every workflow; it would have renamed the release's label that D-47 and P-21 record.

**Agreed.** Approved by the owner with D-55: the owner chose the label `neo-deploy`.

**Done.** 2026-12-21: built with D-55; `scripts/tests/runner.test.sh` case 8 checks that start clears the five variables and keeps the rest.

2026-12-21: start also clears `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` and `AWS_SESSION_TOKEN`, so no key a shell exported reaches a job; with `clean: false` the checkout also keeps whatever earlier runs left in ignored folders, which the trust of D-55 covers.

**Changed.** 2026-12-21: Infrastructure up and down ask for `neo-deploy` too, and Validate for a third label, `neo-validate` (P-25).

**Outcome.** 2026-12-21: Deploy server reached `neo-mac` by the label `neo-deploy`, the kept checkout gave it the finished build, and the check of `just server deploy` that refuses a profile passed, so the admin's profile did not reach the job.

2026-12-21: clearing the variables on start is not all that keeps the admin's profile out of a job. `just` loads the nearest `.env` at or above its justfile, and a job's checkout sits inside the project folder, under `github-runner/_work/`. The nearest one there is the runner's own `github-runner/.env`, which holds no AWS setting, so `just` in a job never reaches the admin's `.env` of the project folder. Without the runner's file a job would load the admin's `AWS_PROFILE`, and `up`, `down` and `server deploy` would refuse to run (P-22, call d): that fails safe, but it rests on the layout of the folders, not on this decision.

## D-57: Every workflow runs on the self-hosted runner on the owner's Mac

Status: decided, 2026-12-21

**Before.** Deploy server ran on the self-hosted runner on the owner's Mac (D-55). Validate, Infrastructure up and Infrastructure down ran on `ubuntu-latest`, and each run installed its tools: Node, Python, just, and for Validate Rust and cargo-lambda too.

**Decision.** The owner decided on 2026-12-21 that every GitHub Actions workflow of the repository runs on the self-hosted runner, at once. The reason: one machine with the tools and the build already in place, and nothing installed per run. The cost: no workflow runs while `just runner-start` is not running; a run waits in the queue until then. This supersedes the part of D-55 that kept Infrastructure up and Infrastructure down on GitHub's machines. The author's calls are P-25. No other approach is recorded.

**Agreed.** The owner approved the design with the risk of D-55 extended to every workflow: a job runs as the owner's macOS user and could read the admin's AWS session in `~/.aws` and the `gh` tokens.

**Done.** 2026-12-21: `validate.yml`, `infrastructure-up.yml` and `infrastructure-down.yml` ask for the runner's labels, check out with `clean: false` and check the Mac's tools with `just deps-check base` and `just deps-check infra`; `scripts/runner.sh` registers the label `neo-validate`, and the runner already registered got it through the GitHub API. Not run yet.

**Changed.** Nothing yet.

**Outcome.** 2026-12-21: the first run on the runner, Infrastructure up on commit 9b79378, failed at its first `run` step with exit code 126, before any AWS call. The runner lives in `github-runner/` inside the folder `NeO Gallery`, so the path of the script a step runs has a space, and bash got it as two words (`/Users/.../NeO: is a directory`). No workflow can pass on the runner until that is fixed.

2026-12-21: after the project folder was renamed `NeO_Gallery` (D-47), the next runs on the runner passed, all on commit 35e0dbb: Infrastructure up in 51 seconds, Validate in 61 and Deploy server in 33, each for the whole job. Infrastructure down has not run on the runner yet.

## P-25: The AWS workflows ask for neo-deploy and Validate for neo-validate

Status: proposed, 2026-12-21

**Before.** The runner had the labels `neo-macos-release` and `neo-deploy` (P-21, P-24). Only Deploy server asked for it.

**Decision.** The author's calls within D-57, which the owner may overturn. Infrastructure up and Infrastructure down ask for `neo-deploy`, as Deploy server does, because all three run with the deployer's keys. Validate asks for a third label, `neo-validate`, because it deploys nothing. Each of the three checks out with `clean: false` and replaces its install steps with `just deps-check base` and `just deps-check infra`, as Deploy server does (P-24). In Infrastructure down the check of the typed stage stays the first step, before the checkout. The other approach was one label for every workflow; it would make the label say nothing about the job.

**Agreed.** Approved by the owner with D-57: the owner approved the labels `neo-deploy` for the AWS workflows and `neo-validate` for Validate.

**Done.** 2026-12-21: built with D-57.

2026-12-21: `rust-toolchain.toml` lists the target `aarch64-unknown-linux-gnu`, which the removed install step of Validate used to add, so rustup adds it on a Mac that has never built the Lambda.

**Changed.** Nothing yet.

**Outcome.** 2026-12-21: Validate reached the runner by `neo-validate`, and Infrastructure up and Deploy server by `neo-deploy`; in each the step that checks the Mac's tools passed.

## D-62: The web version is a CDK stack of its own, deployed through the stage's CDK roles

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said: "**Two stacks per stage.** The infrastructure stack `neo-<stage>-infra` holds what outlives a deploy of the server; the server stack `neo-<stage>-server` holds the server. (D-49) `[decided]`" Its AWS table listed "S3 + CloudFront | hosting of the web version | with the web version (P-02, P-04) `[proposed]`", and it said that `just web deploy` (stage 4) is "recorded and not built, because those apps do not exist yet. (D-48, P-22)". The web version did not exist.

**Decision.** The owner decided on 2026-12-21, answering yes to question 2 of the spec, that the web version is a third CDK stack, `neo-<stage>-web`, deployed by `just web deploy` through CloudFormation and the stage's CDK roles, and that the deployer gets no new role. Two approaches were weighed for how the web version's files reach AWS. A, a stack of its own: the built site is a CDK asset, and CDK's bucket-deployment helper, a Lambda that CloudFormation runs, copies it into the hosting bucket; everything goes through the CDK roles, and the cost is that the helper needs a role, a log group and rights of its own in the execution policy and the boundary, found run by run. B, a direct upload: `aws s3 sync` into the bucket with one more role the deployer may assume; seconds per deploy and a short permission list, and I-13 would gain a fourth role. A was chosen. The reason: in D-49 the owner weighed the same two shapes for the server, noted that "the web deploy would work the same way", and turned B down. It changes the text "Two stacks per stage", which was marked `[decided]`; the owner confirmed that with the spec.

**Agreed.** The owner chose the stack of its own and no new role. What the stacks hold is the author's design, section 5 of the spec, approved with it, which the owner may overturn. The infrastructure stack gains what outlives a deploy: the hosting bucket `neo-<stage>-web-<account>-<region>`, private and read only by CloudFront through origin access control; the CloudFront distribution, HTTPS only, the cheapest price class, `index.html` as the root; the helper's role `neo-<stage>-web-deploy`, with the boundary, and its log group; and an output that names the site's address. The web stack holds only the bucket deployment, with the built site as its asset, and finds the bucket, the role and the log group by their fixed names, with no export (P-22). Every file is stored with `Cache-Control: no-cache`, so a deploy shows at once and nothing has to be invalidated in CloudFront. Deleting the stack empties the bucket. When the site is not built, the CDK app gives the stack a placeholder folder, as it does for the Lambda zip. `just web deploy` refuses without the deployer's keys, builds the core as WebAssembly, the types and the site, then deploys the web stack alone (`--exclusively`). `just aws down` deletes the web stack first, and `deployer-delete` refuses while any of the three stacks exists. CloudFront's rights are D-66. I-13 is unchanged.

**Done.** 2026-12-21: Task 11 of the plan "App Skeletons and Deploys", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31, on the branch `work/app-skeletons`: the CDK app has the third stack, `neo-<stage>-web` (`infrastructure/aws/app/lib/web-stack.ts`), which holds one bucket deployment of the built site, or of `placeholder-web/` when `apps/web/dist` has no `index.html`, with `Cache-Control: no-cache` on every file, pruning on and the files removed with the stack; it finds the bucket, the role and the log group by their names, with no export. The infrastructure stack gained the bucket, the distribution, the helper's role `neo-<stage>-web-deploy` with the boundary, its log group and the output `WebUrl`. With the feature flag `@aws-cdk/aws-s3-deployment:modernResource` of `cdk.json`, CDK's helper is one Node.js function with no layer, so the execution policy has no layer right; the web stack names that function `neo-<stage>-web-deploy`, like its role and log group, so that the rights name it exactly instead of `neo-<stage>-web-` and a star, which would also have matched the resources of a stage named `<stage>-web`. `infrastructure/aws/scripts/deploy-web.sh` deploys the web stack alone; `down.sh` destroys the web stack first and `deployer-delete.sh` refuses while it exists. `deployer.yaml` gained the web stack in the deploy role, the bucket, the helper's function, role and log group and the CloudFront statements (D-66) in the execution policy, and the helper's reads and writes in the boundary. Tested with `just aws test` and `just test-scripts`; never run against a real account. At that task the recipe `just web deploy` and its workflow were not built yet. 2026-12-21: Task 12 of the plan "App Skeletons and Deploys", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31: `just web deploy` (`apps/web/justfile`) is `_deployer-keys`, then `deploy-web.sh`, and never builds, so the site it deploys is the one built without the keys (it refuses when `apps/web/dist/index.html` is missing); its private `_deployer-keys` runs `deploy-web.sh --check`, which refuses a missing key, a profile or a `NEO_SERVER_URL` that does not start with `https://`. In the workflow the build runs in an earlier step, so that check comes after it; the workflow has its own step "Check the server address", before "Build the site", which refuses a `NEO_SERVER_URL` that does not start with `https://`, and the script checks it again before it deploys. The workflow "Deploy web" (`.github/workflows/deploy-web.yml`) is built like "Deploy server": label `neo-deploy`, environment and concurrency group `aws`; it fixes the build moment, builds the site with `NEO_SERVER_URL` from the repository variable and no keys, then deploys with them. Validate checks the `web` tools and runs `just build-web` after `just ci`. `scripts/tests/web-deploy.test.sh` pins the refusal before the build. Never run against a real account.

**Changed.** 2026-12-21: `just web deploy` builds nothing. The site is built in the workflow's step without the keys (`just build-web`), and the recipe only checks the keys and deploys `apps/web/dist`, which `deploy-web.sh` requires: a build in the keyed step would run Vite and its plugins with the keys in their environment.

2026-12-21: the review of the whole branch found two things in the text above. The *Decision* says the owner "noted" that the web deploy would work the same way as the server's; in D-49 that was the author's weighing of two shapes, and its lettering, A and B, differs from the lettering here, so it was not an owner's note. The *Agreed* says "I-13 is unchanged", which means that the deployer gets no fourth role; I-13 itself now names D-66's CloudFront exception.

**Outcome.** Nothing yet.

## D-66: CloudFront's rights cover every distribution of the account, a recorded exception to D-25

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said: "Permissions are exact from the first deploy: every action is listed and scoped, with no wildcards. The first deploys will fail until the list is complete, and each failure adds one action. (D-25) `[decided]`" and "Every resource a stack creates is named `neo-<stage>-...`, and the rights name each one exactly: a star stands only for a suffix that cannot be named in advance (a stack id, a change-set id, the objects in the asset bucket, the log streams), so one stage cannot touch another's resources. (P-12) `[proposed]`" No stack created a CloudFront resource.

**Decision.** The owner decided on 2026-12-21, answering yes to question 5 of the spec, that the execution policy's CloudFront statement covers every distribution of the account, as a recorded exception to D-25. The reason: a CloudFront distribution and an origin access control have no name in their ARN, only an id AWS picks, so the execution policy cannot name this stage's. That is unlike a stack's star, which follows an exact name, and it does not fit D-25 as written. No other approach is recorded.

**Agreed.** The exception sits under a comment of its own in `infrastructure/aws/permissions/deployer.yaml`. It is narrowed by a tag condition on the stage if CloudFront honours one for these actions, which the plan checks first. Every other right stays exact (D-25). The helper that copies the site into the bucket needs no CloudFront right, since nothing is invalidated (D-62).

**Done.** 2026-12-21: Task 11 of the plan "App Skeletons and Deploys", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31: the execution policy's CloudFront rights are five statements, each under a comment `# no resource scope: CloudFront`. The Service Authorization Reference for CloudFront lists `aws:RequestTag/${TagKey}` for `CreateDistribution` and `TagResource`, and `aws:ResourceTag/${TagKey}` on the distribution for `GetDistribution`, `GetDistributionConfig`, `UpdateDistribution`, `DeleteDistribution`, `ListTagsForResource`, `TagResource` and `UntagResource`; it lists no condition key for an origin access control, which has no tags. So creating a distribution needs the request tag `neo-stage` equal to the stage, tagging needs it too and refuses a distribution tagged for another stage, and the other distribution actions need the distribution's tag `neo-stage` to be the stage; the origin access control's actions are not narrowed. `scripts/tests/aws-permissions.test.sh` refuses a resource that ends in a star with no name before it outside those statements. Not tried against a real account.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-31: The server's secret is one Secrets Manager secret per stage, in the deployer template

Status: proposed, 2026-12-22

**Before.** The server held no secret. The stage's permanent part, `infrastructure/aws/permissions/deployer.yaml`, held the deployer user, the cut-down CDK bootstrap, the execution policy and the permissions boundary; the boundary let a stack's role write the server's logs and let the web version's helper copy the site in. The server's role `neo-<stage>-server` in the infrastructure stack could only write its logs, and the Lambda had no environment variable. The only value the builds read, `NEO_SERVER_URL`, is a GitHub repository variable (P-27).

**Decision.** The owner asked on 2026-12-22 for a place for the server's own secrets, for sign-in and keys later, and approved this design: one Secrets Manager secret per stage, named `neo-<stage>-server`, created with the empty value `{}`, which only the server may read, with its name, never a value, given to the Lambda; values never in git. It is a resource of the deployer template, not of a CDK stack. The reason: values entered by hand must outlive "Infrastructure down" and "Infrastructure up", and a secret deleted with a stack and made again would meet a name that Secrets Manager holds for 7 to 30 days after an ordinary delete. A secret in a CDK stack would go with "Infrastructure down" on both counts; no other place is recorded. The entry is proposed: the owner approved the design, and the plan records it as the author's.

**Agreed.** The template's resource `ServerSecret`, `AWS::SecretsManager::Secret`, `Name: neo-${Stage}-server`, `SecretString: '{}'`. The server's role gets `secretsmanager:GetSecretValue` on `arn:<partition>:secretsmanager:<region>:<account>:secret:neo-<stage>-server-??????`, where the six question marks are the six characters Secrets Manager adds to a secret's ARN, and the boundary allows exactly that action on that resource. Six question marks, not a star, because a star would also match the secret of a stage named `<stage>-server`, as the Secrets Manager User Guide warns (https://docs.aws.amazon.com/secretsmanager/latest/userguide/auth-and-access_iam-policies.html). The execution policy gains nothing, since CloudFormation creates the secret as the admin and the role's inline policy is already allowed. The Lambda gets the environment variable `NEO_SERVER_SECRET` with the secret's name. The server does not read it yet, and no recipe writes values: that comes with the first real secret. `NEO_SERVER_URL` stays a GitHub variable: it is public and the builds read it.

**Done.** 2026-12-22: Task 17a of the plan "App Skeletons and Deploys", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31, on the branch `work/app-skeletons`: `deployer.yaml` gained the secret and the boundary's statement `ServerReadsItsSecret`; `infrastructure/aws/app/lib/names.ts` gained the secret's name and ARN pattern, the infrastructure stack's server role an inline policy `read-secret`, and the server stack the variable `NEO_SERVER_SECRET`. The CloudFormation Template Reference, on the page of the `DeletionPolicy` attribute (https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-attribute-deletionpolicy.html), says "The default behavior of CloudFormation is to delete the secret with the ForceDeleteWithoutRecovery flag", so deleting the deployer stack frees the name at once and `deployer-delete.sh` makes no Secrets Manager call of its own; it says the secret is deleted with its values. Tested with `just aws test` and `just test-scripts`; never run against a real account.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
