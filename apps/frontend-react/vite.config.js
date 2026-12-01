import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Em `npm run dev`, o Vite repassa /api e /health para o backend local,
// imitando o que o CloudFront faz em produção.
const backend = process.env.BACKEND_URL || 'http://localhost:3000';

export default defineConfig({
  plugins: [react()],
  server: {
    proxy: {
      '/api': backend,
      '/health': backend,
    },
  },
});
