#!/bin/bash
set -eu

echo "Starting Homepage..."

# Проверим наличие конфига
if [ ! -f /app/data/services.yaml ]; then
    echo "services.yaml not found in /app/data, copying default..."
    mkdir -p /app/data
    cp /app/code/configs/default_services.yaml /app/data/services.yaml
fi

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

