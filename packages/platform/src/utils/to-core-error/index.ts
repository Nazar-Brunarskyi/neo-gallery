import type { CoreError } from '../../core-types/CoreError';
import type { CoreErrorKind } from '../../core-types/CoreErrorKind';

const kinds: readonly unknown[] = [
  'network',
  'server',
  'bad-answer',
] satisfies CoreErrorKind[];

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
