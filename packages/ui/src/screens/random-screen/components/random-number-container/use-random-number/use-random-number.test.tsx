import { act, renderHook } from '@testing-library/react';
import { PlatformProvider } from '@neo/platform';
import type { CoreError, IPlatform, RandomNumber } from '@neo/platform';
import type { ReactNode } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { useRandomNumber } from '.';

// React 19 ignores a state update after unmount without a warning, so the only way to see the
// guard work is to record every call of the state setter.
const setterCalls = vi.hoisted((): unknown[] => []);

vi.mock('react', async (importOriginal) => {
  const actual = await importOriginal<typeof import('react')>();
  return {
    ...actual,
    useState: (initial: unknown) => {
      const [value, set] = actual.useState(initial);
      return [
        value,
        (next: unknown) => {
          setterCalls.push(next);
          set(next);
        },
      ];
    },
  };
});

interface IDeferred {
  promise: Promise<RandomNumber>;
  resolve: (value: RandomNumber) => void;
  reject: (reason: unknown) => void;
}

const defer = (): IDeferred => {
  const deferred = {} as IDeferred;
  deferred.promise = new Promise<RandomNumber>((resolve, reject) => {
    deferred.resolve = resolve;
    deferred.reject = reject;
  });
  return deferred;
};

const setup = (randomNumber: IPlatform['randomNumber']) => {
  const platform: IPlatform = { randomNumber };
  return renderHook(() => useRandomNumber(), {
    wrapper: ({ children }: { children: ReactNode }) => (
      <PlatformProvider platform={platform}>{children}</PlatformProvider>
    ),
  });
};

const coreError = (message: string): CoreError => ({
  kind: 'network',
  message,
});

describe('useRandomNumber', () => {
  it('starts idle', () => {
    const { result } = setup(() => Promise.resolve({ value: 1 }));
    expect(result.current.state).toEqual({ status: 'idle' });
  });

  it('goes idle, asking, answered', async () => {
    const deferred = defer();
    const { result } = setup(() => deferred.promise);
    act(() => result.current.ask());
    expect(result.current.state).toEqual({ status: 'asking' });
    await act(async () => deferred.resolve({ value: 57 }));
    expect(result.current.state).toEqual({ status: 'answered', value: 57 });
  });

  it('fails with the message of a core error', async () => {
    const { result } = setup(() =>
      Promise.reject(coreError('The server could not be reached.')),
    );
    await act(async () => result.current.ask());
    expect(result.current.state).toEqual({
      status: 'failed',
      message: 'The server could not be reached.',
    });
  });

  it('fails with a general message for anything that is not a core error', async () => {
    const { result } = setup(() => Promise.reject(new Error('boom')));
    await act(async () => result.current.ask());
    expect(result.current.state).toEqual({
      status: 'failed',
      message: 'Something went wrong.',
    });
  });

  it('makes no second call while asking', async () => {
    const deferred = defer();
    const randomNumber = vi.fn(() => deferred.promise);
    const { result } = setup(randomNumber);
    act(() => result.current.ask());
    act(() => result.current.ask());
    expect(randomNumber).toHaveBeenCalledTimes(1);
    await act(async () => deferred.resolve({ value: 3 }));
  });

  it('works again after a failure', async () => {
    const randomNumber = vi
      .fn<IPlatform['randomNumber']>()
      .mockRejectedValueOnce(coreError('The server could not be reached.'))
      .mockResolvedValueOnce({ value: 9 });
    const { result } = setup(randomNumber);
    await act(async () => result.current.ask());
    expect(result.current.state.status).toBe('failed');
    await act(async () => result.current.ask());
    expect(result.current.state).toEqual({ status: 'answered', value: 9 });
    expect(randomNumber).toHaveBeenCalledTimes(2);
  });

  it('sets no state when the answer arrives after unmount', async () => {
    const deferred = defer();
    const { result, unmount } = setup(() => deferred.promise);
    act(() => result.current.ask());
    unmount();
    setterCalls.length = 0;
    await act(async () => deferred.resolve({ value: 5 }));
    expect(setterCalls).toEqual([]);
  });
});
