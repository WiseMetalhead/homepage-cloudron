#!/bin/bash

set -euo pipefail

ENGINE="${CONTAINER_ENGINE:-docker}"
IMAGE="${1:-homepage-cloudron:test}"
SUFFIX="${GITHUB_RUN_ID:-local}-${RANDOM}"
APP="homepage-cloudron-app-${SUFFIX}"
DATA="homepage-cloudron-data-${SUFFIX}"
DOMAIN=homepage.example.test
BASE_URL=http://127.0.0.1:3000
BACKGROUND_FILE=smoke-background.webp
storage_args=()
if [[ -n "${HOMEPAGE_TEST_STORAGE:-}" ]]; then
    storage_args+=(--mount "type=bind,source=${HOMEPAGE_TEST_STORAGE},target=/media/storage,readonly")
fi

cleanup() {
    "${ENGINE}" rm -f "${APP}" >/dev/null 2>&1 || true
    "${ENGINE}" volume rm "${DATA}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

request() {
    "${ENGINE}" exec "${APP}" curl -fsS --noproxy '*' -H "Host: ${DOMAIN}" "${BASE_URL}${1}"
}

start_app() {
    local mode="$1"
    local -a auth_args=()
    if [[ "${mode}" != "password" ]]; then
        auth_args+=(
            --env CLOUDRON_OIDC_ISSUER=https://oidc.example.test/openid
            --env CLOUDRON_OIDC_CLIENT_ID=homepage-smoke-client
            --env CLOUDRON_OIDC_CLIENT_SECRET=homepage-smoke-secret
            --env CLOUDRON_OIDC_PROVIDER_NAME="Smoke OIDC"
        )
    fi
    if [[ "${mode}" == "both" ]]; then
        auth_args+=(--env HOMEPAGE_ENABLE_PASSWORD_FALLBACK=true)
    fi

    "${ENGINE}" run --detach \
        --name "${APP}" \
        --network none \
        --read-only \
        --tmpfs /run:rw,nosuid,nodev \
        --tmpfs /tmp:rw,nosuid,nodev \
        --volume "${DATA}:/app/data" \
        --volume "${DATA}:/a:ro" \
        --env "CLOUDRON_APP_DOMAIN=${DOMAIN}" \
        --env "CLOUDRON_APP_ORIGIN=https://${DOMAIN}" \
        "${auth_args[@]}" \
        "${storage_args[@]}" \
        "${IMAGE}" >/dev/null

    for ((attempt = 0; attempt < 30; attempt++)); do
        if [[ "$(request /api/healthcheck 2>/dev/null)" == "up" ]]; then
            return 0
        fi
        if [[ "$("${ENGINE}" inspect --format '{{.State.Running}}' "${APP}")" != "true" ]]; then
            break
        fi
        sleep 1
    done
    "${ENGINE}" logs "${APP}"
    return 1
}

check_auth() {
    "${ENGINE}" exec --interactive "${APP}" node --input-type=module - \
        "$1" "${DOMAIN}" "${HOMEPAGE_TEST_STORAGE:-}" "${2:-}" < test/auth.mjs
}

"${ENGINE}" volume create "${DATA}" >/dev/null
start_app password
# The shorter bind mount hides /app/data in GNU df's unqualified listing.
"${ENGINE}" exec "${APP}" df -kPTx squashfs | awk '$NF == "/app/data" { found = 1 } END { exit found }'
check_auth password
"${ENGINE}" exec "${APP}" test -s /app/data/services.yaml
"${ENGINE}" exec "${APP}" test -s /app/data/widgets.yaml
test "$("${ENGINE}" exec "${APP}" stat -c %u /proc/1)" = "$("${ENGINE}" exec "${APP}" id -u cloudron)"

http_status="$("${ENGINE}" exec "${APP}" curl -sS --noproxy '*' -o /dev/null -w '%{http_code}' \
    -H 'Host: unexpected.example.test' "${BASE_URL}/api/healthcheck")"
test "${http_status}" = 400

if [[ -n "${HOMEPAGE_TEST_STORAGE:-}" ]]; then
    test "$("${ENGINE}" exec "${APP}" stat -c %d /app/data)" != "$("${ENGINE}" exec "${APP}" stat -c %d /media/storage)"
fi

# Configuration, uploaded images and sign-in state must survive replacing the container.
before="$("${ENGINE}" exec "${APP}" sha256sum /app/data/.auth/session-secret /app/data/.auth/password)"
"${ENGINE}" exec --interactive --user cloudron "${APP}" tee "/app/data/images/${BACKGROUND_FILE}" \
    < assets/signin-banner-on-light.webp >/dev/null
printf '%s\n' 'title: Homepage smoke test' "background: /images/custom/${BACKGROUND_FILE}" |
    "${ENGINE}" exec --interactive --user cloudron "${APP}" tee /app/data/settings.yaml >/dev/null
"${ENGINE}" exec "${APP}" chown root:root /app/data/settings.yaml /app/data/widgets.yaml
"${ENGINE}" rm -f "${APP}" >/dev/null
start_app oidc
check_auth oidc
"${ENGINE}" exec "${APP}" grep -Fx 'title: Homepage smoke test' /app/data/settings.yaml >/dev/null
"${ENGINE}" exec --user cloudron "${APP}" test -w /app/data/settings.yaml
"${ENGINE}" exec --user cloudron "${APP}" test -w /app/data/widgets.yaml
test "$("${ENGINE}" exec "${APP}" stat -c '%u:%a' /app/data/.auth/session-secret)" = "0:600"

"${ENGINE}" rm -f "${APP}" >/dev/null
start_app both
check_auth both "${BACKGROUND_FILE}"
after="$("${ENGINE}" exec "${APP}" sha256sum /app/data/.auth/session-secret /app/data/.auth/password)"
test "${before}" = "${after}"

echo "Homepage smoke test passed"
