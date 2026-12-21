import type { RandomNumber } from '../core-types/RandomNumber';

/** What the platform can do, the same for the browser and for Tauri. */
export interface IPlatform {
  /** Rejects with a `CoreError`, whatever the way it failed. */
  randomNumber: () => Promise<RandomNumber>;
}
