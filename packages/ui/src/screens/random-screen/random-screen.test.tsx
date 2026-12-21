import { fireEvent, render, screen } from '@testing-library/react';
import { PlatformProvider } from '@neo/platform';
import { describe, expect, it } from 'vitest';
import { RandomScreen } from '.';

describe('RandomScreen', () => {
  it('asks the platform and shows the number', async () => {
    render(
      <PlatformProvider
        platform={{ randomNumber: () => Promise.resolve({ value: 77 }) }}
      >
        <RandomScreen clientName="Web" buildMoment="" />
      </PlatformProvider>,
    );
    fireEvent.click(screen.getByRole('button', { name: 'Get a number' }));
    expect(await screen.findByText('77')).toBeTruthy();
    expect(screen.getByText('Web · dev build')).toBeTruthy();
  });
});
