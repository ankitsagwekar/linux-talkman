#!/bin/sh
# Rough CPU benchmark on the phone: a fixed shell loop timed with /proc/uptime,
# once on each core alone and once on every online core at the same time.
# Needs no password.
#   sh ~/talkman/tools/cpu-bench.sh [loops]     (default 400000)
n="${1:-400000}"
. "$(dirname "$0")/phone.sh"
ssh -o ConnectTimeout=5 "$phone" "
L='i=0; while [ \$i -lt $n ]; do i=\$((i+1)); done'
up() { cut -d' ' -f1 /proc/uptime | tr -d .; }
echo \"online CPUs: \$(cat /sys/devices/system/cpu/online)\"
f=/sys/devices/system/cpu/cpu0/cpufreq
if [ -d \$f ]; then echo \"scaling on: \$(cat \$f/scaling_governor), max \$(cat \$f/scaling_max_freq) kHz\"; else echo 'scaling off (firmware clocks)'; fi
cpus=\$(grep -c ^processor /proc/cpuinfo)
for c in \$(seq 0 \$((cpus - 1))); do
	s=\$(up); taskset -c \$c sh -c \"\$L\"; e=\$(up)
	echo \"one core, cpu\$c: \$(( (e - s) * 10 )) ms\"
done
s=\$(up)
for c in \$(seq 0 \$((cpus - 1))); do taskset -c \$c sh -c \"\$L\" & done; wait
e=\$(up)
echo \"all \$cpus cores at once: \$(( (e - s) * 10 )) ms (\$cpus x $n loops)\"
for z in /sys/class/thermal/thermal_zone*; do [ \$(cat \$z/type) = msm-therm ] && echo \"msm-therm: \$((\$(cat \$z/temp) / 1000)) C\"; done
"
