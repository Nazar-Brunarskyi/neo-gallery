import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { cdkContext } from './cdk-context';
import { names } from '../lib/names';
import { WebStack } from '../lib/web-stack';

const placeholder = path.join(__dirname, '..', 'placeholder-web');

type Resource = { Type: string; Properties?: Record<string, any> };

function synth(stage: string) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
  try {
    const app = new App({ analyticsReporting: false, outdir, context: cdkContext });
    const stack = new WebStack(app, names(stage).webStack, { stage, webAsset: placeholder });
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

describe('web stack, stage dev', () => {
  const { artifact, template, resources } = synth('dev');

  test('1: one bucket deployment into the hosting bucket, found by its exact name', () => {
    const deployments = ofType(resources, 'Custom::CDKBucketDeployment');
    expect(deployments).toHaveLength(1);
    expect(deployments[0].Properties?.DestinationBucketName).toEqual({
      'Fn::Sub': 'neo-dev-web-${AWS::AccountId}-${AWS::Region}',
    });
  });

  test('2: every file is stored with Cache-Control: no-cache, pruning is on, and the files go with the stack', () => {
    const [deployment] = ofType(resources, 'Custom::CDKBucketDeployment');
    expect(deployment.Properties?.SystemMetadata).toEqual({ 'cache-control': 'no-cache' });
    expect(deployment.Properties?.Prune).toBe(true);
    expect(deployment.Properties?.RetainOnDelete).toBe(false);
  });

  test('3: the helper function uses the role and the log group neo-dev-web-deploy, found by name', () => {
    const fns = ofType(resources, 'AWS::Lambda::Function');
    expect(fns).toHaveLength(1);
    expect(JSON.stringify(fns[0].Properties?.Role)).toMatch(/:role\/neo-dev-web-deploy"/);
    expect(fns[0].Properties?.LoggingConfig).toEqual({ LogGroup: 'neo-dev-web-deploy' });
  });

  test('4: the helper function is named neo-dev-web-deploy, so the rights name it exactly, and it has no layer', () => {
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(fn.Properties?.FunctionName).toBe('neo-dev-web-deploy');
    expect(fn.Properties).not.toHaveProperty('Layers');
    expect(ofType(resources, 'AWS::Lambda::LayerVersion')).toHaveLength(0);
  });

  test('5: no role, no policy, no log group and no import from the infrastructure stack', () => {
    expect(ofType(resources, 'AWS::IAM::Role')).toHaveLength(0);
    expect(ofType(resources, 'AWS::IAM::Policy')).toHaveLength(0);
    expect(ofType(resources, 'AWS::Logs::LogGroup')).toHaveLength(0);
    expect(JSON.stringify(template)).not.toContain('Fn::ImportValue');
  });

  test('6: no other resource type exists, and no outputs', () => {
    const allowed = [
      'Custom::CDKBucketDeployment',
      'AWS::Lambda::Function',
      'AWS::CDK::Metadata',
    ];
    for (const resource of Object.values(resources)) {
      expect(allowed).toContain(resource.Type);
    }
    expect(template.Outputs).toBeUndefined();
  });

  test('7: the manifest names the stack and the deploy role and asset bucket of the stage', () => {
    expect(artifact.stackName).toBe('neo-dev-web');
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

describe('web stack, stage prod', () => {
  test('9: the names start neo-prod-', () => {
    const { resources, artifact } = synth('prod');
    expect(artifact.stackName).toBe('neo-prod-web');
    const [fn] = ofType(resources, 'AWS::Lambda::Function');
    expect(fn.Properties?.FunctionName).toBe('neo-prod-web-deploy');
    expect(JSON.stringify(fn.Properties?.Role)).toMatch(/:role\/neo-prod-web-deploy"/);
    expect(ofType(resources, 'Custom::CDKBucketDeployment')[0].Properties?.DestinationBucketName).toEqual({
      'Fn::Sub': 'neo-prod-web-${AWS::AccountId}-${AWS::Region}',
    });
  });
});
