import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => ({
  init: vi.fn(),
  construct: vi.fn(),
  randomNumber: vi.fn(),
}));

vi.mock('../../wasm/neo_wasm', () => ({
  default: mocks.init,
  NeoCore: class {
    constructor(serverUrl: string) {
      mocks.construct(serverUrl);
    }
    randomNumber = mocks.randomNumber;
  },
}));

import { createWebPlatform } from '.';

describe('createWebPlatform', () => {
  beforeEach(() => {
    vi.resetAllMocks();
    mocks.init.mockResolvedValue(undefined);
  });

  it('builds one core with the server address', async () => {
    await createWebPlatform({ serverUrl: 'https://x.example/' });
    expect(mocks.init).toHaveBeenCalledOnce();
    expect(mocks.construct).toHaveBeenCalledExactlyOnceWith(
      'https://x.example/',
    );
  });

  it('resolves randomNumber with what the core resolves', async () => {
    mocks.randomNumber.mockResolvedValue({ value: 42 });
    const platform = await createWebPlatform({ serverUrl: 'https://x/' });
    await expect(platform.randomNumber()).resolves.toEqual({ value: 42 });
  });

  it('rejects randomNumber with the core error', async () => {
    const error = {
      kind: 'server',
      message: 'The server answered with an error (500).',
    };
    mocks.randomNumber.mockRejectedValue(error);
    const platform = await createWebPlatform({ serverUrl: 'https://x/' });
    await expect(platform.randomNumber()).rejects.toEqual(error);
  });

  it('turns a rejection that is not a core error into one', async () => {
    mocks.randomNumber.mockRejectedValue('serialization failed');
    const platform = await createWebPlatform({ serverUrl: 'https://x/' });
    await expect(platform.randomNumber()).rejects.toEqual({
      kind: 'bad-answer',
      message: 'Something went wrong.',
    });
  });

  it('rejects with a core error when init fails', async () => {
    mocks.init.mockRejectedValue(new TypeError('Failed to fetch'));
    await expect(
      createWebPlatform({ serverUrl: 'https://x/' }),
    ).rejects.toEqual({
      kind: 'bad-answer',
      message: 'Something went wrong.',
    });
  });
});
