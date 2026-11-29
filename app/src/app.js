'use strict';

/*
 * HTTP-слой сервиса телеметрии. Состояние между запросами не хранится,
 * поэтому любая реплика отвечает на любой запрос.
 *
 *   GET  /                          сведения о сервисе, версии и поде
 *   GET  /api/config                действующие параметры
 *   POST /api/readings/evaluate     оценка показания {sensor_id, temperature_c}
 *   GET  /health/live               живость: проверяется только сам процесс
 *   GET  /health/ready              готовность: 503 при прогреве и при остановке
 */

const express = require('express');

const WARNING_MARGIN_C = 5;
const SENSOR_RE = /^[A-Za-z0-9_-]{1,64}$/;
const RECOMMENDATIONS = {
  ok: 'действий не требуется',
  warning: 'проверить вентиляцию помещения',
  alert: 'отключить нагреватель и уведомить жильца',
};

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function classify(temperatureC, thresholdC) {
  if (temperatureC >= thresholdC) return 'alert';
  if (temperatureC >= thresholdC - WARNING_MARGIN_C) return 'warning';
  return 'ok';
}

function createApp(cfg, { log, state }) {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '4kb' }));

  // Во время остановки соединения закрываются после ответа.
  app.use((req, res, next) => {
    if (state.shuttingDown) res.setHeader('Connection', 'close');
    next();
  });

  // Журнал запросов; проверки здоровья пишутся на уровне debug.
  app.use((req, res, next) => {
    const started = process.hrtime.bigint();
    res.on('finish', () => {
      const durationMs = Number(process.hrtime.bigint() - started) / 1e6;
      const level = req.path.startsWith('/health/') ? 'debug' : 'info';
      log[level]('request', {
        method: req.method,
        path: req.originalUrl,
        status: res.statusCode,
        duration_ms: Math.round(durationMs * 10) / 10,
      });
    });
    next();
  });

  app.get('/', (req, res) => {
    res.json({
      service: 'telemetry',
      version: cfg.version,
      pod: cfg.podName,
      stu_id: cfg.stuId,
      stu_variant: cfg.stuVariant,
    });
  });

  // Сбой внешних зависимостей не должен приводить к перезапуску здорового контейнера.
  app.get('/health/live', (req, res) => {
    res.json({ status: 'alive' });
  });

  app.get('/health/ready', (req, res) => {
    if (state.shuttingDown) return res.status(503).json({ status: 'shutting_down' });
    if (Date.now() - state.startedAt < cfg.readyDelayMs) {
      return res.status(503).json({ status: 'warming_up' });
    }
    return res.json({ status: 'ready' });
  });

  app.get('/api/config', (req, res) => {
    res.json({
      alert_threshold_c: cfg.alertThresholdC,
      warning_margin_c: WARNING_MARGIN_C,
      version: cfg.version,
      pod: cfg.podName,
    });
  });

  app.post('/api/readings/evaluate', (req, res) => {
    const body = req.body && typeof req.body === 'object' ? req.body : {};
    const sensorId = body.sensor_id;
    if (typeof sensorId !== 'string' || !SENSOR_RE.test(sensorId)) {
      throw new HttpError(400, 'sensor_id: допустимы латиница, цифры, «-» и «_», длина 1–64');
    }
    const t = body.temperature_c;
    if (typeof t !== 'number' || !Number.isFinite(t) || t < -90 || t > 150) {
      throw new HttpError(400, 'temperature_c: число от -90 до 150');
    }
    const level = classify(t, cfg.alertThresholdC);
    res.json({
      sensor_id: sensorId,
      temperature_c: t,
      threshold_c: cfg.alertThresholdC,
      level,
      alert: level === 'alert',
      recommendation: RECOMMENDATIONS[level],
      version: cfg.version,
      pod: cfg.podName,
    });
  });

  app.use((req, res) => {
    res.status(404).json({ error: 'not found' });
  });

  // eslint-disable-next-line no-unused-vars
  app.use((err, req, res, next) => {
    if (err instanceof HttpError) return res.status(err.status).json({ error: err.message });
    if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'некорректный JSON' });
    if (err.type === 'entity.too.large') return res.status(413).json({ error: 'тело запроса слишком велико' });
    log.error('unhandled error', { error: err.message, path: req.originalUrl });
    return res.status(500).json({ error: 'internal error' });
  });

  return app;
}

module.exports = { createApp, classify };
