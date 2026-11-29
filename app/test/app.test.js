'use strict';

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { loadConfig } = require('../src/config');
const { createApp, classify } = require('../src/app');

const cfg = loadConfig({ ALERT_THRESHOLD_C: '35', APP_VERSION: 'test', STU_ID: '230267', STU_VARIANT: '31', READY_DELAY_MS: '0' });
const state = { startedAt: Date.now(), shuttingDown: false };
const silent = { debug() {}, info() {}, warn() {}, error() {} };

let server;
let base;

before(async () => {
  server = createApp(cfg, { log: silent, state }).listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  base = `http://127.0.0.1:${server.address().port}`;
});

after(() => server.close());

const evaluate = (body) =>
  fetch(`${base}/api/readings/evaluate`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });

test('порт по умолчанию соответствует варианту', () => {
  assert.equal(loadConfig({}).port, 8111);
});

test('границы уровней: ok, warning, alert', () => {
  assert.equal(classify(29.9, 35), 'ok');
  assert.equal(classify(30, 35), 'warning');
  assert.equal(classify(34.9, 35), 'warning');
  assert.equal(classify(35, 35), 'alert');
});

test('GET / возвращает версию и метаданные', async () => {
  const body = await (await fetch(`${base}/`)).json();
  assert.equal(body.service, 'telemetry');
  assert.equal(body.version, 'test');
  assert.equal(body.stu_id, '230267');
  assert.equal(body.stu_variant, '31');
});

test('POST /api/readings/evaluate оценивает показание', async () => {
  const res = await evaluate({ sensor_id: 't-1', temperature_c: 37.5 });
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.level, 'alert');
  assert.equal(body.alert, true);
  assert.equal(body.threshold_c, 35);
  assert.equal(body.recommendation, 'отключить нагреватель и уведомить жильца');
});

test('некорректные данные отклоняются с кодом 400', async () => {
  for (const bad of [{}, { sensor_id: 't 1', temperature_c: 1 }, { sensor_id: 't-1', temperature_c: '1' }, { sensor_id: 't-1', temperature_c: 500 }, '{']) {
    assert.equal((await evaluate(bad)).status, 400);
  }
});

test('пробы: live всегда 200, ready снимается при остановке', async () => {
  assert.equal((await fetch(`${base}/health/live`)).status, 200);
  assert.equal((await fetch(`${base}/health/ready`)).status, 200);
  state.shuttingDown = true;
  assert.equal((await fetch(`${base}/health/ready`)).status, 503);
  assert.equal((await fetch(`${base}/health/live`)).status, 200);
  state.shuttingDown = false;
});

test('неизвестный путь даёт 404', async () => {
  assert.equal((await fetch(`${base}/nope`)).status, 404);
});
