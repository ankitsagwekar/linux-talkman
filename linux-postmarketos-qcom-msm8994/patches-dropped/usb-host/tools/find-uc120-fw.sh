#!/bin/sh
# Look for the UC120 (Lattice iCE5LP-2K FPGA) bitstream and calibration file
# on the phone's Windows partitions (MainOS, EFIESP, PLAT, DPP), read-only, and
# copy the candidates to ~/talkman/firmware/uc120/ for inspection.
# Asks for the phone's sudo password. Works over Wi-Fi:
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/find-uc120-fw.sh
phone="${PHONE:-ankit@172.16.42.1}"
out="$HOME/talkman/firmware/uc120"; mkdir -p "$out"
ssh -t -o ConnectTimeout=8 "$phone" 'sudo sh -c "
rm -rf /tmp/uc120fw; mkdir -p /tmp/uc120fw
for p in MainOS EFIESP PLAT DPP; do
	d=/dev/disk/by-partlabel/\$p; [ -b \$d ] || continue
	m=/tmp/ro-\$p; mkdir -p \$m
	mount -o ro \$d \$m 2>/dev/null || mount -t ntfs3 -o ro \$d \$m 2>/dev/null || { echo \"\$p: cannot mount\"; continue; }
	echo \"== \$p\"
	find \$m -xdev -type f \( -iname \"*uc120*\" -o -iname \"*ice5*\" -o -iname \"*ice40*\" -o -iname \"*lattice*\" -o -iname \"*typec*\" -o -iname \"*usbc*\" -o -iname \"*_cal.bin\" \) 2>/dev/null | while read f; do
		echo \"  \$(stat -c %s \"\$f\") \$f\"
		cp \"\$f\" /tmp/uc120fw/\$p-\$(basename \"\$f\")
	done
	find \$m/Windows/System32/DriverStore/FileRepository -maxdepth 1 -type d -iname \"*uc120*\" 2>/dev/null | sed \"s/^/  driver package: /\"
	umount \$m
done
chmod -R a+r /tmp/uc120fw; ls -la /tmp/uc120fw"'
scp -r "$phone:/tmp/uc120fw/." "$out/" 2>/dev/null && ls -la "$out"
