import * as fs from 'node:fs';
import * as path from 'node:path';

// The feature flags of cdk.json, which `cdk synth` and `cdk deploy` apply and a bare `new App()`
// does not: with them a test reads the template that is deployed. The flag
// @aws-cdk/aws-s3-deployment:modernResource, for one, changes the web stack's helper.
export const cdkContext: Record<string, unknown> = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'cdk.json'), 'utf8'),
).context;
