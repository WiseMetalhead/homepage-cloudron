#!/bin/bash
set -eu

echo "Starting Homepage..."

chown -R cloudron:cloudron /app/data

export HOMEPAGE_ALLOWED_HOSTS="${CLOUDRON_APP_DOMAIN},localhost"

export HOMEPAGE_CONFIG_DIR="/app/data"

cd /app/code

exec runuser -u cloudron -- pnpm start || exec runuser -u cloudron -- npm start
