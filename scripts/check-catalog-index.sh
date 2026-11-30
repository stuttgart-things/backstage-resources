#!/usr/bin/env bash
# Checks the split of the catalog indexes (#92):
# 1. every template under templates/ is listed in exactly one index
#    (shared, or owned by one instance -- never copied into two);
# 2. every instance loads the common index, directly or through the shared
#    lab index;
# 3. no Location name appears twice in what one instance loads, which the
#    catalog would report as a conflict.
set -euo pipefail

cd "$(dirname "$0")/.."

base="https://github.com/stuttgart-things/backstage-resources/blob/main/"
idx() { echo "services/$1/catalog-index.yaml"; }

# What each instance loads: its own index first, then the indexes it chains.
declare -A loads=(
  [sthings-harvester]="sthings-harvester common"
  [sthings-dev]="sthings-dev common"
  [sthings-labul]="sthings-labul sthings-dev common"
  [sthings-labda]="sthings-labda sthings-dev common"
)

fail=0

indexes=()
for dir in services/*/; do
  name=$(basename "$dir")
  [ -f "$(idx "$name")" ] && indexes+=("$(idx "$name")")
  if [ -z "${loads[$name]+x}" ] && [ "$name" != common ]; then
    echo "ERROR: services/${name} is not described in scripts/check-catalog-index.sh" >&2
    fail=1
  fi
done

for template in templates/*/template.yaml; do
  found=()
  for index in "${indexes[@]}"; do
    if grep -qF -- "- ${base}${template}" "$index"; then
      found+=("$index")
    fi
  done
  if [ "${#found[@]}" -ne 1 ]; then
    echo "ERROR: ${template} is listed in ${#found[@]} indexes (${found[*]:-none}), expected exactly 1" >&2
    fail=1
  fi
done

location_names() {
  # Names of the Location entities in the given files.
  awk '
    /^kind: Location/ { loc = 1; next }
    /^---/ { loc = 0 }
    loc && /^  name:/ { print $2 }
  ' "$@"
}

for instance in "${!loads[@]}"; do
  read -ra chain <<<"${loads[$instance]}"
  files=()
  for ((i = 0; i < ${#chain[@]}; i++)); do
    files+=("$(idx "${chain[$i]}")")
    # Each index in the chain must register the next one.
    if ((i + 1 < ${#chain[@]})) &&
      ! grep -qF -- "- ${base}$(idx "${chain[$((i + 1))]}")" "$(idx "${chain[$i]}")"; then
      echo "ERROR: $(idx "${chain[$i]}") does not register $(idx "${chain[$((i + 1))]}")" >&2
      fail=1
    fi
  done
  dups=$(location_names "${files[@]}" | sort | uniq -d)
  if [ -n "$dups" ]; then
    echo "ERROR: ${instance} loads these Location names twice: ${dups}" >&2
    fail=1
  fi
done

if [ "$fail" -eq 0 ]; then
  echo "catalog indexes ok: ${#indexes[@]} indexes, ${#loads[@]} instances, $(ls templates/*/template.yaml | wc -l) templates"
fi
exit "$fail"
