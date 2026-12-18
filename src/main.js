import './style.css';

const fields = Object.fromEntries(
  ['hero', 'status-title', 'status-subtitle', 'status', 'environment', 'environment-badge',
    'version', 'uptime', 'last-checked', 'commit', 'deployed-at']
    .map((id) => [id, document.getElementById(id)]),
);

function formatUptime(seconds) {
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  return `${hours}h ${minutes}m ${seconds % 60}s`;
}

async function readApi(path) {
  const response = await fetch(path, { signal: AbortSignal.timeout(5000) });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  return response.json();
}

async function refresh() {
  const [statusResult, deploymentResult] = await Promise.allSettled([
    readApi('/api/status'),
    readApi('/api/deployment'),
  ]);
  const status = statusResult.status === 'fulfilled' ? statusResult.value : null;
  const deployment = deploymentResult.status === 'fulfilled' ? deploymentResult.value : null;
  const operational = status?.status === 'operational';
  const healthy = operational && Boolean(deployment);

  fields.hero.dataset.health = healthy ? 'healthy' : 'degraded';
  fields['status-title'].textContent = healthy ? 'Application Healthy' : 'Service Degraded';
  fields['status-subtitle'].textContent = healthy ? 'Both services are responding' : 'Some service data is unavailable';
  fields.status.textContent = operational ? 'Operational' : 'Unavailable';
  fields.status.classList.toggle('operational', operational);
  fields.uptime.textContent = status ? formatUptime(status.uptimeSeconds) : 'Unavailable';
  fields['last-checked'].textContent = status ? new Date(status.checkedAt).toLocaleTimeString() : 'Unavailable';

  fields.environment.textContent = deployment?.environment ?? 'Unavailable';
  fields['environment-badge'].textContent = deployment?.environment ?? 'CloudForge';
  fields.version.textContent = deployment?.version ?? 'Unavailable';
  fields.commit.textContent = deployment?.commit.slice(0, 12) ?? 'Unavailable';
  fields['deployed-at'].textContent = deployment ? new Date(deployment.deployedAt).toLocaleString() : 'Unavailable';
}

refresh();
setInterval(refresh, 15000);
