import { createServer } from 'node:http';

const deployment = {
  environment: process.env.APP_ENVIRONMENT ?? 'Development',
  version: process.env.RELEASE_VERSION ?? 'dev',
  commit: process.env.RELEASE_SHA ?? 'local',
  deployedAt: process.env.DEPLOYED_AT ?? new Date().toISOString(),
};

createServer((request, response) => {
  response.setHeader('Content-Type', 'application/json');
  response.setHeader('Cache-Control', 'no-store');

  if (request.url !== '/api/deployment') {
    response.writeHead(404).end(JSON.stringify({ error: 'Not found' }));
    return;
  }

  if (request.method !== 'GET') {
    response.writeHead(405, { Allow: 'GET' }).end(JSON.stringify({ error: 'Method not allowed' }));
    return;
  }

  response.end(JSON.stringify(deployment));
}).listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
