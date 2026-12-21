import init, { NeoCore } from '../../wasm/neo_wasm';
import type { RandomNumber } from '../core-types/RandomNumber';
import type { IPlatform } from '../interfaces';
import { toCoreError } from '../utils/to-core-error';

export interface ICreateWebPlatformProps {
  serverUrl: string;
}

/** The platform of the browser: the core as WebAssembly. Rejects with a `CoreError`. */
export const createWebPlatform = async (
  props: ICreateWebPlatformProps,
): Promise<IPlatform> => {
  let core: NeoCore;
  try {
    await init();
    core = new NeoCore(props.serverUrl);
  } catch (reason) {
    throw toCoreError(reason);
  }
  return {
    randomNumber: async () => {
      try {
        return (await core.randomNumber()) as RandomNumber;
      } catch (reason) {
        throw toCoreError(reason);
      }
    },
  };
};
