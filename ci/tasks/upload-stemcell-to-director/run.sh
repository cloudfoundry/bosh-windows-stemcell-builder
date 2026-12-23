#!/usr/bin/env bash
set -euo pipefail

source ./bosh-windows-stemcell-builder-ci/ci/common-scripts/setup_bosh_proxy.sh
setup_bosh_proxy "${SSH_TUNNEL_USER}" "${SSH_TUNNEL_IP}" "${SSH_TUNNEL_PRIVATE_KEY}"

# Another pipeline can upload to the same director at the same time and fill its disk.
for attempt in 1 2 3; do
  if bosh --non-interactive upload-stemcell stemcell/*.tgz; then
    exit 0
  fi
  echo "Upload attempt ${attempt} failed"
  [ "${attempt}" -eq 3 ] || sleep 180
done
exit 1
