import { RandomNumberContainer } from './components/random-number-container';

export interface IRandomScreenProps {
  clientName: string;
  buildMoment: string;
}

export const RandomScreen = (props: IRandomScreenProps): React.JSX.Element => (
  <RandomNumberContainer {...props} />
);
