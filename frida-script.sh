#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <script.js> <package_name_or_pid> [--spawn]"
    echo "Example: $0 hook.js com.example.app --spawn"
    exit 1
fi

JS_FILE="$1"
TARGET="$2"
MODE="${3:-}"

if [[ ! -f "$JS_FILE" ]]; then
    echo "Error: Script file '$JS_FILE' not found."
    exit 1
fi

# Collect connected ADB devices (skipping header and offline/unauthorized entries)
mapfile -t DEVICES < <(adb devices | awk 'NR>1 && $2=="device" {print $1}')

if [[ ${#DEVICES[@]} -eq 0 ]]; then
    echo "No authorized ADB devices found."
    adb devices
    exit 1
fi

echo "Connected ADB devices:"
PS3="Select a device number: "
select SELECTED_DEVICE in "${DEVICES[@]}"; do
    if [[ -n "${SELECTED_DEVICE:-}" ]]; then
        break
    fi
    echo "Invalid selection. Try again."
done

echo "Selected device: $SELECTED_DEVICE"

# Ensure Frida USB endpoint can reach frida-server on the chosen device
#adb -s "$SELECTED_DEVICE" forward tcp:27042 tcp:27042 >/dev/null 2>&1 || true

# Note: Frida's -D / --device option targets a device ID; -H 127.0.0.1:27042
# guarantees routing to the selected ADB device when multiple devices are connected.
if [[ "$MODE" == "--spawn" ]]; then
    exec frida -D "$SELECTED_DEVICE" -f "$TARGET" -l "$JS_FILE" --no-pause
else
    exec frida -D "$SELECTED_DEVICE" -f "$TARGET" -l "$JS_FILE"
fi