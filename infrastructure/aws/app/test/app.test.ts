import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { CloudFormationStackArtifact } from 'aws-cdk-lib/cx-api';
import { InfraStack } from '../lib/infra-stack';
import { names } from '../lib/names';
import { ServerStack } from '../lib/server-stack';

describe('both stacks in one app, as bin/app.ts builds them', () => {
  test('1: neither stack depends on the other', () => {
    const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-cdk-test-'));
    try {
      const n = names('dev');
      const app = new App({ analyticsReporting: false, outdir });
      new InfraStack(app, n.infra, { stage: 'dev' });
      new ServerStack(app, n.serverStack, {
        stage: 'dev',
        serverAsset: path.join(__dirname, '..', 'placeholder-server'),
      });
      const assembly = app.synth();
      for (const name of [n.infra, n.serverStack]) {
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
