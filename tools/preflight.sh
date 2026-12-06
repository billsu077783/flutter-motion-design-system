#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/check_boundaries.py
python3 tools/check_glass_optics.py
python3 tools/check_package_contents.py
python3 tools/test_pages_impact.py
for project in packages/fmds apps/render_lab; do
  (
    cd "$project"
    flutter pub get
    dart format lib test
    flutter analyze
    flutter test
  )
done
(cd apps/render_lab && flutter build web --release --base-href "${FMDS_BASE_HREF:-/}")
