#!/usr/bin/env bash
# MiniBook X U300. Run in a GNOME Terminal as your normal user.
set -u
umask 077
mode=${1:-check}
case "$mode" in
  check|everyday|travel|tablet|restore) ;;
  *) echo 'Usage: bash minibook-gnome.sh [check|everyday|travel|tablet|restore]' >&2; exit 2 ;;
esac
if [[ $mode == check ]]; then
  echo 'MiniBook X  /  read-only checks'
  printf 'Kernel       %s\n' "$(uname -r)"
  printf 'Session      %s   %s\n' "${XDG_CURRENT_DESKTOP:-unknown}" "${XDG_SESSION_TYPE:-unknown}"
  if [[ -d /sys/firmware/efi ]]; then echo 'UEFI         yes'; else echo 'UEFI         unavailable'; fi
  if [[ -r /proc/cpuinfo ]]; then grep -m1 -i 'model name' /proc/cpuinfo; fi
  for f in /sys/class/drm/card*-DSI-*/modes; do
    if [[ -r $f ]]; then printf '%s\n' "$f"; cat "$f"; fi
  done
  for tool in gsettings monitor-sensor vainfo powerprofilesctl; do
    if command -v "$tool" >/dev/null; then echo "$tool available"; else echo "$tool missing"; fi
  done
  if command -v powerprofilesctl >/dev/null; then powerprofilesctl get || echo 'Profile service unavailable.'; fi
  echo 'Choose everyday, travel, tablet or restore as the last argument.'
  echo 'See Dual boot.txt for rotation, graphics and sleep tests.'
  exit 0
fi
if (( EUID == 0 )) || [[ ${XDG_CURRENT_DESKTOP:-} != *GNOME* ]] || ! command -v gsettings >/dev/null; then
  echo 'Run this from your normal GNOME desktop without sudo.' >&2
  exit 1
fi
state="${XDG_STATE_HOME:-$HOME/.local/state}/minibook-u300"
if [[ $mode == restore && ! -d $state ]]; then echo 'No saved settings.'; exit 0; fi
mkdir -p -- "$state" || exit 1
if [[ -L $state || ! -O $state ]]; then echo 'Check ownership of the settings folder.' >&2; exit 1; fi
if ! mkdir "$state/busy" 2>/dev/null; then echo "Check for another copy running. Lock directory at $state/busy"; exit 1; fi
trap 'rmdir -- "$state/busy"' EXIT
failed=0
read_key() {
  if [[ $1 == profile ]]; then powerprofilesctl get 2>/dev/null; else gsettings get "$1" "$2" 2>/dev/null; fi
}
write_key() {
  if [[ $1 == profile ]]; then powerprofilesctl set "$3"; else gsettings set "$1" "$2" "$3"; fi
}
change() {
  local schema=$1 key=$2 value=$3 base="$state/$1.$2" current saved last
  if [[ $value == restore && ! -f $base.orig ]]; then return; fi
  if [[ $schema != profile ]] && [[ $(LC_ALL=C gsettings writable "$schema" "$key" 2>/dev/null) != true ]]; then
    echo "Skipped $key (unavailable or locked)."
    return
  fi
  if ! current=$(read_key "$schema" "$key") || [[ -z $current ]]; then
    echo "Skipped $key (service unavailable)."
    return
  fi
  if [[ $value == restore ]]; then
    IFS= read -r saved < "$base.orig" || { failed=1; return; }
    if [[ -f $base.last ]]; then
      IFS= read -r last < "$base.last" || { failed=1; return; }
      if [[ $current != "$last" && $current != "$saved" ]]; then
        echo "Kept your newer setting for $key."
        rm -f -- "$base.last" "$base.orig"
        return
      fi
    fi
    if [[ $current == "$saved" ]] || write_key "$schema" "$key" "$saved"; then
      rm -f -- "$base.last" "$base.orig"
      echo "Restored $key."
    else
      failed=1
    fi
    return
  fi
  if [[ ! -f $base.orig ]]; then
    printf '%s\n' "$current" > "$base.orig" || { failed=1; return; }
  fi
  if write_key "$schema" "$key" "$value"; then
    current=$(read_key "$schema" "$key") || { failed=1; return; }
    printf '%s\n' "$current" > "$base.last" || failed=1
    printf '%s = %s\n' "$key" "$current"
  else
    echo "Unable to set $key."
    failed=1
  fi
}
idle=240; sleep_time=600; profile=balanced; keyboard=restore; lock=restore
case "$mode" in
  travel) idle=120; sleep_time=300; profile=power-saver ;;
  tablet) idle=480; sleep_time=900; keyboard=true; lock=false ;;
esac
apply() {
  if [[ $mode == restore ]]; then change "$1" "$2" restore; else change "$1" "$2" "$3"; fi
}
apply org.gnome.desktop.interface show-battery-percentage true
apply org.gnome.desktop.peripherals.touchpad tap-to-click true
apply org.gnome.desktop.session idle-delay "uint32 $idle"
apply org.gnome.settings-daemon.plugins.power idle-dim true
apply org.gnome.settings-daemon.plugins.power sleep-inactive-battery-timeout "$sleep_time"
apply org.gnome.desktop.a11y.applications screen-keyboard-enabled "$keyboard"
rotation=org.gnome.desktop.peripherals.touchscreen
if ! gsettings get "$rotation" orientation-lock >/dev/null 2>&1; then
  rotation=org.gnome.settings-daemon.peripherals.touchscreen
fi
apply "$rotation" orientation-lock "$lock"
if command -v powerprofilesctl >/dev/null; then apply profile power "$profile"; fi
echo "Finished $mode. Check GNOME Power settings before relying on suspend."
exit "$failed"
