import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { CloudFormationStackArtifact } from 'aws-cdk-lib/cx-api';
import { InfraStack } from '../lib/infra-stack';
import { cdkContext } from './cdk-context';
import { names } from '../lib/names';
import { ServerStack } from '../lib/server-stack';
import { WebStack } from '../lib/web-stack';

describe('the three stacks in one app, as bin/app.ts builds them', () => {
  test('1: no stack depends on another', () => {
    const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
    try {
      const n = names('dev');
      const app = new App({ analyticsReporting: false, outdir, context: cdkContext });
      new InfraStack(app, n.infra, { stage: 'dev' });
      new ServerStack(app, n.serverStack, {
        stage: 'dev',
        serverAsset: path.join(__dirname, '..', 'placeholder-server'),
      });
      new WebStack(app, n.webStack, {
        stage: 'dev',
        webAsset: path.join(__dirname, '..', 'placeholder-web'),
      });
      const assembly = app.synth();
      for (const name of [n.infra, n.serverStack, n.webStack]) {
        // The asset manifest the stack publishes through is not a stack: only stacks count.
        const stacks = assembly
          .getStackByName(name)
          .dependencies.filter((d) => d instanceof CloudFormationStackArtifact);
        expect(stacks).toEqual([]);
      }
    } finally {
      fs.rmSync(outdir, { recursive: true, force: true });
    }
  });
});
