import { DefaultStackSynthesizer } from 'aws-cdk-lib';
import { names } from './names';

// Both stacks deploy through the stage's own CDK roles and asset bucket.
export function synthesizer(n: ReturnType<typeof names>): DefaultStackSynthesizer {
  return new DefaultStackSynthesizer({
    deployRoleArn: n.deployRoleArn,
    fileAssetPublishingRoleArn: n.filesRoleArn,
    cloudFormationExecutionRole: n.execRoleArn,
    fileAssetsBucketName: n.assetBucket,
    bootstrapStackVersionSsmParameter: n.versionParameter,
    generateBootstrapVersionRule: false,
  });
}
