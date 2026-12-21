import { PlatformProvider } from '@neo/platform';
import { createTauriPlatform } from '@neo/platform/tauri';
import { RandomScreen } from '@neo/ui';
import '@neo/ui/styles.css';
import { createRoot } from 'react-dom/client';

// The one place that picks the implementation of the platform (D-51).
const container = document.getElementById('root');
if (container !== null) {
  createRoot(container).render(
    <PlatformProvider platform={createTauriPlatform()}>
      <RandomScreen clientName="Desktop" buildMoment={__NEO_BUILD_MOMENT__} />
    </PlatformProvider>,
  );
}
