#!/usr/bin/env bash
set -euo pipefail

: "${VERSION_SUFFIX:?}"

stemcells=(stemcell/*.tgz)
if [ "${#stemcells[@]}" -ne 1 ] || [ ! -f "${stemcells[0]}" ]; then
  echo "ERROR: expected exactly one stemcell/*.tgz, found: ${stemcells[*]}" >&2
  exit 1
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "${work_dir}"' EXIT

tar -xzf "${stemcells[0]}" -C "${work_dir}"
SUFFIX="${VERSION_SUFFIX}" yq -i '.version = (.version | tostring) + "+" + strenv(SUFFIX)' "${work_dir}/stemcell.MF"
echo "Stemcell version for this job: $(yq '.version' "${work_dir}/stemcell.MF")"

# The image inside is already compressed, so a fast level is enough.
(cd "${work_dir}" && tar -cf - -- *) | pigz -1 > "suffixed-stemcell/$(basename "${stemcells[0]}")"
