#!/bin/sh

# Determine monitor names dynamically instead of hardcoding them: xrandr output
# names differ across GPU drivers/docks, and a fixed name that doesn't match
# the real hardware makes bspc silently fail to create any desktop at all.
# HOME может быть неверным при запуске через GDM (например, /root) — чиним:
if [ -z "$HOME" ] || [ "$HOME" = "/" ] || [ "$HOME" = "/root" ]; then
	HOME=$(getent passwd "$(id -un 2>/dev/null || whoami)" | cut -d: -f6)
	export HOME
fi

CONNECTED_MONITORS=$(xrandr -q | grep " connected" | awk '{print $1}')
INTERNAL_MONITOR=$(echo "$CONNECTED_MONITORS" | grep -E '^(eDP|LVDS)' | head -n1)
EXTERNAL_MONITOR=$(echo "$CONNECTED_MONITORS" | grep -vE '^(eDP|LVDS)' | head -n1)

# No laptop panel found (e.g. desktop PC) - treat the only monitor as internal
# and skip the dual-monitor layout below.
if [ -z "$INTERNAL_MONITOR" ]; then
  INTERNAL_MONITOR="$EXTERNAL_MONITOR"
  EXTERNAL_MONITOR=""
fi

bspc config remove_disabled_monitors true
bspc config remove_unplugged_monitors true

# Свои рабочие столы внешнего монитора: 101 102 103 (на ноутбуке — 1..10 подряд).
# Имена столов общие для всего bspwm, поэтому номера не должны повторяться на двух мониторах.
# Внешние столы специально названы 101..103, чтобы не занимать 4..6: тогда добавление стола
# на ноутбуке даёт следующий номер (4, 5, ...), и super+N находит его по имени.
EXT_DESKTOPS="101 102 103"
EXT_RE='^(101|102|103)$'

# Everything that was on the external monitor comes to the laptop screen: windows of its desktops
# go to desktop 1, then those desktops go away. Столы ищутся по имени, а не по монитору: когда
# монитор отключается, bspwm успевает перенести их на ноутбук сам.
collapse_external() {
  # first start of the session: name the default desktop(s) — windows need somewhere to go
  bspc query -D --names | grep -qx 1 || bspc monitor "$INTERNAL_MONITOR" -d 1 2 3

  for desktop in $EXT_DESKTOPS ext; do
    bspc query -D -d "$desktop" >/dev/null 2>&1 || continue
    for node in $(bspc query -N -d "$desktop" -n .window); do
      bspc node "$node" -d 1
    done
    bspc desktop "$desktop" -r
  done

  bspc monitor "$INTERNAL_MONITOR" -o 1 2 3
}

# Position and resolution chosen in monitor-setup for this monitor (default: right of the laptop, its own mode)
POSITION=none
if [ -n "$EXTERNAL_MONITOR" ]; then
  set -- $(python3 "$HOME/bin/monitor-setup" --layout "$EXTERNAL_MONITOR")
  POSITION=${1:-right} MODE=${2:-auto} RATE=${3:-auto} ORIENTATION=${4:-normal}
  case "$ORIENTATION" in
    normal|left|inverted|right) ;;
    *) ORIENTATION=normal ;;
  esac
  if [ "$MODE" = auto ]; then
    MODE_ARGS="--auto"
  else
    MODE_ARGS="--mode $MODE"
    [ "$RATE" != auto ] && MODE_ARGS="$MODE_ARGS --rate $RATE"
  fi
fi

# Internal monitor stays primary (the panel lives there)
# Используем текущее разрешение монитора вместо захардкоженного 1920x1200
CURRENT_MODE=$(xrandr --current | awk -v o="$INTERNAL_MONITOR" '$1 == o {for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+x[0-9]+\+/) {split($i, a, "+"); print a[1]; exit}}')
[ -z "$CURRENT_MODE" ] && CURRENT_MODE=1920x1200
xrandr --output "$INTERNAL_MONITOR" --primary --mode "$CURRENT_MODE" --pos 0x0 --rotate normal

case "$POSITION" in
  left|right|above|below)
    case "$POSITION" in
      left)  PLACE="--left-of" ;;
      right) PLACE="--right-of" ;;
      above) PLACE="--above" ;;
      below) PLACE="--below" ;;
    esac
    bspc config merge_overlapping_monitors false
    # --scale 1x1 undoes the scaling of the mirror mode; --rotate применяет выбранную ориентацию
    xrandr --output "$EXTERNAL_MONITOR" $MODE_ARGS --rotate "$ORIENTATION" --scale 1x1 $PLACE "$INTERNAL_MONITOR"

    # bspwm подхватывает RandR-изменение не мгновенно: ждём, пока монитор появится в bspwm,
    # иначе первые bspc ниже молча не найдут его и столы не создадутся
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      bspc query -M -m "$EXTERNAL_MONITOR" >/dev/null 2>&1 && break
      sleep 0.2
    done

    # Свои столы внешнего монитора (101 102 103), на ноутбуке остаются 1 2 3
    bspc query -D --names | grep -qx 1 || bspc monitor "$INTERNAL_MONITOR" -d 1 2 3
    for desktop in $EXT_DESKTOPS; do
      if bspc query -D -d "$desktop" >/dev/null 2>&1; then
        # стол уже существует (создан до подключения или остался от прошлого раза) — переезжает целиком
        bspc desktop "$desktop" --to-monitor "$EXTERNAL_MONITOR"
      else
        bspc monitor "$EXTERNAL_MONITOR" -a "$desktop"
      fi
    done

    # Всё чужое на внешнем мониторе (старый стол ext, стол Desktop): окна переезжают в первый
    # стол внешнего монитора, сам стол удаляется
    for desktop in $(bspc query -D --names -m "$EXTERNAL_MONITOR" | grep -vE "$EXT_RE"); do
      for node in $(bspc query -N -d "$desktop" -n .window); do
        bspc node "$node" -d 101
      done
      bspc desktop "$desktop" -r
    done

    # Remove default desktop created by bspwm and put the desktops in order on both monitors
    bspc desktop Desktop --remove 2>/dev/null
    bspc monitor "$INTERNAL_MONITOR" -o 1 2 3
    bspc monitor "$EXTERNAL_MONITOR" -o 101 102 103
    ;;
  mirror)
    # the same picture on both: the external monitor shows the whole laptop screen, scaled to its mode;
    # bspwm merges the overlapping monitor into the laptop one
    bspc config merge_overlapping_monitors true
    xrandr --output "$EXTERNAL_MONITOR" $MODE_ARGS --rotate "$ORIENTATION" --same-as "$INTERNAL_MONITOR" \
      --scale-from "$(xrandr --current | awk -v o="$INTERNAL_MONITOR" '$1 == o {for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+x[0-9]+\+/) {split($i, a, "+"); print a[1]; exit}}')"
    collapse_external
    ;;
  *)
    # no external monitor, or it was turned off in monitor-setup.
    # An unplugged monitor that is still enabled keeps its area: turn it off so bspwm drops it
    [ "$POSITION" = off ] && xrandr --output "$EXTERNAL_MONITOR" --off
    for output in $(xrandr --current | awk '/ disconnected [0-9]+x[0-9]+\+/{print $1}'); do
      xrandr --output "$output" --off
    done
    collapse_external
    ;;
esac

# the off-screen monitor of minimized windows: bspwm may drop it on a screen change and show its windows
sleep 0.3
python3 "$HOME/bin/minimize" ensure

# polybar keeps the coordinates it started with: when the laptop screen moved (e.g. the second monitor
# went to the left, so the laptop now starts at x=1366), or the second monitor appeared / went away,
# restart the bars so each follows its own screen.
# At login the bars are not running yet, bspwmrc starts them after this script.
GEOMETRY_FILE="${XDG_RUNTIME_DIR:-/tmp}/monitor-geometry"
GEOMETRY=$(xrandr --current | awk '/ connected/{g=""; for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+x[0-9]+\+/) {g=$i; break} if (g != "") print $1, g}' | paste -sd';' -)
# сколько баров должно быть: один на ноутбуке плюс один на внешнем мониторе (в режиме дубля
# мониторов bspwm сливает их в один — второй бар не нужен)
EXPECTED_BARS=1
if [ -n "$EXTERNAL_MONITOR" ] && [ "$POSITION" != mirror ] && [ "$POSITION" != off ] \
   && bspc query -M -m "$EXTERNAL_MONITOR" >/dev/null 2>&1; then
  EXPECTED_BARS=2
fi
RUNNING_BARS=$(pgrep -cx polybar)
if [ "$GEOMETRY" != "$(cat "$GEOMETRY_FILE" 2>/dev/null)" ] || [ "$RUNNING_BARS" -ne "$EXPECTED_BARS" ]; then
  echo "$GEOMETRY" > "$GEOMETRY_FILE"
  [ "$RUNNING_BARS" -gt 0 ] && bash "$HOME/.config/polybar/launch.sh" >/dev/null 2>&1
fi
