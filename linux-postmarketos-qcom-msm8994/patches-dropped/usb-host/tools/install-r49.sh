#!/bin/sh
# Install the r49 USB host test kernel on a running phone, then reboot it:
#   1. kernel + device tree with USB dual role (ota-update.sh; the running
#      kernel stays as the GRUB "previous kernel (fallback)")
#   2. the debug uc120.ko into /lib/modules (install-modules.sh). The
#      initramfs keeps the old uc120; tools/usb-host-test.sh swaps it in.
# Asks for the phone's sudo password a few times. Works over Wi-Fi:
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-r49.sh
set -eu
t="$HOME/talkman/tools"
phone="${PHONE:-ankit@172.16.42.1}"
pkg="$HOME/talkman/ota/linux-postmarketos-qcom-msm8994-6.16-r49.apk"
[ -f "$pkg" ] || { echo "missing $pkg" >&2; exit 1; }
echo "### 1/2 kernel $(basename "$pkg")"
sh "$t/ota-update.sh" "$pkg"
echo "### 2/2 uc120 debug module"
sh "$t/install-modules.sh" drivers/usb/typec/uc120.ko
echo "### rebooting; then run: PHONE=$phone sh $t/usb-host-test.sh"
ssh -t "$phone" 'sudo reboot' || true
