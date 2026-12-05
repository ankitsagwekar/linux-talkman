#!/bin/sh
# Install kernel r51 (UC120 SPI clock pin, FPGA bitstream upload) on a
# running phone, then reboot it:
#   1. kernel + device tree (ota-update.sh; the running kernel stays as the
#      GRUB "previous kernel (fallback)")
#   2. uc120.ko into /lib/modules (the initramfs keeps an older uc120;
#      tools/usb-host-test.sh swaps the new one in after boot)
#   3. the UC120 bitstream ~/talkman/firmware/uc120/uc120.bin (from
#      WOA-Project Lumia950XLPkg Bitstream.h) to /lib/firmware/lattice/
# Asks for the phone's sudo password a few times. Over Wi-Fi:
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-r51.sh
set -eu
t="$HOME/talkman/tools"
phone="${PHONE:-ankit@172.16.42.1}"
pkg="$HOME/talkman/ota/linux-postmarketos-qcom-msm8994-6.16-r51.apk"
bit="$HOME/talkman/firmware/uc120/uc120.bin"
[ -f "$pkg" ] || { echo "missing $pkg" >&2; exit 1; }
[ -f "$bit" ] || { echo "missing $bit" >&2; exit 1; }
echo "### 1/3 kernel $(basename "$pkg")"
sh "$t/ota-update.sh" "$pkg"
echo "### 2/3 uc120.ko"
sh "$t/install-modules.sh" drivers/usb/typec/uc120.ko
echo "### 3/3 UC120 bitstream"
scp "$bit" "$phone:/tmp/uc120.bin"
ssh -t "$phone" 'sudo install -Dm644 /tmp/uc120.bin /lib/firmware/lattice/uc120.bin && rm -f /tmp/uc120.bin && sha256sum /lib/firmware/lattice/uc120.bin && echo rebooting && sudo reboot' || true
echo "== When it is back (~2 min), keep the hub plugged in and run: PHONE=$phone sh $t/usb-host-test.sh"
