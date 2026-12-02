#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/check_boundaries.py
python3 tools/check_package_contents.py
for project in packages/fmds apps/render_lab; do
  (
    cd "$project"
    flutter pub get
    flutter analyze
    flutter test
  )
done
(cd apps/render_lab && flutter build web --release)
