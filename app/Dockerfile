# syntax=docker/dockerfile:1

# Стадия 1. Зависимости: npm и кэш пакетов в финальный образ не попадают.
# Базовые образы закреплены по digest (многоплатформенный индекс).
FROM node:22-alpine@sha256:0e1754758c2df4cfa3e68d59e2e1b7374bb7fd9ea6328eaaacf15cc934af8202 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund && npm cache clean --force

# Стадия 2. Alpine и только среда выполнения Node.js 22.
FROM alpine:3.22@sha256:49340b346798875b5592e5d420241f2f9cfba5f47e62ebb1446a1b34734e898f

RUN apk upgrade --no-cache \
 && apk add --no-cache "nodejs~=22" \
 && addgroup -g 65532 -S app \
 && adduser -u 65532 -S -G app -H -s /sbin/nologin app

# Аргумент объявлен после установки пакетов, чтобы новый SHA не сбрасывал кэш слоя apk.
ARG APP_VERSION=dev

LABEL org.bstu.student.id="230267" \
      org.bstu.variant="31" \
      org.bstu.course="RSIOT" \
      org.bstu.slug="230267-v31" \
      org.opencontainers.image.revision="${APP_VERSION}"

WORKDIR /app
ENV NODE_ENV=production \
    PORT=8111 \
    APP_VERSION=${APP_VERSION}

COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Числовой UID: kubelet проверяет runAsNonRoot только по числовому значению.
USER 65532:65532
EXPOSE 8111

# Exec-форма: Node.js является PID 1 и получает SIGTERM напрямую.
CMD ["node", "src/server.js"]
