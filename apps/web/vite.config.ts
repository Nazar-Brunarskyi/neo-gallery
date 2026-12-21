import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// The server's address and the moment of the build reach the app as build-time values (P-27).
export default defineConfig({
  plugins: [react()],
  define: {
    __NEO_SERVER_URL__: JSON.stringify(
      process.env.NEO_SERVER_URL || 'http://127.0.0.1:8787',
    ),
    __NEO_BUILD_MOMENT__: JSON.stringify(process.env.NEO_BUILD_MOMENT ?? ''),
  },
  build: { target: ['chrome109', 'firefox115'] },
});
