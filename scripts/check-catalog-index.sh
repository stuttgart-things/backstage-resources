#!/usr/bin/env bash
# Checks the split of the catalog indexes (#92):
# 1. every template under templates/ is listed in exactly one of
#    services/common, services/sthings-dev, services/sthings-harvester
#    (shared, or owned by one instance -- never copied into both);
# 2. no Location name appears twice in what one instance loads (common +
#    its own index), which the catalog would report as a conflict.
set -euo pipefail

cd "$(dirname "$0")/.."

base="https://github.com/stuttgart-things/backstage-resources/blob/main/"
common="services/common/catalog-index.yaml"
instances=(sthings-dev sthings-harvester)
indexes=("$common")
for instance in "${instances[@]}"; do
  indexes+=("services/${instance}/catalog-index.yaml")
done

fail=0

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

for instance in "${instances[@]}"; do
  dups=$(location_names "$common" "services/${instance}/catalog-index.yaml" | sort | uniq -d)
  if [ -n "$dups" ]; then
    echo "ERROR: ${instance} loads these Location names twice: ${dups}" >&2
    fail=1
  fi
  if ! grep -qF -- "- ${base}${common}" "services/${instance}/catalog-index.yaml"; then
    echo "ERROR: services/${instance}/catalog-index.yaml does not register ${common}" >&2
    fail=1
  fi
done

if [ "$fail" -eq 0 ]; then
  echo "catalog indexes ok: ${#indexes[@]} indexes, $(ls templates/*/template.yaml | wc -l) templates"
fi
exit "$fail"
