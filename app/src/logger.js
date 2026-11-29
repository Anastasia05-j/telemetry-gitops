'use strict';

// Структурированные JSON-логи в стандартный вывод.
const LEVELS = { debug: 10, info: 20, warn: 30, error: 40 };

function createLogger(minLevel = 'info', sink = (line) => process.stdout.write(line + '\n')) {
  const threshold = LEVELS[minLevel] || LEVELS.info;
  const emit = (level, msg, fields) => {
    if (LEVELS[level] < threshold) return;
    sink(JSON.stringify({ ts: new Date().toISOString(), level, msg, ...fields }));
  };
  return {
    debug: (msg, f) => emit('debug', msg, f),
    info: (msg, f) => emit('info', msg, f),
    warn: (msg, f) => emit('warn', msg, f),
    error: (msg, f) => emit('error', msg, f),
  };
}

module.exports = { createLogger };
