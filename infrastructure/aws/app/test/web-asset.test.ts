import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { webAsset } from '../lib/web-asset';

describe('web asset', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-asset-test-'));
  afterAll(() => fs.rmSync(dir, { recursive: true, force: true }));

  test('a folder with an index.html file is returned as is', () => {
    const built = path.join(dir, 'built');
    fs.mkdirSync(built);
    fs.writeFileSync(path.join(built, 'index.html'), 'x');
    expect(webAsset(built, '/placeholder')).toBe(built);
  });

  test('a folder without it gives the placeholder', () => {
    expect(webAsset(path.join(dir, 'missing'), '/placeholder')).toBe('/placeholder');
    expect(webAsset(dir, '/placeholder')).toBe('/placeholder');
  });
});
