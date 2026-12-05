#!/bin/sh
# Install the newest uc120.ko (from ~/talkman/ota) into the phone's
# /lib/modules, and copy the phone's own UC120 calibration file from its DPP
# partition (MMO/ice5lp_2k_cal.bin, read-only mount) to
# /lib/firmware/lattice/ice5lp_2k_cal.bin, where the driver looks for it.
# The calibration file never leaves the phone. Asks for the sudo password.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-uc120.sh
set -eu
t="$HOME/talkman/tools"
phone="${PHONE:-ankit@172.16.42.1}"
sh "$t/install-modules.sh" drivers/usb/typec/uc120.ko
ssh -t "$phone" 'sudo sh -c "
m=/tmp/ro-dpp; mkdir -p \$m
mount -o ro /dev/disk/by-partlabel/DPP \$m
install -Dm644 \$m/MMO/ice5lp_2k_cal.bin /lib/firmware/lattice/ice5lp_2k_cal.bin
umount \$m
ls -l /lib/firmware/lattice/ice5lp_2k_cal.bin"'
echo "== installed; now run: PHONE=$phone sh $t/usb-host-test.sh"
