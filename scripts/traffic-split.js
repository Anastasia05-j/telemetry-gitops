'use strict';

// Доля трафика между версиями во время canary. Запросы идут через ingress-nginx
// с заголовком Host, поэтому долю определяют веса Rollout, а не число подов.
// Запуск внутри пода кластера (команда приведена в README.md).
const http = require('node:http');

const total = Number(process.argv[2] || 1000);
const options = {
  host: 'ingress-nginx-controller.ingress-nginx.svc.cluster.local',
  port: 80,
  path: '/',
  headers: { host: 'telemetry31.local' },
};

const get = () =>
  new Promise((resolve) => {
    http
      .get(options, (res) => {
        let body = '';
        res.on('data', (chunk) => (body += chunk));
        res.on('end', () => {
          try {
            resolve(res.statusCode === 200 ? JSON.parse(body).version : `HTTP ${res.statusCode}`);
          } catch {
            resolve('invalid response');
          }
        });
      })
      .on('error', (err) => resolve(err.code));
  });

(async () => {
  const counts = {};
  for (let i = 0; i < total; i += 1) {
    const version = await get();
    counts[version] = (counts[version] || 0) + 1;
  }
  console.log(`requests: ${total}`);
  for (const [version, n] of Object.entries(counts).sort((a, b) => b[1] - a[1])) {
    console.log(`${version}  ${n}  ${((100 * n) / total).toFixed(1)} %`);
  }
})();
