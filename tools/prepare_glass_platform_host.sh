#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  android|ios) platform="$1" ;;
  *) echo "Usage: $0 android|ios" >&2; exit 2 ;;
esac
python3 tools/check_glass_optics.py
cd apps/render_lab
# Only generate platform scaffolding in the disposable CI checkout.
# Do not overwrite application Dart code or package assets.
flutter create --platforms="$platform" --project-name=fmds_render_lab --org=com.fmds.validation --no-pub .
git diff --exit-code -- lib pubspec.yaml ../../packages/fmds
flutter pub get
