import { useContext } from 'react';
import { PlatformContext } from '../../contexts';
import type { IPlatform } from '../../interfaces';

export const usePlatform = (): IPlatform => {
  const platform = useContext(PlatformContext);
  if (platform === undefined) {
    throw new Error('usePlatform needs a PlatformProvider above it.');
  }
  return platform;
};
