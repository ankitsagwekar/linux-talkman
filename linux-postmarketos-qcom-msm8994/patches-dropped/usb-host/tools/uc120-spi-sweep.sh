#!/bin/sh
# Find the SPI settings the UC120 answers to (kernel r53+ uc120.ko).
# Reloads uc120 once (FPGA upload off), then for SPI clock mode 0-3 and both
# register read framings re-runs the D0 writes and dumps the registers.
# A working setting shows reg4/reg5 matching the cached values and, with a
# charger attached, a non-zero state in reg2. Never resets the FPGA.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/uc120-spi-sweep.sh
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
log="$HOME/talkman/logs/uc120-spi-sweep-$(date +%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
ssh -t -o ConnectTimeout=8 "$phone" 'sudo sh -c "
P=/sys/module/uc120/parameters
U=/sys/bus/spi/drivers/uc120/spi0.0
rmmod uc120 2>/dev/null; modprobe uc120 fpga=0 poll_ms=0 trace=0 || { echo modprobe failed; exit 1; }
sleep 2
[ -e \$P/spi_clk_mode ] || { echo \"this uc120.ko has no spi_clk_mode (install r53)\"; exit 1; }
for m in 0 1 2 3; do
	echo \$m > \$P/spi_clk_mode
	echo 1 > \$U/reinit 2>/dev/null || echo \"  reinit failed in mode \$m\"
	for f in 0 1; do
		echo \$f > \$P/spi_mode
		echo \"clk mode \$m, framing \$f: \$(cat \$U/regs)\"
	done
done
echo -1 > \$P/spi_clk_mode
echo 0 > \$P/spi_mode
"' 2>&1 | tee "$log"
echo "== saved: $log"
