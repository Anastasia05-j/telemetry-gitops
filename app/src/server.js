'use strict';

// Точка входа: запуск сервера и корректное завершение по SIGTERM.
const { loadConfig } = require('./config');
const { createLogger } = require('./logger');
const { createApp } = require('./app');

const cfg = loadConfig();
const log = createLogger(cfg.logLevel);
const state = { startedAt: Date.now(), shuttingDown: false };

const server = createApp(cfg, { log, state }).listen(cfg.port, '0.0.0.0', () => {
  log.info('service started', {
    stu_id: cfg.stuId,
    stu_variant: cfg.stuVariant,
    version: cfg.version,
    pod: cfg.podName,
    port: cfg.port,
    alert_threshold_c: cfg.alertThresholdC,
  });
});

function shutdown(signal) {
  if (state.shuttingDown) return;
  state.shuttingDown = true;
  log.info('shutdown signal received, closing', { signal });

  setTimeout(() => {
    log.error('shutdown timeout, forced exit', { timeout_ms: cfg.shutdownTimeoutMs });
    process.exit(1);
  }, cfg.shutdownTimeoutMs).unref();

  // Новые соединения не принимаются; активные запросы дорабатываются.
  server.close((err) => {
    if (err) {
      log.error('server close failed', { error: err.message });
      process.exit(1);
    }
    log.info('graceful shutdown complete');
    process.exit(0);
  });
  server.closeIdleConnections();
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
