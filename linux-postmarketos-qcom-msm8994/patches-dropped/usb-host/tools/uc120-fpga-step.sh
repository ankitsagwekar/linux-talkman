#!/bin/sh
# Find which UC120 bitstream-upload step resets the phone (kernel r52+).
# Streams the phone's kernel log to this PC first, then reloads uc120 with
# fpga_stop=N, so the last step that ran is on the PC even if the phone dies.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/uc120-fpga-step.sh 1
#   step 1 = claim pins + read firmware only (no hardware change)
#   step 2 = also pulse CRESET_B      step 3 = also send the bitstream
#   step 0 = full upload
# Power the phone from a USB-A charger with an A-to-C cable. Asks for the
# phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
step="${1:?usage: $0 <fpga_stop step 0-3>}"
log="$HOME/talkman/logs/uc120-step$step-$(date +%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
ssh -o ServerAliveInterval=1 -o ServerAliveCountMax=3 "$phone" 'dmesg -w' > "$log" 2>&1 &
streamer=$!
sleep 2
echo "== fpga_stop=$step (log streams to $log)"
ssh -t -o ServerAliveInterval=1 -o ServerAliveCountMax=3 "$phone" \
	"sudo sh -c 'rmmod uc120 2>/dev/null; modprobe uc120 trace=1 poll_ms=500 fpga_stop=$step'; echo \"modprobe exit \$?\"; sleep 3; cat /sys/bus/spi/drivers/uc120/spi0.0/regs 2>&1"
echo "== ssh exit $? (255 = the phone went away)"
sleep 3
kill $streamer 2>/dev/null
echo "== last UC120 lines that reached the PC:"
grep -iE 'uc120|fpga|spi_qup|qup|Unable|Internal error|watchdog|panic' "$log" | tail -20
