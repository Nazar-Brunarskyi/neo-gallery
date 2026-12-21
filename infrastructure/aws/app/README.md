# CDK app

Not created yet. Create it with `pnpm dlx aws-cdk init app --language typescript` in this folder.

It must describe one stack:

- **service**: the account server (Lambda), the database (Aurora Serverless v2 PostgreSQL), sign-in (Cognito), hosting of the web version (S3 + CloudFront).

There is no storage stack: a storage bucket is created by hand (D-33).
