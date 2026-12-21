import { toCoreError, usePlatform } from '@neo/platform';
import { useCallback, useEffect, useRef, useState } from 'react';
import type { RandomNumberState } from '../../../../../types';

export interface IUseRandomNumberResult {
  state: RandomNumberState;
  ask: () => void;
}

export const useRandomNumber = (): IUseRandomNumberResult => {
  const platform = usePlatform();
  const [state, setState] = useState<RandomNumberState>({ status: 'idle' });
  const asking = useRef(false);
  const mounted = useRef(true);

  useEffect(() => {
    mounted.current = true;
    return () => {
      mounted.current = false;
    };
  }, []);

  const ask = useCallback(() => {
    if (asking.current) {
      return;
    }
    asking.current = true;
    setState({ status: 'asking' });
    platform
      .randomNumber()
      .then(
        (answer): RandomNumberState => ({
          status: 'answered',
          value: answer.value,
        }),
        (reason): RandomNumberState => ({
          status: 'failed',
          message: toCoreError(reason).message,
        }),
      )
      .then((next) => {
        asking.current = false;
        if (mounted.current) {
          setState(next);
        }
      });
  }, [platform]);

  return { state, ask };
};
