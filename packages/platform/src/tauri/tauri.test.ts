import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => ({ invoke: vi.fn() }));

vi.mock('@tauri-apps/api/core', () => ({ invoke: mocks.invoke }));

import { createTauriPlatform } from '.';

describe('createTauriPlatform', () => {
  beforeEach(() => {
    vi.resetAllMocks();
  });

  it('calls the command random_number with no arguments', async () => {
    mocks.invoke.mockResolvedValue({ value: 9 });
    await expect(createTauriPlatform().randomNumber()).resolves.toEqual({
      value: 9,
    });
    expect(mocks.invoke).toHaveBeenCalledExactlyOnceWith('random_number');
  });

  it('rejects with the core error', async () => {
    const error = {
      kind: 'network',
      message: 'The server could not be reached.',
    };
    mocks.invoke.mockRejectedValue(error);
    await expect(createTauriPlatform().randomNumber()).rejects.toEqual(error);
  });

  it('turns a failure that is not a core error into one', async () => {
    mocks.invoke.mockRejectedValue('command random_number not found');
    await expect(createTauriPlatform().randomNumber()).rejects.toEqual({
      kind: 'bad-answer',
      message: 'Something went wrong.',
    });
  });
});
