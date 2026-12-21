import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { InfraStack } from '../lib/infra-stack';
import { names } from '../lib/names';

type Resource = { Type: string; Properties?: Record<string, any> };

function synth(stage: string) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
  try {
    const app = new App({ analyticsReporting: false, outdir });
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

describe('infrastructure stack, stage dev', () => {
  const { artifact, template, resources } = synth('dev');

  test('1: one role, neo-dev-server, under the boundary, writing only to its log group', () => {
    const roles = ofType(resources, 'AWS::IAM::Role');
    expect(roles).toHaveLength(1);
    const [role] = roles;
    expect(role.Properties?.RoleName).toBe('neo-dev-server');
    expect(JSON.stringify(role.Properties?.PermissionsBoundary)).toContain('policy/neo-dev-boundary');
    const statements = role.Properties?.Policies.flatMap((p: any) => p.PolicyDocument.Statement);
    expect(statements).toHaveLength(1);
    expect(statements[0].Action).toEqual(['logs:CreateLogStream', 'logs:PutLogEvents']);
    // The log group's own ARN already ends in ':*'; adding another would make ':*:*'.
    expect(JSON.stringify(statements[0].Resource)).not.toContain(':*:*');
    const logGroupId = Object.keys(resources).find((k) => resources[k].Type === 'AWS::Logs::LogGroup');
    // The resource is the log group's ARN alone: one entry, not '*'.
    expect(statements[0].Resource).toEqual({ 'Fn::GetAtt': [logGroupId, 'Arn'] });
  });

  test('2: one log group, neo-dev-server, with a retention', () => {
    const groups = ofType(resources, 'AWS::Logs::LogGroup');
    expect(groups).toHaveLength(1);
    expect(groups[0].Properties?.LogGroupName).toBe('neo-dev-server');
    expect(typeof groups[0].Properties?.RetentionInDays).toBe('number');
  });

  test('3: no function, no other resource type, no outputs and no exports', () => {
    expect(ofType(resources, 'AWS::Lambda::Function')).toHaveLength(0);
    for (const resource of Object.values(resources)) {
      expect(['AWS::IAM::Role', 'AWS::Logs::LogGroup', 'AWS::CDK::Metadata']).toContain(resource.Type);
    }
    expect(template.Outputs).toBeUndefined();
    expect(JSON.stringify(template)).not.toContain('Export');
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
    expect(ofType(resources, 'AWS::IAM::Role')[0].Properties?.RoleName).toBe('neo-prod-server');
    expect(ofType(resources, 'AWS::Logs::LogGroup')[0].Properties?.LogGroupName).toBe('neo-prod-server');
  });

  test('7: a stage that is not a stage name is refused', () => {
    for (const bad of ['', 'Dev', 'a'.repeat(21), 'dev_1', 'dev*']) {
      expect(() => names(bad)).toThrow(/not a stage name/);
    }
  });
});
