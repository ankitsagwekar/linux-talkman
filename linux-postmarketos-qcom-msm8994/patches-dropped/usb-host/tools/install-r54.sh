#!/bin/sh
# Install kernel r54 + the USB host boot pieces of device package r11 on a
# running phone, then reboot:
#   1. kernel + device tree (host PHY tuning; running kernel -> GRUB fallback)
#   2. uc120.ko (FPGA reset off by default) into /lib/modules
#   3. talkman-usb-host.service/.sh (enabled) and the NetworkManager Ethernet
#      defaults (/etc/NetworkManager/conf.d/90-talkman-ethernet.conf)
#   4. GRUB config with the new "USB host: hub, Ethernet, disk" entry
# Asks for the phone's sudo password a few times. Over Wi-Fi:
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-r54.sh
# SKIP_KERNEL=1 skips step 1 when r54 is already installed.
set -eu
t="$HOME/talkman/tools"
d="$HOME/talkman/device-microsoft-talkman"
phone="${PHONE:-ankit@172.16.42.1}"
pkg="$HOME/talkman/ota/linux-postmarketos-qcom-msm8994-6.16-r54.apk"
[ -f "$pkg" ] || { echo "missing $pkg" >&2; exit 1; }
if [ "${SKIP_KERNEL:-0}" = 1 ]; then
	echo "### 1/4 kernel: skipped (SKIP_KERNEL=1)"
else
	echo "### 1/4 kernel $(basename "$pkg")"
	sh "$t/ota-update.sh" "$pkg"
fi
echo "### 2/4 uc120.ko"
sh "$t/install-modules.sh" drivers/usb/typec/uc120.ko
echo "### 3/4 USB host service + NetworkManager Ethernet defaults"
scp "$d/talkman-usb-host.sh" "$d/talkman-usb-host.service" "$d/90-talkman-ethernet.conf" "$phone:/tmp/"
ssh -t "$phone" 'sudo sh -c "
install -Dm755 /tmp/talkman-usb-host.sh /usr/libexec/talkman-usb-host.sh
install -Dm644 /tmp/talkman-usb-host.service /usr/lib/systemd/system/talkman-usb-host.service
install -Dm644 /tmp/90-talkman-ethernet.conf /etc/NetworkManager/conf.d/90-talkman-ethernet.conf
rm -f /tmp/talkman-usb-host.sh /tmp/talkman-usb-host.service /tmp/90-talkman-ethernet.conf
systemctl daemon-reload
systemctl enable talkman-usb-host.service
echo installed"'
echo "### 4/4 GRUB config"
sh "$t/install-grub-cfg.sh"
echo "### rebooting: pick \"postmarketOS (USB host: hub, Ethernet, disk)\" in GRUB (volume keys, then power)"
ssh -t "$phone" 'sudo reboot' || true
