#!/bin/sh
# Set the percentage at which UPower's charge limit stops charging. Run as root:
#   pkexec sh scripts/charge-limit.sh 60..95
# UPower takes its limit from the udev hardware database and reads it only when
# it starts. To undo this, delete the file below and run the last three commands.
set -eu
case "${1:-}" in
  6[0-9] | 7[0-9] | 8[0-9] | 9[0-5]) end=$1 ;;
  *) echo "usage: charge-limit.sh 60..95" >&2; exit 2 ;;
esac
[ "$(id -u)" = 0 ] || { echo "run this as root" >&2; exit 1; }
umask 022
mkdir -p /etc/udev/hwdb.d
# Charging starts again 10 below the limit, as in UPower's own default.
printf '# Written by DATUM (Settings > Power > Charge limit).\nbattery:*:*:dmi:*\n CHARGE_LIMIT=%s,%s\n' \
  "$((end - 10))" "$end" >/etc/udev/hwdb.d/62-datum-battery.hwdb
systemd-hwdb update
udevadm trigger --settle --action=change --subsystem-match=power_supply
systemctl restart upower.service
