// Every name the app uses, from one place. They are the names that
// permissions/deployer.yaml creates and allows: a stack that uses any other name is refused.
// The account, the region and the partition stay CloudFormation placeholders (I-14).

const STAGE_PATTERN = /^[a-z0-9-]{1,20}$/;

export function names(stage: string) {
  if (!STAGE_PATTERN.test(stage)) {
    throw new Error(
      `NEO_STAGE '${stage}' is not a stage name: use 1 to 20 characters from a-z, 0-9 and -.`,
    );
  }
  const prefix = `neo-${stage}`;
  const iam = (name: string) => `arn:\${AWS::Partition}:iam::\${AWS::AccountId}:role/${name}`;
  return {
    stage,
    infra: `${prefix}-infra`,
    serverStack: `${prefix}-server`,
    // The Lambda function, its role and its log group share one name.
    server: `${prefix}-server`,
    // The server's secret, which permissions/deployer.yaml creates, and every ARN it can have:
    // Secrets Manager ends a secret's ARN in a hyphen and six characters of its own, which the six
    // question marks match exactly. A star would also match the secret of a stage named
    // `${stage}-server`.
    serverSecret: `${prefix}-server`,
    serverSecretArns: `arn:\${AWS::Partition}:secretsmanager:\${AWS::Region}:\${AWS::AccountId}:secret:${prefix}-server-??????`,
    // The web version: its stack, its hosting bucket, and the role, log group and function of the
    // helper that copies the site into the bucket, which share one name.
    webStack: `${prefix}-web`,
    webBucket: `${prefix}-web-\${AWS::AccountId}-\${AWS::Region}`,
    webDeploy: `${prefix}-web-deploy`,
    boundary: `${prefix}-boundary`,
    boundaryArn: `arn:\${AWS::Partition}:iam::\${AWS::AccountId}:policy/${prefix}-boundary`,
    deployRoleArn: iam(`${prefix}-cdk-deploy`),
    filesRoleArn: iam(`${prefix}-cdk-files`),
    execRoleArn: iam(`${prefix}-cdk-exec`),
    assetBucket: `${prefix}-cdk-assets-\${AWS::AccountId}-\${AWS::Region}`,
    versionParameter: `/neo/${stage}/cdk-bootstrap-version`,
  };
}
