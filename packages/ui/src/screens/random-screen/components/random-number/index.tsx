import { Button } from '../../../../shadcn/ui/button';
import type { RandomNumberState } from '../../../../types';

export interface IRandomNumberProps {
  state: RandomNumberState;
  clientName: string;
  buildMoment: string;
  onAsk: () => void;
}

interface IStatusLineProps {
  state: RandomNumberState;
}

const StatusLine = (props: IStatusLineProps): React.JSX.Element => {
  const { state } = props;
  switch (state.status) {
    case 'idle':
      return <p className="text-muted-foreground">Press the button.</p>;
    case 'asking':
      return <p className="text-muted-foreground">Asking the server…</p>;
    case 'answered':
      return <p className="text-6xl font-semibold">{state.value}</p>;
    case 'failed':
      return (
        <p role="alert" className="text-destructive">
          {state.message}
        </p>
      );
  }
};

export const RandomNumber = (props: IRandomNumberProps): React.JSX.Element => {
  const { state, clientName, buildMoment, onAsk } = props;
  const build = buildMoment === '' ? 'dev build' : `built ${buildMoment}`;
  return (
    <main className="flex min-h-screen flex-col items-center justify-center gap-6 p-6">
      <h1 className="text-3xl font-semibold">NeO Gallery</h1>
      <Button onClick={onAsk} disabled={state.status === 'asking'}>
        Get a number
      </Button>
      <StatusLine state={state} />
      <p className="text-sm text-muted-foreground">
        {`${clientName} · ${build}`}
      </p>
    </main>
  );
};
