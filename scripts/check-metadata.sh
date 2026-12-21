#!/bin/bash

set -euo pipefail

upstream_version="$(jq -er '.upstreamVersion' CloudronManifest.json)"
docker_version="$(sed -n 's/^ARG HOMEPAGE_VERSION=//p' Dockerfile)"
package_version="$(jq -er '.version' CloudronManifest.json)"

if [[ "${upstream_version}" != "${docker_version}" ]]; then
    echo "CloudronManifest upstreamVersion (${upstream_version}) does not match Dockerfile HOMEPAGE_VERSION (${docker_version})" >&2
    exit 1
fi

if ! grep -Fxq "[${package_version}]" CHANGELOG; then
    echo "CHANGELOG has no section for package version ${package_version}" >&2
    exit 1
fi

jq -e '.mediaLinks | type == "array" and length > 0' CloudronManifest.json >/dev/null
jq -e '.stable == true and (.versions | type == "object")' CloudronVersions.json >/dev/null

echo "Package ${package_version} targets Homepage ${upstream_version}"
