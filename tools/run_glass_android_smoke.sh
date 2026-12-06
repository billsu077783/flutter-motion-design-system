#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../apps/render_lab"
device=emulator-5554
out="${RUNNER_TEMP:?}/glass-android"
mkdir -p "$out"
adb -s "$device" wait-for-device
adb -s "$device" shell getprop > "$out/device-properties.txt"
adb -s "$device" shell dumpsys SurfaceFlinger > "$out/surfaceflinger.txt" 2>&1 || true
adb -s "$device" logcat -c
adb -s "$device" logcat -v threadtime > "$out/logcat.txt" 2>&1 &
log_pid=$!
cleanup() {
  status=$?
  trap - EXIT
  adb -s "$device" shell dumpsys activity activities > "$out/activities.txt" 2>&1 || true
  adb -s "$device" shell dumpsys meminfo com.fmds.validation.fmds_render_lab > "$out/meminfo.txt" 2>&1 || true
  adb -s "$device" exec-out screencap -p > "$out/screen.png" 2>/dev/null || true
  kill "$log_pid" 2>/dev/null || true
  if [ "$status" -ne 0 ]; then
    tail -n 120 "$out/logcat.txt" || true
  fi
  exit "$status"
}
trap cleanup EXIT
# Separate compile/install/startup from test protocol. Use integration_test's
# driver extension (same test and driver used by Chrome), with verbose
# logging and an explicit software-emulator OpenGL backend. No fallback
# painting: the test still asserts actual shader-backed high quality.
timeout --signal=TERM --kill-after=30s 18m flutter drive --verbose \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/glass_platform_test.dart \
  --no-enable-impeller -d "$device" 2>&1 | tee "$out/flutter-drive.txt"
