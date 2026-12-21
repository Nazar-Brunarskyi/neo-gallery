import { createContext } from 'react';
import type { IPlatform } from '../interfaces';

export const PlatformContext = createContext<IPlatform | undefined>(undefined);
