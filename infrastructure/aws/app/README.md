# CDK app

Not created yet. Create it with `pnpm dlx aws-cdk init app --language typescript` in this folder.

It must describe two stacks:

- **service**: the account server (Lambda), the database (DynamoDB), sign-in (Cognito), hosting of the web version (S3 + CloudFront);
- **storage**: the bucket, CORS, the role for temporary access. Deployed on its own, in any account.
