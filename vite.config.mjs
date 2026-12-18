import { defineConfig } from 'vite';

const proxy = {
  '/api/status': 'http://127.0.0.1:8081',
  '/api/deployment': 'http://127.0.0.1:8082',
};

export default defineConfig({ server: { proxy }, preview: { proxy } });
