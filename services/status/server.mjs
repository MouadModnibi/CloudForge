import { createServer } from 'node:http';
import { uptime } from 'node:process';

createServer((request, response) => {
  response.setHeader('Content-Type', 'application/json');
  response.setHeader('Cache-Control', 'no-store');

  if (request.url !== '/api/status') {
    response.writeHead(404).end(JSON.stringify({ error: 'Not found' }));
    return;
  }

  if (request.method !== 'GET') {
    response.writeHead(405, { Allow: 'GET' }).end(JSON.stringify({ error: 'Method not allowed' }));
    return;
  }

  response.end(JSON.stringify({
    status: 'operational',
    uptimeSeconds: Math.floor(uptime()),
    checkedAt: new Date().toISOString(),
  }));
}).listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
