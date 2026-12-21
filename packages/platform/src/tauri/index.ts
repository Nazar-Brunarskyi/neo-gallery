import { invoke } from '@tauri-apps/api/core';
import type { RandomNumber } from '../core-types/RandomNumber';
import type { IPlatform } from '../interfaces';
import { toCoreError } from '../utils/to-core-error';

/** The platform of the desktop app: Tauri commands into the core. */
export const createTauriPlatform = (): IPlatform => ({
  randomNumber: async () => {
    try {
      return await invoke<RandomNumber>('random_number');
    } catch (reason) {
      throw toCoreError(reason);
    }
  },
});
