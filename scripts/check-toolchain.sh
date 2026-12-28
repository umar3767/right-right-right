#!/usr/bin/env bash
# Read-only discovery of tools in the active development worker.
# Reports actual presence; does not install packages or claim game readiness.
set -u
printf 'Toolchain discovery (current worker)\n'
for tool in godot godot4 blender java javac sdkmanager adb apksigner ffmpeg git python3; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf 'FOUND   %-12s %s\n' "$tool" "$(command -v "$tool")"
  else
    printf 'MISSING %-12s (may exist under SDK or an alternate binary name)\n' "$tool"
  fi
done
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [ -n "$sdk" ] && [ -d "$sdk" ]; then
  printf 'Android SDK: %s\n' "$sdk"
  for dir in platforms build-tools platform-tools cmdline-tools; do
    if [ -d "$sdk/$dir" ]; then
      printf '  %s present\n' "$dir"
    else
      printf '  %s missing\n' "$dir"
    fi
  done
else
  printf 'Android SDK: no valid ANDROID_SDK_ROOT/ANDROID_HOME; locate or set up SDK.\n'
fi
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates"
if [ -d "$templates" ]; then
  printf 'Godot export template directories: %s\n' "$templates"
  find "$templates" -mindepth 1 -maxdepth 1 -type d -printf '  %f\n'
else
  printf 'Godot templates: default directory missing; locate matching templates.\n'
fi
printf 'Next: pin versions, verify dependencies/assets and build/test per AGENTS.md.\n'
