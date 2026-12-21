import { renderHook } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { PlatformProvider } from '../../components/platform-provider';
import type { IPlatform } from '../../interfaces';
import { usePlatform } from '.';

describe('usePlatform', () => {
  it('throws outside a provider', () => {
    const spy = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    expect(() => renderHook(() => usePlatform())).toThrow();
    spy.mockRestore();
  });

  it('returns the platform of the provider', () => {
    const platform: IPlatform = {
      randomNumber: () => Promise.resolve({ value: 7 }),
    };
    const { result } = renderHook(() => usePlatform(), {
      wrapper: ({ children }) => (
        <PlatformProvider platform={platform}>{children}</PlatformProvider>
      ),
    });
    expect(result.current).toBe(platform);
  });
});
