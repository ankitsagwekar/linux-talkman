#!/bin/sh
# USB host bring-up test (kernel r49+). Loads the debug uc120 module (poll
# fallback + trace) in place of the initramfs copy, then shows for N seconds
# every change in the UC120 registers, Type-C roles, USB devices and network
# interfaces. Plug and unplug the hub / adapter / disk while it runs.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/usb-host-test.sh [seconds]
# Asks for the phone's sudo password once (to reload uc120). With r50+ it
# first prints the registers read both ways (spi_mode 1 = old, 0 = Windows).
phone="${PHONE:-ankit@172.16.42.1}"
secs="${1:-180}"
log="$HOME/talkman/logs/usb-host-test-$(date +%Y%m%d-%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
echo "== log: $log"
ssh -t -o ConnectTimeout=8 "$phone" "
U=/sys/bus/spi/drivers/uc120/spi0.0
echo '== (re)loading uc120 from /lib/modules'
sudo sh -c 'rmmod uc120 2>/dev/null; modprobe uc120 trace=1 poll_ms=500' || echo 'reload failed'
sleep 3
echo \"uc120 poll_ms=\$(cat /sys/module/uc120/parameters/poll_ms 2>/dev/null) trace=\$(cat /sys/module/uc120/parameters/trace 2>/dev/null) spi_mode=\$(cat /sys/module/uc120/parameters/spi_mode 2>/dev/null)\"
if [ -e /sys/module/uc120/parameters/spi_mode ]; then
	for m in 1 0; do
		echo \$m | sudo tee /sys/module/uc120/parameters/spi_mode >/dev/null
		echo \"regs with spi_mode=\$m: \$(cat \$U/regs)\"
	done
fi
dmesg | grep -iE 'uc120|role switch' | tail -4
echo '== watching for $secs s: plug/unplug the hub now'
prev=''; end=\$((\$(date +%s) + $secs))
while [ \$(date +%s) -lt \$end ]; do
	r=\$(cat \$U/regs 2>/dev/null | cut -d' ' -f1-6)
	irq=\$(awk '/uc120/ {print \$2}' /proc/interrupts)
	roles=\"data=\$(cat /sys/class/typec/port0/data_role) power=\$(cat /sys/class/typec/port0/power_role) usbrole=\$(cat /sys/class/usb_role/*/role 2>/dev/null)\"
	vb=\$(for x in /sys/class/regulator/*; do [ \"\$(cat \$x/name 2>/dev/null)\" = otg-vbus ] && cat \$x/state; done)
	usb=\$(ls /sys/bus/usb/devices 2>/dev/null | tr '\n' ' ')
	net=\$(ls /sys/class/net | tr '\n' ' ')
	s=\"irq=\$irq \$r | \$roles vbus=\$vb | usb: \$usb| net: \$net\"
	[ \"\$s\" != \"\$prev\" ] && echo \"\$(date +%T) \$s\"
	prev=\"\$s\"; sleep 1
done
echo '== kernel log (uc120, usb, net):'
dmesg | grep -iE 'uc120|xhci|usb [0-9]|hub|dwc3|cdc_|r8152|ax88|enx|eth0|sd [0-9]|scsi' | tail -40
" 2>&1 | tee "$log"
