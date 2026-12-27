#!/bin/sh
# Prints the interface size as a factor for QT_SCALE_FACTOR: 110 percent is
# 1.10. It comes from look.sizePercent in settings.json; without one it is 1.00.
file="${XDG_CONFIG_HOME:-$HOME/.config}/datum/settings.json"
n=$(sed -n 's/.*"sizePercent"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$file" 2>/dev/null | head -1)
[ "${n:-100}" -ge 80 ] 2>/dev/null && [ "${n:-100}" -le 200 ] || n=100
n=${n:-100}
printf '%d.%02d\n' $((n / 100)) $((n % 100))
