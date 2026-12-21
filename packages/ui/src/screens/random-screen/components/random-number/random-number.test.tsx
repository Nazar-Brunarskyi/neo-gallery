import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { RandomNumberState } from '../../../../types';
import { RandomNumber } from '.';

interface IShowProps {
  state: RandomNumberState;
  buildMoment?: string;
}

const show = (props: IShowProps) => {
  const { state, buildMoment = '' } = props;
  const onAsk = vi.fn();
  render(
    <RandomNumber
      state={state}
      clientName="Web"
      buildMoment={buildMoment}
      onAsk={onAsk}
    />,
  );
  return onAsk;
};

describe('RandomNumber', () => {
  it('shows the title and the button', () => {
    show({ state: { status: 'idle' } });
    expect(screen.getByRole('heading', { name: 'NeO Gallery' })).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Get a number' })).toBeTruthy();
  });

  it('idle: asks to press the button, button enabled', () => {
    show({ state: { status: 'idle' } });
    expect(screen.getByText('Press the button.')).toBeTruthy();
    expect((screen.getByRole('button') as HTMLButtonElement).disabled).toBe(
      false,
    );
  });

  it('asking: says so and disables the button', () => {
    show({ state: { status: 'asking' } });
    expect(screen.getByText('Asking the server…')).toBeTruthy();
    expect((screen.getByRole('button') as HTMLButtonElement).disabled).toBe(
      true,
    );
  });

  it('answered: shows the value, button enabled', () => {
    show({ state: { status: 'answered', value: 42 } });
    expect(screen.getByText('42')).toBeTruthy();
    expect((screen.getByRole('button') as HTMLButtonElement).disabled).toBe(
      false,
    );
  });

  it('failed: shows the message, button enabled', () => {
    show({
      state: { status: 'failed', message: 'The server could not be reached.' },
    });
    expect(screen.getByText('The server could not be reached.')).toBeTruthy();
    expect((screen.getByRole('button') as HTMLButtonElement).disabled).toBe(
      false,
    );
  });

  it('shows a dev build when there is no build moment', () => {
    show({ state: { status: 'idle' } });
    expect(screen.getByText('Web · dev build')).toBeTruthy();
  });

  it('shows the build moment', () => {
    show({ state: { status: 'idle' }, buildMoment: '21.12.2026 14:30' });
    expect(screen.getByText('Web · built 21.12.2026 14:30')).toBeTruthy();
  });

  it('calls onAsk once per press', () => {
    const onAsk = show({ state: { status: 'idle' } });
    fireEvent.click(screen.getByRole('button'));
    expect(onAsk).toHaveBeenCalledTimes(1);
  });
});
