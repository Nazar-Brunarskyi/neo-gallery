import type { CoreError } from '../../core-types/CoreError';
import type { CoreErrorKind } from '../../core-types/CoreErrorKind';

// A record keyed by every kind, so a kind the core adds fails the type check until it is listed.
const knownKinds: Record<CoreErrorKind, true> = {
  network: true,
  server: true,
  'bad-answer': true,
};
const kinds: readonly unknown[] = Object.keys(knownKinds);

/** Turns whatever a call rejected with into a `CoreError`. */
export const toCoreError = (reason: unknown): CoreError => {
  if (typeof reason === 'object' && reason !== null) {
    const { kind, message } = reason as { kind?: unknown; message?: unknown };
    if (kinds.includes(kind) && typeof message === 'string') {
      return { kind: kind as CoreErrorKind, message };
    }
  }
  return { kind: 'bad-answer', message: 'Something went wrong.' };
};
