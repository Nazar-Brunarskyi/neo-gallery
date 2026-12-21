import type { ReactNode } from 'react';
import { PlatformContext } from '../../contexts';
import type { IPlatform } from '../../interfaces';

export interface IPlatformProviderProps {
  platform: IPlatform;
  children?: ReactNode;
}

export const PlatformProvider = (
  props: IPlatformProviderProps,
): React.JSX.Element => {
  const { platform, children } = props;
  return (
    <PlatformContext.Provider value={platform}>
      {children}
    </PlatformContext.Provider>
  );
};
