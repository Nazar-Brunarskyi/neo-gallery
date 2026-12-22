import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { names } from '../lib/names';
import { ServerStack } from '../lib/server-stack';

const placeholder = path.join(__dirname, '..', 'placeholder-server');

type Resource = { Type: string; Properties?: Record<string, any> };

function synth(stage: string) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
  try {
    const app = new App({ analyticsReporting: false, outdir });
    const stack = new ServerStack(app, names(stage).serverStack, { stage, serverAsset: placeholder });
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

describe('server stack, stage dev', () => {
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

  test('2: the function finds its role and its log group by their fixed names', () => {
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(JSON.stringify(fn.Properties?.Role)).toMatch(/:role\/neo-dev-server"/);
    expect(fn.Properties?.LoggingConfig).toEqual({ LogGroup: 'neo-dev-server' });
  });

  test('2b: the function gets the name of its secret, neo-dev-server, as NEO_SERVER_SECRET, and no other variable', () => {
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(fn.Properties?.Environment).toEqual({ Variables: { NEO_SERVER_SECRET: 'neo-dev-server' } });
  });

  test('3: one function URL with no authentication', () => {
    const urls = ofType(resources, 'AWS::Lambda::Url');
    expect(urls).toHaveLength(1);
    expect(urls[0].Properties?.AuthType).toBe('NONE');
  });

  test('4: no role, no log group and no import from the infrastructure stack', () => {
    expect(ofType(resources, 'AWS::IAM::Role')).toHaveLength(0);
    expect(ofType(resources, 'AWS::Logs::LogGroup')).toHaveLength(0);
    expect(JSON.stringify(template)).not.toContain('Fn::ImportValue');
  });

  test('4b: the output ServerUrl holds the function URL, and the URL has no CORS property of its own', () => {
    expect(template.Outputs?.ServerUrl).toBeDefined();
    expect(Object.keys(template.Outputs)).toEqual(['ServerUrl']);
    expect(JSON.stringify(template.Outputs.ServerUrl.Value)).toContain('FunctionUrl');
    const [url] = ofType(resources, 'AWS::Lambda::Url');
    expect(url.Properties).not.toHaveProperty('Cors');
  });

  test('5: every nameable resource is named neo-dev-, and no other resource type exists', () => {
    const allowed = ['AWS::Lambda::Function', 'AWS::Lambda::Url', 'AWS::Lambda::Permission', 'AWS::CDK::Metadata'];
    for (const resource of Object.values(resources)) {
      expect(allowed).toContain(resource.Type);
    }
    expect(ofType(resources, 'AWS::Lambda::Function')[0].Properties?.FunctionName).toMatch(/^neo-dev-/);
  });

  test('6: the manifest names the stack and the deploy role and asset bucket of the stage', () => {
    expect(artifact.stackName).toBe('neo-dev-server');
    expect(artifact.assumeRoleArn).toBe('arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-deploy');
    expect(artifact.cloudFormationExecutionRoleArn).toBe(
      'arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-dev-cdk-exec',
    );
    expect(artifact.bootstrapStackVersionSsmParameter).toBe('/neo/dev/cdk-bootstrap-version');
    expect(artifact.stackTemplateAssetObjectUrl).toContain(
      's3://neo-dev-cdk-assets-${AWS::AccountId}-${AWS::Region}/',
    );
  });

  test('7: the template holds no 12-digit account id and no region name', () => {
    const text = JSON.stringify(template);
    expect(text).not.toMatch(/(?<!\d)\d{12}(?!\d)/);
    expect(text).not.toMatch(/\b(?:us|eu|ap|sa|ca|me|af|il|mx)-[a-z]+-\d\b/);
    expect(text).not.toMatch(/\bcn-[a-z]+-\d\b|\bus-gov-[a-z]+-\d\b/);
  });
});

describe('server stack, stage prod', () => {
  test('8: the names start neo-prod-', () => {
    const { resources, artifact } = synth('prod');
    expect(artifact.stackName).toBe('neo-prod-server');
    expect(ofType(resources, 'AWS::Lambda::Function')[0].Properties?.FunctionName).toBe('neo-prod-server');
    expect(JSON.stringify(ofType(resources, 'AWS::Lambda::Function')[0].Properties?.Role)).toMatch(
      /:role\/neo-prod-server"/,
    );
    expect(ofType(resources, 'AWS::Lambda::Function')[0].Properties?.Environment).toEqual({
      Variables: { NEO_SERVER_SECRET: 'neo-prod-server' },
    });
  });
});
