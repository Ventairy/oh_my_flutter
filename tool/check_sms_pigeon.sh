#!/usr/bin/env bash
set -euo pipefail
repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
check_directory="$(mktemp -d)"
trap 'rm -rf "$check_directory"' EXIT
cd "$repository_root"
fvm dart run pigeon --input pigeons/sms/sms.dart --base_path "$check_directory"
fvm dart format --page-width 120 --trailing-commas preserve "$check_directory/lib/src/gen/sms/sms.g.dart" >/dev/null
# Normalize whitespace emitted by the pinned Pigeon native generators.
python3 - "$check_directory/lib/src/gen/sms/android/Sms.g.kt" "$check_directory/lib/src/gen/sms/apple/Sms.g.swift" <<'PYTHON'
from pathlib import Path
import sys
for name in sys.argv[1:]:
    path = Path(name)
    path.write_text('\n'.join(line.rstrip() for line in path.read_text().splitlines()).rstrip() + '\n')
PYTHON
for generated_file in \
  lib/src/gen/sms/sms.g.dart \
  lib/src/gen/sms/android/Sms.g.kt \
  lib/src/gen/sms/apple/Sms.g.swift; do
  if ! diff -u "$generated_file" "$check_directory/$generated_file"; then
    echo 'Run make generate-sms-pigeon.' >&2
    exit 1
  fi
done
