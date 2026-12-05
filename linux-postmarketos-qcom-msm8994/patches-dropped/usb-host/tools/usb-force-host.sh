#!/bin/sh
# Force the phone's USB port into host or device mode, bypassing the UC120
# Type-C chip (kernel r49+, where DWC3 is dual-role). Use host mode only with
# a hub or adapter that has its own power: the phone's 5 V output stays off.
# Host mode drops USB networking to the PC; connect over Wi-Fi.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/usb-force-host.sh host
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/usb-force-host.sh device
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
mode="${1:-host}"
case "$mode" in host|device) ;; *) echo "usage: $0 host|device" >&2; exit 1 ;; esac
log="$HOME/talkman/logs/usb-force-$mode-$(date +%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
ssh -t -o ConnectTimeout=8 "$phone" "sudo sh -c '
M=/sys/kernel/debug/usb/f9200000.usb/mode
[ -w \$M ] || { echo \"no \$M (needs kernel r49+ with a dual-role DWC3)\"; exit 1; }
echo \"mode before: \$(cat \$M)\"
echo $mode > \$M
sleep 8
echo \"mode after: \$(cat \$M)\"
echo == USB devices
for d in /sys/bus/usb/devices/*; do [ -r \$d/idVendor ] && echo \"\$(basename \$d) \$(cat \$d/idVendor):\$(cat \$d/idProduct) \$(cat \$d/manufacturer 2>/dev/null) \$(cat \$d/product 2>/dev/null)\"; done
echo == network interfaces; ls /sys/class/net
echo == kernel log; dmesg | grep -iE \"xhci|usb [0-9]|hub|dwc3|cdc_|ch397|ch336|1a86|enx|eth[0-9]|sd [0-9]|scsi|over-current|vbus\" | tail -30
'" 2>&1 | tee "$log"
echo "== saved: $log"
