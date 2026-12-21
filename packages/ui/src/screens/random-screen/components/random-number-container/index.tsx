import { RandomNumber } from '../random-number';
import { useRandomNumber } from './use-random-number';

export interface IRandomNumberContainerProps {
  clientName: string;
  buildMoment: string;
}

export const RandomNumberContainer = (
  props: IRandomNumberContainerProps,
): React.JSX.Element => {
  const { clientName, buildMoment } = props;
  const { state, ask } = useRandomNumber();
  return (
    <RandomNumber
      state={state}
      clientName={clientName}
      buildMoment={buildMoment}
      onAsk={ask}
    />
  );
};
