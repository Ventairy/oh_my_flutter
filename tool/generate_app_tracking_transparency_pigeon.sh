#!/usr/bin/env bash

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repository_root"

fvm dart run pigeon \
  --input pigeons/app_tracking_transparency/app_tracking_transparency.dart
fvm dart format \
  --page-width 120 \
  --trailing-commas preserve \
  lib/src/gen/app_tracking_transparency/app_tracking_transparency.g.dart
