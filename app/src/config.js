'use strict';

// Конфигурация задаётся только переменными окружения.
function numberFrom(env, name, fallback) {
  const raw = env[name];
  if (raw === undefined || raw === '') return fallback;
  const value = Number(raw);
  return Number.isFinite(value) ? value : fallback;
}

function loadConfig(env = process.env) {
  return {
    port: numberFrom(env, 'PORT', 8111),
    stuId: env.STU_ID || 'unknown',
    stuVariant: env.STU_VARIANT || 'unknown',
    // APP_VERSION задаётся при сборке образа: конвейер передаёт SHA коммита.
    version: env.APP_VERSION || 'dev',
    podName: env.POD_NAME || env.HOSTNAME || 'local',
    alertThresholdC: numberFrom(env, 'ALERT_THRESHOLD_C', 30),
    logLevel: (env.LOG_LEVEL || 'info').toLowerCase(),
    readyDelayMs: numberFrom(env, 'READY_DELAY_MS', 3000),
    shutdownTimeoutMs: numberFrom(env, 'SHUTDOWN_TIMEOUT_MS', 10000),
  };
}

module.exports = { loadConfig };
