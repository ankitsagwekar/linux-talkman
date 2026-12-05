#!/bin/sh
# Bring a running phone to kernel r55 / device package r12 (no USB host mode,
# no CPU scaling) and remove what the USB host experiments (r49-r54) left on
# it, then reboot:
#   1. kernel + device tree (ota-update.sh; the running kernel stays as the
#      GRUB "previous kernel (fallback)")
#   2. uc120.ko from r55 (replaces the debug build in /lib/modules)
#   3. removes talkman-usb-host.service, its script, the NetworkManager
#      Ethernet file and the UC120 firmware files in /lib/firmware/lattice
#   4. GRUB config back to two entries (normal + fallback)
# Asks for the phone's sudo password a few times. Over Wi-Fi:
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-r55.sh
set -eu
t="$HOME/talkman/tools"
phone="${PHONE:-ankit@172.16.42.1}"
pkg="$HOME/talkman/ota/linux-postmarketos-qcom-msm8994-6.16-r55.apk"
[ -f "$pkg" ] || { echo "missing $pkg" >&2; exit 1; }
echo "### 1/4 kernel $(basename "$pkg")"
sh "$t/ota-update.sh" "$pkg"
echo "### 2/4 uc120.ko"
sh "$t/install-modules.sh" drivers/usb/typec/uc120.ko
echo "### 3/4 remove USB host leftovers"
ssh -t "$phone" 'sudo sh -c "
systemctl disable talkman-usb-host.service 2>/dev/null || true
rm -f /usr/lib/systemd/system/talkman-usb-host.service /usr/libexec/talkman-usb-host.sh \
	/etc/NetworkManager/conf.d/90-talkman-ethernet.conf \
	/lib/firmware/lattice/uc120.bin /lib/firmware/lattice/ice5lp_2k_cal.bin
rmdir /lib/firmware/lattice 2>/dev/null || true
systemctl daemon-reload
echo removed"'
echo "### 4/4 GRUB config (two entries)"
sh "$t/install-grub-cfg.sh"
echo "### rebooting"
ssh -t "$phone" 'sudo reboot' || true
