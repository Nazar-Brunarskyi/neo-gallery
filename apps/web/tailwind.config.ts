import { fileURLToPath } from 'node:url';
import type { Config } from 'tailwindcss';
import preset, { uiContent } from '@neo/ui/tailwind-preset';

// Tailwind v3 does not take `content` from a preset: the files of the shared UI are listed here.
const config: Config = {
  presets: [preset],
  content: [
    fileURLToPath(new URL('./index.html', import.meta.url)),
    fileURLToPath(new URL('./src/**/*.{ts,tsx}', import.meta.url)),
    ...uiContent,
  ],
};

export default config;
