#!/bin/bash
set -eu

echo "Starting Homepage..."

# Установим права
chown -R cloudron:cloudron /app/data

# Разрешённые хосты
export HOMEPAGE_ALLOWED_HOSTS="${CLOUDRON_APP_DOMAIN},localhost"

# Укажем, где лежит конфиг
export HOMEPAGE_CONFIG_DIR="/app/data"

# Перейдём в каталог кода
cd /app/code

# Запустим приложение
exec runuser -u cloudron -- pnpm start || exec runuser -u cloudron -- npm start
