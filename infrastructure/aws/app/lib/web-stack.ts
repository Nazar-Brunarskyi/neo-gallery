import { Fn, Stack, StackProps } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as s3deploy from 'aws-cdk-lib/aws-s3-deployment';
import { Construct } from 'constructs';
import { names } from './names';
import { synthesizer } from './synthesizer';

export interface WebStackProps extends Omit<StackProps, 'env' | 'synthesizer' | 'stackName'> {
  readonly stage: string;
  // The folder of the built site, holding `index.html` (what `just web build` makes).
  readonly webAsset: string;
}

// The web version's files: one bucket deployment that copies the site into the hosting bucket.
// The bucket, the helper's role and its log group belong to the infrastructure stack and are
// found by their fixed names: no export, no import.
export class WebStack extends Stack {
  constructor(scope: Construct, id: string, props: WebStackProps) {
    const n = names(props.stage);
    super(scope, id, { ...props, stackName: n.webStack, synthesizer: synthesizer(n) });

    const bucket = s3.Bucket.fromBucketName(this, 'WebBucket', Fn.sub(n.webBucket));
    // Not mutable: the rights are the role's own, set in the infrastructure stack.
    const role = iam.Role.fromRoleName(this, 'WebDeployRole', n.webDeploy, { mutable: false });
    const logGroup = logs.LogGroup.fromLogGroupName(this, 'WebDeployLogs', n.webDeploy);

    new s3deploy.BucketDeployment(this, 'Site', {
      sources: [s3deploy.Source.asset(props.webAsset)],
      destinationBucket: bucket,
      role,
      logGroup,
      // Every file is checked again on each visit, so a deploy shows at once and nothing has to
      // be invalidated in CloudFront.
      cacheControl: [s3deploy.CacheControl.noCache()],
      prune: true,
      retainOnDelete: false,
    });

    // The helper's function gets the exact name of its role, so that the execution policy names
    // it exactly instead of a name CloudFormation makes up (D-25). With the flag
    // @aws-cdk/aws-s3-deployment:modernResource of cdk.json it is a Node.js function with no layer.
    const functions = this.node.findAll().filter((c) => c instanceof lambda.CfnFunction);
    if (functions.length !== 1) {
      throw new Error(`The web stack should hold one function, the bucket deployment's; it holds ${functions.length}.`);
    }
    (functions[0] as lambda.CfnFunction).functionName = n.webDeploy;
  }
}
