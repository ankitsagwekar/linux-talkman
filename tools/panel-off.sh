#!/bin/sh
# Turn the Lumia 950 panel off by holding its reset line (TLMM GPIO 78,
# active low) low, and measure the battery current before and after.
# The 6.16 kernel has no display driver, so the panel can NOT be turned back
# on: the screen stays off until the next reboot. Uses /usr/local/bin/regpoke.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/panel-off.sh          measure + off
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/panel-off.sh show     pin state only
# TLMM GPIO 78: CFG 0xfd5114e0 (func bits 5:2, OE bit 9), IN_OUT 0xfd5114e4
# (in bit 0, out bit 1). Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
act="${1:-off}"
ssh -t -o ConnectTimeout=8 "$phone" "sudo sh -c '
CFG=0xfd5114e0; IO=0xfd5114e4
B=/sys/class/power_supply/battery
show() {
	c=\$(regpoke r \$CFG); i=\$(regpoke r \$IO)
	echo \"GPIO78 cfg=\$c (func=\$(( (c >> 2) & 15 )) oe=\$(( (c >> 9) & 1 ))) io=\$i (in=\$(( i & 1 )) out=\$(( (i >> 1) & 1 )))\"
}
avg() {
	s=0; n=0
	while [ \$n -lt 40 ]; do s=\$((s + \$(cat \$B/current_now))); n=\$((n + 1)); sleep 0.5; done
	echo \$((s / n / 1000))
}
show
[ \"$act\" = show ] && exit 0
c=\$(regpoke r \$CFG)
if [ \$(( (c >> 2) & 15 )) -ne 0 ] || [ \$(( (c >> 9) & 1 )) -ne 1 ]; then
	echo \"GPIO78 is not a GPIO output (func/oe above): not touching it\"; exit 1
fi
echo \"battery \$(cat \$B/capacity)% \$(cat \$B/status); averaging current for 20 s with the panel on (screen may be blanked)...\"
before=\$(avg); echo \"  before: \$before mA (positive = charging)\"
regpoke c \$IO 0x2 >/dev/null
echo \"panel reset asserted:\"; show
sleep 3
echo \"averaging current for 20 s with the panel in reset...\"
after=\$(avg); echo \"  after:  \$after mA\"
echo \"difference: \$((after - before)) mA (positive = saving)\"
'"
