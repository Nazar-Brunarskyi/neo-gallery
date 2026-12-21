import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { InfraStack } from '../lib/infra-stack';
import { names } from '../lib/names';
import { serverAsset } from '../lib/server-asset';
import { ServerStack } from '../lib/server-stack';

try {
  const stage = process.env.NEO_STAGE || 'dev';
  const n = names(stage);
  // No version report: it adds a resource whose condition lists region names.
  const app = new App({ analyticsReporting: false });
  new InfraStack(app, n.infra, { stage });
  new ServerStack(app, n.serverStack, {
    stage,
    serverAsset: serverAsset(
      process.env.NEO_SERVER_ASSET ||
        path.resolve(__dirname, '..', '..', '..', '..', 'target', 'lambda', 'neo-server'),
      path.resolve(__dirname, '..', 'placeholder-server'),
    ),
  });
  app.synth();
} catch (error) {
  console.error(error instanceof Error ? error.message : String(error));
  process.exit(1);
}
