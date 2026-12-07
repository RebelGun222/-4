#!/usr/bin/env bash
set -euo pipefail
pkg=com.rebelgun.cursedwatch
log="$RUNNER_TEMP/cw-android-logcat.txt"
trap 'adb logcat -d -v threadtime > "$log" || true' EXIT
adb wait-for-device
adb install -r "$1"
adb shell input keyevent 82
adb logcat -c
activity=$(adb shell cmd package resolve-activity --brief "$pkg" | tr -d '\r' | tail -n 1)
[[ "$activity" == "$pkg/"* ]] || { echo "No launch activity: $activity"; exit 1; }
adb shell am start -W -n "$activity"
ready=0
for attempt in $(seq 1 60); do
  adb logcat -d -v threadtime > "$log"
  if grep -Fq 'CW_STARTUP_READY' "$log"; then
    ready=1
    break
  fi
  if grep -E 'Fatal signal|FATAL EXCEPTION|WatchCore GDExtension missing|Invalid atlas dimensions|SCRIPT ERROR|Parse Error' "$log" | grep -Ei 'godot|cursedwatch|cursed_watch|main.gd|art.gd|mobile_controls.gd'; then
    exit 1
  fi
  sleep 1
done
if [[ "$ready" != 1 ]]; then
  tail -n 250 "$log"
  exit 1
fi
# Do not accept a process that announces readiness and then immediately dies.
sleep 8
adb shell pidof "$pkg" | grep -E '[0-9]+'
adb logcat -d -v threadtime > "$log"
if grep -E 'Fatal signal|FATAL EXCEPTION|SCRIPT ERROR|Parse Error' "$log" | grep -Ei 'godot|cursedwatch|cursed_watch|main.gd|art.gd|mobile_controls.gd'; then exit 1; fi
echo "Installed Android APK stayed running after rendering the main menu"
