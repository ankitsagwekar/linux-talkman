#!/bin/sh
# Stop charging at CHARGE_STOP percent and run from the charger alone ("bypass":
# the charger chip's charging is inhibited while the USB input stays on), then
# charge again when the battery falls to CHARGE_START percent. Settings in
# /etc/talkman-charge-limit.conf. Needs kernel 6.18.66-r3 or later (the
# charge_behaviour property of the qcom-smbchg USB power supply).
# CHARGE_STOP=0 turns the limit off.
CHARGE_STOP=80
CHARGE_START=75
INTERVAL=30
[ -r /etc/talkman-charge-limit.conf ] && . /etc/talkman-charge-limit.conf

U=/sys/class/power_supply/qcom-smbchg-usb
B=/sys/class/power_supply/battery
W=$U/charge_behaviour

# wait for the charger driver (it loads from the initramfs)
i=0; while [ ! -e "$W" ] && [ $i -lt 120 ]; do sleep 1; i=$((i + 1)); done
[ -e "$W" ] || { echo "no $W: kernel without charge_behaviour, charge limit not available"; exit 0; }
[ "$CHARGE_STOP" -gt 0 ] 2>/dev/null || { echo "charge limit off (CHARGE_STOP=$CHARGE_STOP)"; echo auto > "$W"; exit 0; }

set_mode() { # auto | inhibit-charge
	case "$(cat "$W")" in
	*"[$1]"*) ;;
	*) echo "$1" > "$W" && echo "charge_behaviour -> $1 (battery $cap%)" ;;
	esac
}

echo "charge limit: stop at $CHARGE_STOP%, charge again at $CHARGE_START% (every ${INTERVAL}s)"
while :; do
	cap=$(cat "$B/capacity" 2>/dev/null)
	online=$(cat "$U/online" 2>/dev/null)
	if [ -n "$cap" ]; then
		if [ "$online" = 1 ] && [ "$cap" -ge "$CHARGE_STOP" ]; then
			set_mode inhibit-charge
		elif [ "$cap" -le "$CHARGE_START" ] || [ "$online" != 1 ]; then
			set_mode auto
		fi
	fi
	sleep "$INTERVAL"
done
