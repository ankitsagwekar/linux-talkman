#!/bin/sh
# Does the hub cut the phone's power when it is configured? Samples the USB
# charger input every 0.1 s while switching the port device -> host, then
# prints the samples next to the USB kernel log (same clock: seconds since
# boot). Keep the hub and its charger connected.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/usb-host-power-watch.sh
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
log="$HOME/talkman/logs/usb-host-power-$(date +%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
ssh -t -o ConnectTimeout=8 "$phone" "sudo sh -c '
M=/sys/kernel/debug/usb/f9200000.usb/mode
U=\$(ls -d /sys/class/power_supply/*usb* 2>/dev/null | head -1)
B=/sys/class/power_supply/battery
echo \"charger input: \$U\"
( end=\$((\$(cut -d. -f1 /proc/uptime) + 15)); prev=\"\"
  while [ \$(cut -d. -f1 /proc/uptime) -lt \$end ]; do
	s=\"usb_online=\$(cat \$U/online 2>/dev/null) usb_present=\$(cat \$U/present 2>/dev/null) batt=\$(cat \$B/status) \$((\$(cat \$B/current_now)/1000))mA\"
	[ \"\$s\" != \"\$prev\" ] && echo \"[\$(cut -d\" \" -f1 /proc/uptime)] POWER \$s\"
	prev=\"\$s\"; sleep 0.1
  done ) &
sleep 1
echo device > \$M; sleep 3
echo \"[\$(cut -d\" \" -f1 /proc/uptime)] SWITCH to host\"
echo host > \$M
wait
echo == USB log
dmesg | grep -iE \"usb [0-9]-|hub 1-|disconnect|error\" | tail -12
'" 2>&1 | tee "$log"
echo "== saved: $log"
