import type { Config } from 'tailwindcss';
import preset, { uiContent } from './tailwind-preset';

// Read by the shadcn CLI; the apps have their own config that lists the preset.
const config: Config = { presets: [preset], content: uiContent };

export default config;
