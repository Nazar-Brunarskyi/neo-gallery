import * as fs from 'node:fs';
import * as path from 'node:path';

// The folder to zip for the Lambda: the built one when it holds `bootstrap`, else the
// placeholder, so that `cdk synth` works with no Rust build.
export function serverAsset(built: string, placeholder: string): string {
  return fs.existsSync(path.join(built, 'bootstrap')) ? built : placeholder;
}
