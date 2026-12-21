import * as fs from 'node:fs';
import * as path from 'node:path';
import { Arn, DefaultStackSynthesizer, RemovalPolicy, Stack, StackProps } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as logs from 'aws-cdk-lib/aws-logs';
import { Construct } from 'constructs';
import { names } from './names';

export interface ServiceStackProps extends Omit<StackProps, 'env' | 'synthesizer' | 'stackName'> {
  readonly stage: string;
  // The folder that holds the Lambda's `bootstrap` file (what `just server build` makes).
  readonly serverAsset: string;
}

// The skeleton of the account server: one Lambda, its public function URL, its log group and
// its role. Environment-agnostic: it names no account and no region.
export class ServiceStack extends Stack {
  constructor(scope: Construct, id: string, props: ServiceStackProps) {
    const n = names(props.stage);
    if (!fs.existsSync(path.join(props.serverAsset, 'bootstrap'))) {
      throw new Error(
        `The server is not built: there is no 'bootstrap' file in '${props.serverAsset}'. Run 'just server build' first.`,
      );
    }
    super(scope, id, {
      ...props,
      stackName: n.service,
      synthesizer: new DefaultStackSynthesizer({
        deployRoleArn: n.deployRoleArn,
        fileAssetPublishingRoleArn: n.filesRoleArn,
        cloudFormationExecutionRole: n.execRoleArn,
        fileAssetsBucketName: n.assetBucket,
        bootstrapStackVersionSsmParameter: n.versionParameter,
        generateBootstrapVersionRule: false,
      }),
    });

    // A resource of its own, so that CDK adds no helper function to set the retention.
    const logGroup = new logs.LogGroup(this, 'ServerLogs', {
      logGroupName: n.server,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    // The rights are inline, so that CDK makes no separate policy resource.
    const role = new iam.Role(this, 'ServerRole', {
      roleName: n.server,
      assumedBy: new iam.ServicePrincipal('lambda.amazonaws.com'),
      permissionsBoundary: iam.ManagedPolicy.fromManagedPolicyArn(
        this,
        'Boundary',
        Arn.format({ service: 'iam', region: '', resource: 'policy', resourceName: n.boundary }, this),
      ),
      inlinePolicies: {
        'write-logs': new iam.PolicyDocument({
          statements: [
            new iam.PolicyStatement({
              actions: ['logs:CreateLogStream', 'logs:PutLogEvents'],
              resources: [`${logGroup.logGroupArn}:*`],
            }),
          ],
        }),
      },
    });

    const server = new lambda.Function(this, 'Server', {
      functionName: n.server,
      runtime: lambda.Runtime.PROVIDED_AL2023,
      architecture: lambda.Architecture.ARM_64,
      handler: 'bootstrap',
      code: lambda.Code.fromAsset(props.serverAsset),
      role,
      logGroup,
    });

    // Public, with no AWS authentication: clients prove who they are with a sign-in token.
    server.addFunctionUrl({ authType: lambda.FunctionUrlAuthType.NONE });
  }
}
