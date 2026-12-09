#!/usr/bin/env bash
set -eu -o pipefail
set -x

export GOVC_INSECURE=1

old_snapshot_ids=$(
    govc snapshot.tree -i -c=false -dc=${DATACENTER} -vm=${VM_TO_SNAPSHOT} |
        awk -v name="${SNAPSHOT_NAME}" '{
            sub(/^ */, "")
            end = index($0, "]")
            if (substr($0, end + 3) == name) print substr($0, 2, end - 2)
        }'
)

echo "Snapshotting ${VM_TO_SNAPSHOT} to snapshot ${SNAPSHOT_NAME}"
govc snapshot.create -m=true -dc=${DATACENTER} -vm=${VM_TO_SNAPSHOT} "${SNAPSHOT_NAME}"

while read -r snapshot_id; do
    if [[ -n "${snapshot_id}" ]]; then
        echo "Removing old snapshot ${snapshot_id} of ${VM_TO_SNAPSHOT}"
        govc snapshot.remove -dc=${DATACENTER} -vm=${VM_TO_SNAPSHOT} "${snapshot_id}"
    fi
done <<< "${old_snapshot_ids}"
