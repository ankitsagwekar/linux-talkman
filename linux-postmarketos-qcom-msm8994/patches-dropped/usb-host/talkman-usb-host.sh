#!/bin/sh
# USB host boot: when the kernel command line has dwc3_qcom_legacy.usb_host=1
# (GRUB entry "USB host"), switch the USB-C port to host mode so a powered
# hub, Ethernet adapter or disk works. The kernel has already set the host
# PHY tuning. The UC120 Type-C chip can not detect attached devices yet, so
# the role is chosen at boot. Host mode has no USB networking to a PC.
grep -qw 'dwc3_qcom_legacy.usb_host=1' /proc/cmdline || exit 0

M=/sys/kernel/debug/usb/f9200000.usb/mode
mountpoint -q /sys/kernel/debug || mount -t debugfs debugfs /sys/kernel/debug
i=0
while [ ! -w "$M" ] && [ $i -lt 30 ]; do sleep 1; i=$((i + 1)); done
[ -w "$M" ] || { echo "no $M: USB host mode not available"; exit 1; }
echo host > "$M"
echo "USB port switched to host mode ($(cat "$M"))"
