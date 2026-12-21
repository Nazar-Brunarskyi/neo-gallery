import * as path from 'node:path';
import { App } from 'aws-cdk-lib';
import { names } from '../lib/names';
import { ServiceStack } from '../lib/service-stack';

try {
  const stage = process.env.NEO_STAGE || 'dev';
  // No version report: it adds a resource whose condition lists region names.
  const app = new App({ analyticsReporting: false });
  new ServiceStack(app, names(stage).service, {
    stage,
    serverAsset:
      process.env.NEO_SERVER_ASSET ||
      path.resolve(__dirname, '..', '..', '..', '..', 'target', 'lambda', 'neo-server'),
  });
  app.synth();
} catch (error) {
  console.error(error instanceof Error ? error.message : String(error));
  process.exit(1);
}
