import { CfnOutput, Stack, StackProps } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as logs from 'aws-cdk-lib/aws-logs';
import { Construct } from 'constructs';
import { names } from './names';
import { synthesizer } from './synthesizer';

export interface ServerStackProps extends Omit<StackProps, 'env' | 'synthesizer' | 'stackName'> {
  readonly stage: string;
  // The folder that holds the Lambda's `bootstrap` file (what `just server build` makes).
  readonly serverAsset: string;
}

// The account server: one Lambda and its public function URL. Its role and log group belong to
// the infrastructure stack and are found by their fixed names: no export, no import.
export class ServerStack extends Stack {
  constructor(scope: Construct, id: string, props: ServerStackProps) {
    const n = names(props.stage);
    super(scope, id, { ...props, stackName: n.serverStack, synthesizer: synthesizer(n) });

    const role = iam.Role.fromRoleName(this, 'ServerRole', n.server, { mutable: false });
    const logGroup = logs.LogGroup.fromLogGroupName(this, 'ServerLogs', n.server);

    const server = new lambda.Function(this, 'Server', {
      functionName: n.server,
      runtime: lambda.Runtime.PROVIDED_AL2023,
      architecture: lambda.Architecture.ARM_64,
      handler: 'bootstrap',
      code: lambda.Code.fromAsset(props.serverAsset),
      role,
      logGroup,
      // The name of the server's secret, never a value: the secret is in permissions/deployer.yaml.
      environment: { NEO_SERVER_SECRET: n.serverSecret },
    });

    // Public, with no AWS authentication: clients prove who they are with a sign-in token.
    // No `cors` here: the server answers the cross-origin header of each route itself, so the
    // function URL's own CORS layer would add a second one.
    const url = server.addFunctionUrl({ authType: lambda.FunctionUrlAuthType.NONE });

    // The address clients call. It ends in a slash.
    new CfnOutput(this, 'ServerUrl', { value: url.url });
  }
}
