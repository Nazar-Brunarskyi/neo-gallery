import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { serverAsset } from '../lib/server-asset';

describe('server asset', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'neo-asset-test-'));
  afterAll(() => fs.rmSync(dir, { recursive: true, force: true }));

  test('a folder with a bootstrap file is returned as is', () => {
    const built = path.join(dir, 'built');
    fs.mkdirSync(built);
    fs.writeFileSync(path.join(built, 'bootstrap'), 'x');
    expect(serverAsset(built, '/placeholder')).toBe(built);
  });

  test('a folder without it gives the placeholder', () => {
    expect(serverAsset(path.join(dir, 'missing'), '/placeholder')).toBe('/placeholder');
    expect(serverAsset(dir, '/placeholder')).toBe('/placeholder');
  });
});
