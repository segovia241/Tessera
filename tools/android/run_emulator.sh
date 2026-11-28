#!/bin/sh
# Starts the "tessera" Android emulator made by setup_emulator.sh (KVM, host GPU, no snapshots so
# it starts clean), waits until Android has booted and prints the device:
#   tools/android/run_emulator.sh
SDK="$HOME/Android/Sdk"
"$SDK/emulator/emulator" -avd tessera -gpu host -no-snapshot -no-boot-anim -memory 2048 >/dev/null 2>&1 &
"$SDK/platform-tools/adb" wait-for-device
until [ "$("$SDK/platform-tools/adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 2; done
"$SDK/platform-tools/adb" devices
