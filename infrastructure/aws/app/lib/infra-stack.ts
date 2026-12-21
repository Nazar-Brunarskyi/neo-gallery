import { Arn, RemovalPolicy, Stack, StackProps } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as logs from 'aws-cdk-lib/aws-logs';
import { Construct } from 'constructs';
import { names } from './names';
import { synthesizer } from './synthesizer';

export interface InfraStackProps extends Omit<StackProps, 'env' | 'synthesizer' | 'stackName'> {
  readonly stage: string;
}

// What the server runs on: its role and its log group. The server stack finds both by their
// fixed names, so nothing is exported. Environment-agnostic: no account and no region.
export class InfraStack extends Stack {
  constructor(scope: Construct, id: string, props: InfraStackProps) {
    const n = names(props.stage);
    super(scope, id, { ...props, stackName: n.infra, synthesizer: synthesizer(n) });

    // A resource of its own, so that CDK adds no helper function to set the retention.
    const logGroup = new logs.LogGroup(this, 'ServerLogs', {
      logGroupName: n.server,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    // The rights are inline, so that CDK makes no separate policy resource.
    new iam.Role(this, 'ServerRole', {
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
              resources: [logGroup.logGroupArn],
            }),
          ],
        }),
      },
    });
  }
}
