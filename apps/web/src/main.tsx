import { PlatformProvider, toCoreError } from '@neo/platform';
import { createWebPlatform } from '@neo/platform/web';
import { RandomScreen } from '@neo/ui';
import '@neo/ui/styles.css';
import { createRoot } from 'react-dom/client';

// The one place that picks the implementation of the platform (D-51).
const start = async (): Promise<void> => {
  const container = document.getElementById('root');
  if (container === null) {
    return;
  }
  const root = createRoot(container);
  try {
    const platform = await createWebPlatform({ serverUrl: __NEO_SERVER_URL__ });
    root.render(
      <PlatformProvider platform={platform}>
        <RandomScreen clientName="Web" buildMoment={__NEO_BUILD_MOMENT__} />
      </PlatformProvider>,
    );
  } catch (reason) {
    // createWebPlatform rejects with a CoreError, a plain object, not an Error.
    root.render(<p>{toCoreError(reason).message}</p>);
  }
};

void start();
