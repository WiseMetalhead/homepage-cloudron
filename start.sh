#!/bin/bash

set -euo pipefail

export HOMEPAGE_ALLOWED_HOSTS="${CLOUDRON_APP_DOMAIN:?Cloudron app domain is required}"
export HOMEPAGE_EXTERNAL_URL="${CLOUDRON_APP_ORIGIN:?Cloudron app origin is required}"
export HOMEPAGE_AUTH_ENABLED=true
export HOME=/run/homepage

# Homepage is responsible for authentication. Use only the package-managed settings.
unset NEXTAUTH_URL NEXTAUTH_SECRET HOMEPAGE_AUTH_PASSWORD
unset HOMEPAGE_OIDC_ISSUER HOMEPAGE_OIDC_CLIENT_ID HOMEPAGE_OIDC_CLIENT_SECRET HOMEPAGE_OIDC_NAME
export HOMEPAGE_OIDC_AUTO_LOGIN=false

install -d -o cloudron -g cloudron /run/homepage /run/homepage/cache
mkdir -p /app/data/images
# Cloudron can reset data ownership when storage is moved or restored.
# Keep the app data writable and the credentials owned by root.
if [[ -L /app/data/.auth ]]; then
    echo "The Homepage authentication directory must be a regular directory." >&2
    exit 1
fi
install -d -o root -g root -m 0700 /app/data/.auth
find /app/data -xdev -path /app/data/.auth -prune -o \
    \( ! -user cloudron -o ! -group cloudron \) -exec chown --no-dereference cloudron:cloudron -- {} +

load_secret() (
    local_file="$1"
    if [[ -L "${local_file}" ]]; then
        echo "Homepage authentication files must be regular files." >&2
        exit 1
    fi
    if [[ ! -s "${local_file}" ]]; then
        local_value="$(openssl rand -hex 32)"
        umask 077
        printf '%s\n' "${local_value}" > "${local_file}"
    fi
    chown root:root "${local_file}"
    chmod 600 "${local_file}"
    cat "${local_file}"
)

HOMEPAGE_AUTH_SECRET="$(load_secret /app/data/.auth/session-secret)"
export HOMEPAGE_AUTH_SECRET

if [[ -n "${CLOUDRON_OIDC_ISSUER:-}${CLOUDRON_OIDC_CLIENT_ID:-}${CLOUDRON_OIDC_CLIENT_SECRET:-}" ]]; then
    export HOMEPAGE_OIDC_ISSUER="${CLOUDRON_OIDC_ISSUER:?Cloudron OIDC issuer is required}"
    export HOMEPAGE_OIDC_CLIENT_ID="${CLOUDRON_OIDC_CLIENT_ID:?Cloudron OIDC client ID is required}"
    export HOMEPAGE_OIDC_CLIENT_SECRET="${CLOUDRON_OIDC_CLIENT_SECRET:?Cloudron OIDC client secret is required}"
    export HOMEPAGE_OIDC_NAME="${CLOUDRON_OIDC_PROVIDER_NAME:-Cloudron}"
fi

if [[ -z "${HOMEPAGE_OIDC_ISSUER:-}" || "${HOMEPAGE_ENABLE_PASSWORD_FALLBACK:-false}" == "true" ]]; then
    HOMEPAGE_AUTH_PASSWORD="$(load_secret /app/data/.auth/password)"
    export HOMEPAGE_AUTH_PASSWORD
fi

cd /app/code
exec gosu cloudron:cloudron node server.js
