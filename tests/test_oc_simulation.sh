#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

outputs=$(mktemp)
trap 'rm -f "$outputs"' EXIT
# Run the actual workflow step that supplies the RentCast bedrooms parameter.
yq -r '.jobs[].steps[] | select(.id == "config") | .run' .github/workflows/monitor.yml |
  GITHUB_OUTPUT="$outputs" bash
grep -qx 'bedrooms=1' "$outputs"

output=$(./simulate.sh)
if [[ "$output" != *'after street + price filter: 1'* ||
      "$output" != *'• '*id=oc-fixture-under-cutoff* ]]; then
  printf 'FAIL expected only the under-cutoff 1BR to pass\n%s\n' "$output" >&2
  exit 1
fi

for id in oc-fixture-at-cutoff oc-fixture-above-cutoff oc-fixture-wrong-bedrooms; do
  if ! grep -q "✗ .*id=$id\$" <<< "$output"; then
    printf 'FAIL expected %s to be excluded\n%s\n' "$id" "$output" >&2
    exit 1
  fi
done

printf 'PASS exact bedroom query and area-wide price filtering\n'
