import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { ServiceStack } from '../lib/service-stack';
import { names } from '../lib/names';

const fixture = path.join(__dirname, 'fixtures', 'server-asset');

type Resource = { Type: string; Properties?: Record<string, any> };

function synth(stage: string, serverAsset = fixture) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
  try {
    const app = new App({ analyticsReporting: false, outdir });
    const stack = new ServiceStack(app, names(stage).service, { stage, serverAsset });
    const artifact = app.synth().getStackByName(stack.stackName);
    const template = artifact.template; // read before the folder goes
    const resources: Record<string, Resource> = template.Resources ?? {};
    return { artifact, template, resources };
  } finally {
    fs.rmSync(outdir, { recursive: true, force: true });
  }
}

const ofType = (resources: Record<string, Resource>, type: string) =>
  Object.values(resources).filter((r) => r.Type === type);

describe('service stack, stage dev', () => {
  const { artifact, template, resources } = synth('dev');

  test('1: one Lambda function, neo-dev-server, provided.al2023, arm64, handler bootstrap', () => {
    const fns = ofType(resources, 'AWS::Lambda::Function');
    expect(fns).toHaveLength(1);
    expect(fns[0].Properties).toMatchObject({
      FunctionName: 'neo-dev-server',
      Runtime: 'provided.al2023',
      Architectures: ['arm64'],
      Handler: 'bootstrap',
    });
  });

  test('2: one function URL with no authentication', () => {
    const urls = ofType(resources, 'AWS::Lambda::Url');
    expect(urls).toHaveLength(1);
    expect(urls[0].Properties?.AuthType).toBe('NONE');
  });

  test('3: one log group, neo-dev-server, with a retention, and the function logs to it', () => {
    const groups = ofType(resources, 'AWS::Logs::LogGroup');
    expect(groups).toHaveLength(1);
    expect(groups[0].Properties?.LogGroupName).toBe('neo-dev-server');
    expect(typeof groups[0].Properties?.RetentionInDays).toBe('number');
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(fn.Properties?.LoggingConfig).toEqual({ LogGroup: { Ref: expect.any(String) } });
    const logGroupId = Object.keys(resources).find((k) => resources[k].Type === 'AWS::Logs::LogGroup');
    expect(fn.Properties?.LoggingConfig.LogGroup.Ref).toBe(logGroupId);
  });

  test('4: every role has the boundary neo-dev-boundary and a name starting neo-dev-', () => {
    const roles = ofType(resources, 'AWS::IAM::Role');
    expect(roles.length).toBeGreaterThan(0);
    for (const role of roles) {
      expect(JSON.stringify(role.Properties?.PermissionsBoundary)).toContain('policy/neo-dev-boundary');
      expect(role.Properties?.RoleName).toMatch(/^neo-dev-/);
      // The log group's own ARN already ends in ':*'; adding another would make ':*:*'.
      for (const policy of role.Properties?.Policies ?? []) {
        for (const statement of policy.PolicyDocument.Statement) {
          expect(JSON.stringify(statement.Resource)).not.toContain(':*');
        }
      }
    }
  });

  test('5: every nameable resource is named neo-dev-, and no other resource type exists', () => {
    const nameKey: Record<string, string> = {
      'AWS::Lambda::Function': 'FunctionName',
      'AWS::IAM::Role': 'RoleName',
      'AWS::Logs::LogGroup': 'LogGroupName',
    };
    const allowed = [
      ...Object.keys(nameKey),
      'AWS::Lambda::Url',
      'AWS::Lambda::Permission',
      'AWS::CDK::Metadata',
    ];
    for (const resource of Object.values(resources)) {
      expect(allowed).toContain(resource.Type);
      if (nameKey[resource.Type]) {
        expect(resource.Properties?.[nameKey[resource.Type]]).toMatch(/^neo-dev-/);
      }
    }
  });

  test('7: the manifest names the deploy role and the asset bucket of the stage', () => {
    expect(artifact.stackName).toBe('neo-dev-service');
    expect(artifact.assumeRoleArn).toBe('arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-deploy');
    expect(artifact.cloudFormationExecutionRoleArn).toBe(
      'arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-exec',
    );
    expect(artifact.bootstrapStackVersionSsmParameter).toBe('/neo/dev/cdk-bootstrap-version');
    expect(artifact.stackTemplateAssetObjectUrl).toContain(
      's3://neo-dev-cdk-assets-${AWS::AccountId}-${AWS::Region}/',
    );
  });

  test('8: the template holds no 12-digit account id and no region name', () => {
    const text = JSON.stringify(template);
    expect(text).not.toMatch(/(?<!\d)\d{12}(?!\d)/);
    expect(text).not.toMatch(/\b(?:us|eu|ap|sa|ca|me|af|il|mx)-[a-z]+-\d\b/);
    expect(text).not.toMatch(/\bcn-[a-z]+-\d\b|\bus-gov-[a-z]+-\d\b/);
  });
});

describe('service stack, other stages and bad input', () => {
  test('6: with stage prod the names start neo-prod-', () => {
    const { resources } = synth('prod');
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(fn.Properties?.FunctionName).toBe('neo-prod-server');
    for (const role of ofType(resources, 'AWS::IAM::Role')) {
      expect(role.Properties?.RoleName).toMatch(/^neo-prod-/);
    }
    expect(ofType(resources, 'AWS::Logs::LogGroup')[0].Properties?.LogGroupName).toBe('neo-prod-server');
  });

  test('9: a stage that is not a stage name is refused', () => {
    for (const bad of ['', 'Dev', 'a'.repeat(21), 'dev_1', 'dev*']) {
      expect(() => names(bad)).toThrow(/not a stage name/);
    }
  });

  test('10: an asset folder with no bootstrap file stops with a sentence that says to build', () => {
    expect(() => synth('dev', path.join(__dirname, 'fixtures'))).toThrow(/just server build/);
  });
});
