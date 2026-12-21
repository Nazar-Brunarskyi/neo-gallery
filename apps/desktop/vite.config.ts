import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// The moment of the build reaches the screen as a build-time value (P-27). The server's address
// does not: src-tauri reads it when it is compiled.
export default defineConfig({
  plugins: [react()],
  define: {
    __NEO_BUILD_MOMENT__: JSON.stringify(process.env.NEO_BUILD_MOMENT ?? ''),
  },
  // Tauri's dev window loads this address (tauri.conf.json), so the port must not move.
  server: { port: 1420, strictPort: true },
  build: { target: 'safari16' },
  clearScreen: false,
});
