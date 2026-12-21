import { PlatformProvider } from '@neo/platform';
import { createWebPlatform } from '@neo/platform/web';
import { RandomScreen } from '@neo/ui';
import '@neo/ui/styles.css';
import { createRoot } from 'react-dom/client';

// The one place that picks the implementation of the platform (D-51).
const start = async (): Promise<void> => {
  const root = createRoot(document.getElementById('root') as HTMLElement);
  try {
    const platform = await createWebPlatform({ serverUrl: __NEO_SERVER_URL__ });
    root.render(
      <PlatformProvider platform={platform}>
        <RandomScreen clientName="Web" buildMoment={__NEO_BUILD_MOMENT__} />
      </PlatformProvider>,
    );
  } catch (reason) {
    const message = reason instanceof Error ? reason.message : String(reason);
    root.render(<p>{message}</p>);
  }
};

void start();
