#!/usr/bin/env bash

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pigeon_check_directory="$(mktemp -d)"
trap 'rm -rf "$pigeon_check_directory"' EXIT

cd "$repository_root"
fvm dart run pigeon \
  --input pigeons/device_specs/device_specs.dart \
  --base_path "$pigeon_check_directory"
fvm dart format \
  --page-width 120 \
  --trailing-commas preserve \
  "$pigeon_check_directory/lib/src/gen/device_specs/device_specs.g.dart" \
  >/dev/null

generated_files=(
  "lib/src/gen/device_specs/device_specs.g.dart"
  "lib/src/gen/device_specs/android/DeviceSpecs.g.kt"
  "lib/src/gen/device_specs/apple/DeviceSpecs.g.swift"
  "lib/src/gen/device_specs/windows/device_specs.g.h"
  "lib/src/gen/device_specs/windows/device_specs.g.cpp"
)
is_current=true

for generated_file in "${generated_files[@]}"; do
  checked_in_file="$repository_root/$generated_file"
  regenerated_file="$pigeon_check_directory/$generated_file"
  if ! cmp -s "$checked_in_file" "$regenerated_file"; then
    echo "Generated Pigeon file is stale: $generated_file" >&2
    diff -u "$checked_in_file" "$regenerated_file" || true
    is_current=false
  fi
done

if [[ "$is_current" != true ]]; then
  echo 'Run ./tool/generate_device_specs_pigeon.sh.' >&2
  exit 1
fi
