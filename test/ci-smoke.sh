#!/bin/bash

set -euo pipefail

storage_dir="$(mktemp -d)"
cleanup() {
    if mountpoint -q "${storage_dir}"; then
        sudo umount "${storage_dir}"
    fi
    rmdir "${storage_dir}"
}
trap cleanup EXIT

# A separate filesystem makes the second disk path visible even with df deduplication.
sudo mount -t tmpfs -o size=32m,mode=755 /dev/homepage-smoke "${storage_dir}"
HOMEPAGE_TEST_STORAGE="${storage_dir}" ./test/smoke.sh "${1:?image is required}"
