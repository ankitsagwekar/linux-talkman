#!/bin/sh
# Measure what the display costs once the screen is off, in three steps:
#   A. as it is now, B. panel held in reset (TLMM GPIO 78 low),
#   C. also stop the display pipeline: ping-pong 0 auto-refresh (frame push to
#      the command-mode panel) and the INTF1/INTF2 timing engines (dual DSI).
# The screen can only come back with a reboot afterwards. Uses regpoke.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/display-off-test.sh
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
ssh -t -o ConnectTimeout=8 "$phone" 'sudo sh -c "
rp=/usr/local/bin/regpoke
B=/sys/class/power_supply/battery
avg() { s=0; n=0; while [ \$n -lt 40 ]; do s=\$((s + \$(cat \$B/current_now))); n=\$((n + 1)); sleep 0.5; done; echo \$((s / n / 1000)); }
echo \"battery \$(cat \$B/capacity)% \$(cat \$B/status); each step averages 20 s (positive = charging)\"
a=\$(avg); echo \"A. now:                         \$a mA\"
\$rp c 0xfd5114e4 0x2 >/dev/null; sleep 3
b=\$(avg); echo \"B. panel in reset:              \$b mA  (\$((b - a)) mA vs A)\"
\$rp w 0xfd971030 0x0 >/dev/null
\$rp w 0xfd96b800 0x0 >/dev/null
\$rp w 0xfd96c000 0x0 >/dev/null
sleep 3
c=\$(avg); echo \"C. + display pipeline stopped:  \$c mA  (\$((c - b)) mA vs B)\"
echo \"total saving vs A: \$((c - a)) mA\"
echo \"PP0 autorefresh=\$(\$rp r 0xfd971030) INTF1=\$(\$rp r 0xfd96b800) INTF2=\$(\$rp r 0xfd96c000)\"
"'
