import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { InfraStack } from '../lib/infra-stack';
import { cdkContext } from './cdk-context';
import { names } from '../lib/names';

type Resource = { Type: string; Properties?: Record<string, any>; DeletionPolicy?: string };

function synth(stage: string) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
  try {
    const app = new App({ analyticsReporting: false, outdir, context: cdkContext });
    const stack = new InfraStack(app, names(stage).infra, { stage });
    const artifact = app.synth().getStackByName(stack.stackName);
    const template = artifact.template;
    const resources: Record<string, Resource> = template.Resources ?? {};
    return { artifact, template, resources };
  } finally {
    fs.rmSync(outdir, { recursive: true, force: true });
  }
}

const ofType = (resources: Record<string, Resource>, type: string) =>
  Object.values(resources).filter((r) => r.Type === type);

const roleNamed = (resources: Record<string, Resource>, name: string) =>
  ofType(resources, 'AWS::IAM::Role').find((r) => r.Properties?.RoleName === name);
const statementsOf = (role: Resource | undefined) =>
  (role?.Properties?.Policies ?? []).flatMap((p: any) => p.PolicyDocument.Statement);
const asList = (value: unknown) => (Array.isArray(value) ? value : [value]);

describe('infrastructure stack, stage dev', () => {
  const { artifact, template, resources } = synth('dev');

  test('1: the role neo-dev-server, under the boundary, writing only to its log group and reading only its secret', () => {
    expect(ofType(resources, 'AWS::IAM::Role')).toHaveLength(2);
    const role = roleNamed(resources, 'neo-dev-server');
    expect(role).toBeDefined();
    expect(JSON.stringify(role?.Properties?.PermissionsBoundary)).toContain('policy/neo-dev-boundary');
    const statements = statementsOf(role);
    expect(statements).toHaveLength(2);
    const logs = statements.find((s: any) => asList(s.Action).includes('logs:PutLogEvents'));
    expect(logs.Action).toEqual(['logs:CreateLogStream', 'logs:PutLogEvents']);
    // The log group's own ARN already ends in ':*'; adding another would make ':*:*'.
    expect(JSON.stringify(logs.Resource)).not.toContain(':*:*');
    const logGroupId = Object.keys(resources).find(
      (k) => resources[k].Type === 'AWS::Logs::LogGroup' && resources[k].Properties?.LogGroupName === 'neo-dev-server',
    );
    // The resource is the log group's ARN alone: one entry, not '*'.
    expect(logs.Resource).toEqual({ 'Fn::GetAtt': [logGroupId, 'Arn'] });
  });

  test('1b: the server role may only read the secret neo-dev-server, by the ARN pattern the boundary allows', () => {
    const statements = statementsOf(roleNamed(resources, 'neo-dev-server'));
    const secret = statements.filter((s: any) =>
      asList(s.Action).some((a: string) => a.startsWith('secretsmanager:')),
    );
    expect(secret).toHaveLength(1);
    expect(secret[0].Effect).toBe('Allow');
    expect(asList(secret[0].Action)).toEqual(['secretsmanager:GetSecretValue']);
    // A secret's ARN ends in a hyphen and six characters Secrets Manager picks: six question marks
    // match exactly those. A star would also match the secret of a stage named dev-server
    // (neo-dev-server-server-AbCdEf). Partition, region and account stay placeholders (I-14).
    expect(secret[0].Resource).toEqual({
      'Fn::Sub': 'arn:${AWS::Partition}:secretsmanager:${AWS::Region}:${AWS::AccountId}:secret:neo-dev-server-??????',
    });
    expect(JSON.stringify(secret[0].Resource)).not.toContain('*');
    expect(ofType(resources, 'AWS::SecretsManager::Secret')).toHaveLength(0);
  });

  test('2: two log groups, neo-dev-server and neo-dev-web-deploy, each with a retention', () => {
    const groups = ofType(resources, 'AWS::Logs::LogGroup');
    expect(groups.map((g) => g.Properties?.LogGroupName).sort()).toEqual(['neo-dev-server', 'neo-dev-web-deploy']);
    for (const group of groups) {
      expect(typeof group.Properties?.RetentionInDays).toBe('number');
    }
  });

  test('3: no function, no other resource type, one output and no exports', () => {
    expect(ofType(resources, 'AWS::Lambda::Function')).toHaveLength(0);
    const allowed = [
      'AWS::IAM::Role',
      'AWS::Logs::LogGroup',
      'AWS::S3::Bucket',
      'AWS::S3::BucketPolicy',
      'AWS::CloudFront::Distribution',
      'AWS::CloudFront::OriginAccessControl',
      'AWS::CDK::Metadata',
    ];
    for (const resource of Object.values(resources)) {
      expect(allowed).toContain(resource.Type);
    }
    expect(Object.keys(template.Outputs ?? {})).toEqual(['WebUrl']);
    expect(JSON.stringify(template)).not.toContain('Export');
  });

  test('3b: one private hosting bucket, neo-dev-web-<account>-<region>, encrypted, removed with the stack', () => {
    const buckets = ofType(resources, 'AWS::S3::Bucket');
    expect(buckets).toHaveLength(1);
    const [bucket] = buckets;
    expect(bucket.Properties?.BucketName).toEqual({ 'Fn::Sub': 'neo-dev-web-${AWS::AccountId}-${AWS::Region}' });
    expect(bucket.Properties?.PublicAccessBlockConfiguration).toEqual({
      BlockPublicAcls: true,
      BlockPublicPolicy: true,
      IgnorePublicAcls: true,
      RestrictPublicBuckets: true,
    });
    expect(JSON.stringify(bucket.Properties?.BucketEncryption)).toContain('AES256');
    expect(bucket.DeletionPolicy).toBe('Delete');
  });

  test('3c: the bucket policy refuses requests without TLS and lets only the distribution read', () => {
    const policies = ofType(resources, 'AWS::S3::BucketPolicy');
    expect(policies).toHaveLength(1);
    const statements: any[] = policies[0].Properties?.PolicyDocument.Statement;
    const denies = statements.filter((s) => s.Effect === 'Deny');
    expect(denies).toHaveLength(1);
    expect(denies[0].Condition).toEqual({ Bool: { 'aws:SecureTransport': 'false' } });
    const allows = statements.filter((s) => s.Effect === 'Allow');
    expect(allows).toHaveLength(1);
    expect(allows[0].Principal).toEqual({ Service: 'cloudfront.amazonaws.com' });
    expect(allows[0].Action).toBe('s3:GetObject');
    const distributionId = Object.keys(resources).find((k) => resources[k].Type === 'AWS::CloudFront::Distribution');
    const sourceArn = JSON.stringify(allows[0].Condition?.StringEquals?.['AWS:SourceArn']);
    expect(sourceArn).toContain('distribution/');
    expect(sourceArn).toContain(`"Ref":"${distributionId}"`);
  });

  test('3d: one distribution: index.html at the root, HTTPS only, the cheapest price class, the stage tag', () => {
    const distributions = ofType(resources, 'AWS::CloudFront::Distribution');
    expect(distributions).toHaveLength(1);
    const config = distributions[0].Properties?.DistributionConfig;
    expect(config.DefaultRootObject).toBe('index.html');
    expect(config.DefaultCacheBehavior.ViewerProtocolPolicy).toBe('redirect-to-https');
    expect(config.PriceClass).toBe('PriceClass_100');
    expect(distributions[0].Properties?.Tags).toEqual([{ Key: 'neo-stage', Value: 'dev' }]);
    const oacs = ofType(resources, 'AWS::CloudFront::OriginAccessControl');
    expect(oacs).toHaveLength(1);
    const oacId = Object.keys(resources).find((k) => resources[k].Type === 'AWS::CloudFront::OriginAccessControl');
    expect(JSON.stringify(config.Origins)).toContain(`"Fn::GetAtt":["${oacId}","Id"]`);
  });

  test('3e: the role neo-dev-web-deploy, for Lambda, under the boundary, with exact rights and no star action', () => {
    const role = roleNamed(resources, 'neo-dev-web-deploy');
    expect(role).toBeDefined();
    expect(JSON.stringify(role?.Properties?.AssumeRolePolicyDocument)).toContain('lambda.amazonaws.com');
    expect(JSON.stringify(role?.Properties?.PermissionsBoundary)).toContain('policy/neo-dev-boundary');
    const statements = statementsOf(role);
    const actions = statements.flatMap((s: any) => asList(s.Action));
    for (const action of actions) {
      expect(action).not.toContain('*');
    }
    for (const statement of statements) {
      expect(statement.Resource).not.toBe('*');
    }
    expect(actions.sort()).toEqual(
      [
        's3:GetObject',
        's3:ListBucket',
        's3:GetBucketTagging',
        's3:GetObject',
        's3:PutObject',
        's3:DeleteObject',
        'logs:CreateLogStream',
        'logs:PutLogEvents',
      ].sort(),
    );
    const bucketId = Object.keys(resources).find((k) => resources[k].Type === 'AWS::S3::Bucket');
    const logGroupId = Object.keys(resources).find(
      (k) => resources[k].Properties?.LogGroupName === 'neo-dev-web-deploy',
    );
    const resourceOf = (action: string) =>
      statements.filter((s: any) => asList(s.Action).includes(action)).map((s: any) => s.Resource);
    for (const action of ['s3:ListBucket', 's3:GetBucketTagging']) {
      expect(resourceOf(action)).toEqual([{ 'Fn::GetAtt': [bucketId, 'Arn'] }]);
    }
    const objects = { 'Fn::Join': ['', [{ 'Fn::GetAtt': [bucketId, 'Arn'] }, '/*']] };
    for (const action of ['s3:PutObject', 's3:DeleteObject']) {
      expect(resourceOf(action)).toEqual([objects]);
    }
    expect(resourceOf('s3:GetObject')).toEqual([
      { 'Fn::Sub': 'arn:${AWS::Partition}:s3:::neo-dev-cdk-assets-${AWS::AccountId}-${AWS::Region}/*' },
      objects,
    ]);
    expect(resourceOf('logs:PutLogEvents')).toEqual([{ 'Fn::GetAtt': [logGroupId, 'Arn'] }]);
  });

  test('3f: the output WebUrl is the HTTPS address of the distribution', () => {
    const value = JSON.stringify(template.Outputs?.WebUrl?.Value);
    expect(value).toContain('https://');
    expect(value).toContain('DomainName');
  });

  test('4: the manifest names the stack and the deploy role and asset bucket of the stage', () => {
    expect(artifact.stackName).toBe('neo-dev-infra');
    expect(artifact.assumeRoleArn).toBe('arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-deploy');
    expect(artifact.cloudFormationExecutionRoleArn).toBe(
      'arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-exec',
    );
    expect(artifact.bootstrapStackVersionSsmParameter).toBe('/neo/dev/cdk-bootstrap-version');
    expect(artifact.stackTemplateAssetObjectUrl).toContain(
      's3://neo-dev-cdk-assets-${AWS::AccountId}-${AWS::Region}/',
    );
  });

  test('5: the template holds no 12-digit account id and no region name', () => {
    const text = JSON.stringify(template);
    expect(text).not.toMatch(/(?<!\d)\d{12}(?!\d)/);
    expect(text).not.toMatch(/\b(?:us|eu|ap|sa|ca|me|af|il|mx)-[a-z]+-\d\b/);
    expect(text).not.toMatch(/\bcn-[a-z]+-\d\b|\bus-gov-[a-z]+-\d\b/);
  });
});

describe('infrastructure stack, other stages and bad input', () => {
  test('6: with stage prod the names start neo-prod-', () => {
    const { resources, artifact } = synth('prod');
    expect(artifact.stackName).toBe('neo-prod-infra');
    expect(roleNamed(resources, 'neo-prod-server')).toBeDefined();
    expect(JSON.stringify(statementsOf(roleNamed(resources, 'neo-prod-server')))).toContain(
      ':secret:neo-prod-server-??????',
    );
    expect(roleNamed(resources, 'neo-prod-web-deploy')).toBeDefined();
    expect(ofType(resources, 'AWS::Logs::LogGroup').map((g) => g.Properties?.LogGroupName).sort()).toEqual([
      'neo-prod-server',
      'neo-prod-web-deploy',
    ]);
    expect(ofType(resources, 'AWS::S3::Bucket')[0].Properties?.BucketName).toEqual({
      'Fn::Sub': 'neo-prod-web-${AWS::AccountId}-${AWS::Region}',
    });
    expect(ofType(resources, 'AWS::CloudFront::Distribution')[0].Properties?.Tags).toEqual([
      { Key: 'neo-stage', Value: 'prod' },
    ]);
  });

  test('7: a stage that is not a stage name is refused', () => {
    for (const bad of ['', 'Dev', 'a'.repeat(21), 'dev_1', 'dev*']) {
      expect(() => names(bad)).toThrow(/not a stage name/);
    }
  });
});
