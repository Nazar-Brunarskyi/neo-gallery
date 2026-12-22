import { Arn, CfnOutput, Fn, RemovalPolicy, Stack, StackProps, Tags } from 'aws-cdk-lib';
import * as cloudfront from 'aws-cdk-lib/aws-cloudfront';
import * as origins from 'aws-cdk-lib/aws-cloudfront-origins';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as s3 from 'aws-cdk-lib/aws-s3';
import { Construct } from 'constructs';
import { names } from './names';
import { synthesizer } from './synthesizer';

export interface InfraStackProps extends Omit<StackProps, 'env' | 'synthesizer' | 'stackName'> {
  readonly stage: string;
}

// What outlives a deploy: the server's role and log group, and the hosting of the web version
// (its bucket, the CloudFront distribution in front of it, and the role and log group of the
// helper that copies the site in). The server stack and the web stack find these by their fixed
// names, so nothing is exported. Environment-agnostic: no account and no region.
export class InfraStack extends Stack {
  constructor(scope: Construct, id: string, props: InfraStackProps) {
    const n = names(props.stage);
    super(scope, id, { ...props, stackName: n.infra, synthesizer: synthesizer(n) });
    const boundary = iam.ManagedPolicy.fromManagedPolicyArn(
      this,
      'Boundary',
      Arn.format({ service: 'iam', region: '', resource: 'policy', resourceName: n.boundary }, this),
    );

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
      permissionsBoundary: boundary,
      inlinePolicies: {
        'write-logs': new iam.PolicyDocument({
          statements: [
            new iam.PolicyStatement({
              actions: ['logs:CreateLogStream', 'logs:PutLogEvents'],
              resources: [logGroup.logGroupArn],
            }),
          ],
        }),
        // The secret belongs to the deployer template, so it outlives this stack; the role finds
        // it by its name. The boundary allows exactly this.
        'read-secret': new iam.PolicyDocument({
          statements: [
            new iam.PolicyStatement({
              actions: ['secretsmanager:GetSecretValue'],
              resources: [Fn.sub(n.serverSecretArns)],
            }),
          ],
        }),
      },
    });

    this.webHosting(n, boundary);
  }

  // The web version's hosting (D-62, D-63): a private bucket that only CloudFront reads, through
  // origin access control, at CloudFront's own address.
  private webHosting(n: ReturnType<typeof names>, boundary: iam.IManagedPolicy) {
    // Removed with the stack. The web stack empties it when it is deleted, so no helper function
    // is needed here to delete the objects.
    const bucket = new s3.Bucket(this, 'WebBucket', {
      bucketName: Fn.sub(n.webBucket),
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
      encryption: s3.BucketEncryption.S3_MANAGED,
      enforceSSL: true,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    const distribution = new cloudfront.Distribution(this, 'Web', {
      defaultBehavior: {
        origin: origins.S3BucketOrigin.withOriginAccessControl(bucket),
        viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
      },
      defaultRootObject: 'index.html',
      priceClass: cloudfront.PriceClass.PRICE_CLASS_100,
    });
    // A distribution has no name in its ARN: the execution policy tells this stage's apart by
    // this tag (D-66).
    Tags.of(distribution).add('neo-stage', n.stage);

    const logGroup = new logs.LogGroup(this, 'WebDeployLogs', {
      logGroupName: n.webDeploy,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    // The role of the helper that copies the site into the bucket: it reads the site's zip from the
    // asset bucket and lists, reads, writes and deletes in the hosting bucket. It reads the bucket's
    // tags before it empties the bucket, and without that right it keeps the files. It uploads with
    // single PUTs, never in parts. Inline, as above.
    new iam.Role(this, 'WebDeployRole', {
      roleName: n.webDeploy,
      assumedBy: new iam.ServicePrincipal('lambda.amazonaws.com'),
      permissionsBoundary: boundary,
      inlinePolicies: {
        'copy-the-site': new iam.PolicyDocument({
          statements: [
            new iam.PolicyStatement({
              actions: ['s3:GetObject'],
              resources: [Fn.sub(`arn:\${AWS::Partition}:s3:::${n.assetBucket}/*`)],
            }),
            new iam.PolicyStatement({
              actions: ['s3:ListBucket', 's3:GetBucketTagging'],
              resources: [bucket.bucketArn],
            }),
            new iam.PolicyStatement({
              actions: ['s3:GetObject', 's3:PutObject', 's3:DeleteObject'],
              resources: [bucket.arnForObjects('*')],
            }),
          ],
        }),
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

    // The site's address.
    new CfnOutput(this, 'WebUrl', { value: `https://${distribution.distributionDomainName}` });
  }
}
