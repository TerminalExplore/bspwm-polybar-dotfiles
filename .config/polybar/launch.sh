#!/usr/bin/env bash

# Terminate already running bar instances
killall -q polybar
# wait for the old bars to exit, otherwise two bars stay on screen after a quick restart
for _ in $(seq 20); do
	pgrep -x polybar >/dev/null || break
	sleep 0.1
done
killall -q -9 polybar
# module scripts of the old bar outlive it (their sh parent stays); stop them before the new bar starts its own
pkill -f '[b]in/fnrow-watch'
pkill -f '[b]in/minimized-watch'
pkill -f '[b]in/player-watch'
pkill -f '[b]in/battery-watch'
pkill -f '[b]in/mouse-battery'
pkill -f '[b]in/desktop-bar'
pkill -f '[b]in/bt-watch'
pkill -f '[b]in/tray-chevron'
pkill -f '[b]in/tray-space'
pkill -f '[b]in/weather-watch'

# Launch bar1 and bar2
echo "---" | tee -a /tmp/polybar1.log /tmp/polybar2.log

# Auto-detect the monitor for [bar/top], т.к. идентификатор (eDP-1 и т.п.) зависит от железа пользователя
export MONITOR=$(xrandr --query | awk '/ primary/{print $1; exit}')
[ -z "$MONITOR" ] && export MONITOR=$(xrandr --query | awk '/ connected/{print $1; exit}')

# Auto-detect a second connected monitor for [bar/top_external] instead of hardcoding
# "HDMI-1-1" - имя внешнего монитора зависит от порта/видеокарты пользователя
export MONITOR_EXTERNAL=$(xrandr --query | awk -v skip="$MONITOR" '/ connected/{if ($1 != skip) {print $1; exit}}')

# Auto-detect the battery device for [module/battery], т.к. имя отличается между
# производителями (BAT0, BAT1 и т.д.) - тот же фикс, что и в bin/battery-alert
BATTERY_PATH=$(find /sys/class/power_supply -maxdepth 1 -name 'BAT*' 2>/dev/null | head -n1)
[ -n "$BATTERY_PATH" ] && export BATTERY=$(basename "$BATTERY_PATH")

# Auto-detect the backlight device for [module/backlight] вместо захардкоженного
# "amdgpu_bl2" - тот же фикс, что и в bin/brightness
BACKLIGHT_PATH=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 2>/dev/null | head -n1)
[ -n "$BACKLIGHT_PATH" ] && export BACKLIGHT_CARD=$(basename "$BACKLIGHT_PATH")

# CPU temperature for [module/temperature]: thermal_zone0 (acpitz) is a constant 20°C on this laptop,
# the real sensor is k10temp (AMD) / coretemp (Intel); the hwmon number changes between boots
for hwmon in /sys/class/hwmon/hwmon*; do
	case "$(cat "$hwmon/name" 2>/dev/null)" in
		k10temp|zenpower|coretemp) export CPU_TEMP_PATH="$hwmon/temp1_input" ;;
		amdgpu|radeon|nouveau) export GPU_TEMP_PATH="$hwmon/temp1_input" ;;
		nvme) export SSD_TEMP_PATH="$hwmon/temp1_input" ;;   # "Composite" sensor of the NVMe SSD
	esac
done

# Auto-detect the wireless interface for [module/wlan] вместо захардкоженного "wlan0"
export WLAN_IFACE=$(ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^wl/{print $2; exit}')

# Auto-detect the wired interface for [module/eth] вместо захардкоженного "enp1s0"
export ETH_IFACE=$(ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^(en|eth)/{print $2; exit}')

# Bars on both monitors: [bar/top] on the laptop screen, [bar/top_external] on the second one.
# Each bar shows only the desktops of its own monitor (pin-workspaces in modules.ini).
polybar top -r >>/tmp/polybar1.log 2>&1 & disown
echo "Polybar launched on primary monitor: $MONITOR"

if [ -n "$MONITOR_EXTERNAL" ] && bspc query -M -m "$MONITOR_EXTERNAL" >/dev/null 2>&1; then
	polybar top_external -r >>/tmp/polybar2.log 2>&1 & disown
	echo "Polybar launched on external monitor: $MONITOR_EXTERNAL"
	EXTERNAL_BAR=1
else
	EXTERNAL_BAR=0
fi


# BEGIN POLYBAR ALIGNMENT

sleep 1

while IFS= read -r monitor; do
    bspc query -M -m "$monitor" >/dev/null 2>&1 || continue

    bspc config -m "$monitor" bottom_padding 0
    bspc config -m "$monitor" left_padding 0
    bspc config -m "$monitor" right_padding 0

    if [ "$monitor" = "$MONITOR" ] || { [ "$EXTERNAL_BAR" = 1 ] && [ "$monitor" = "$MONITOR_EXTERNAL" ]; }; then
        # на этом мониторе есть бар — окна не должны уезжать под него
        bspc config -m "$monitor" top_padding 32
    else
        bspc config -m "$monitor" top_padding 0
    fi

    while IFS= read -r desktop; do
        bspc config -d "$desktop" top_padding 0
        bspc config -d "$desktop" bottom_padding 0
    done < <(bspc query -D -m "$monitor")

done < <(xrandr --query | awk '$2 == "connected" {print $1}')

# END POLYBAR ALIGNMENT
