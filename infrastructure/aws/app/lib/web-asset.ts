import * as fs from 'node:fs';
import * as path from 'node:path';

// The folder of the site to upload: the built one when it holds `index.html`, else the
// placeholder, so that `cdk synth` works with no web build.
export function webAsset(built: string, placeholder: string): string {
  return fs.existsSync(path.join(built, 'index.html')) ? built : placeholder;
}
