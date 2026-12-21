import { describe, expect, it } from 'vitest';
import { toCoreError } from '.';

const generic = { kind: 'bad-answer', message: 'Something went wrong.' };

describe('toCoreError', () => {
  it('returns a core error as it is', () => {
    const error = {
      kind: 'network',
      message: 'The server could not be reached.',
    };
    expect(toCoreError(error)).toEqual(error);
  });

  it.each([
    ['a string', 'boom'],
    ['an Error', new Error('boom')],
    ['undefined', undefined],
    ['null', null],
    ['an unknown kind', { kind: 'weird', message: 'x' }],
    ['a non-string message', { kind: 'server', message: 5 }],
  ])('gives the generic error for %s', (_name, reason) => {
    expect(toCoreError(reason)).toEqual(generic);
  });
});
