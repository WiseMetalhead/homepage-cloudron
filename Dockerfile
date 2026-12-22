FROM cloudron/node-base:24-20261218@sha256:99147b46f45a6bb8f0cc394e96aedf7c17f14963ce5254f6fd929697b5a8c389 AS node-base

FROM node-base AS build
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
WORKDIR /app/build

# renovate: datasource=github-releases depName=gethomepage/homepage versioning=semver extractVersion=^v(?<version>.+)$
ARG HOMEPAGE_VERSION=2.10.0
# renovate: datasource=npm depName=pnpm versioning=semver
ARG PNPM_VERSION=12.30.1
ENV NEXT_TELEMETRY_DISABLED=1

RUN npm install --global "pnpm@${PNPM_VERSION}" && \
    curl -fsSL "https://github.com/gethomepage/homepage/archive/refs/tags/v${HOMEPAGE_VERSION}.tar.gz" \
      | tar -xz --strip-components=1 -f - && \
    mkdir -p config && \
    pnpm install --frozen-lockfile

COPY patches/ /tmp/homepage-patches/
COPY assets/ ./src/assets/
RUN git apply /tmp/homepage-patches/*.patch && \
    pnpm test src/widgets/storage src/widgets/omvdisks src/widgets/beszeldisks src/widgets/cloudron && \
    NEXT_PUBLIC_VERSION="v${HOMEPAGE_VERSION}" pnpm build

FROM node-base AS runtime

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOMEPAGE_CONFIG_DIR=/app/data \
    LOG_TARGETS=stdout \
    HOSTNAME=0.0.0.0 \
    PORT=3000

WORKDIR /app/code
COPY --from=build /app/build/.next/standalone/ ./
COPY --from=build /app/build/.next/static/ ./.next/static/
COPY --from=build /app/build/public/ ./public/
COPY --from=build /app/build/src/skeleton/ ./src/skeleton/
COPY --from=build /app/build/LICENSE /app/pkg/LICENSE.homepage
COPY LICENSE /app/pkg/LICENSE
COPY start.sh /app/pkg/start.sh

RUN chmod 0755 /app/pkg/start.sh && \
    ln -s /run/homepage/cache /app/code/.next/cache && \
    ln -sT /app/data/images /app/code/public/images/custom

EXPOSE 3000
CMD ["/app/pkg/start.sh"]
