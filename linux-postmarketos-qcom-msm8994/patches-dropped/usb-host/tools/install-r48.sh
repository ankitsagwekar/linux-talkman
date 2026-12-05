#!/bin/sh
# Bring a running phone to kernel r48 (CPU frequency scaling removed, more USB
# Ethernet drivers), then reboot it. Asks for the phone's sudo password a few
# times.
#   sh ~/talkman/tools/install-r48.sh
#   1. kernel + device tree (ota-update.sh; the old kernel stays as fallback)
#   2. the new USB Ethernet driver modules (install-modules.sh)
#   3. GRUB config without maxcpus (install-grub-cfg.sh)
#   4. removes the CPU scaling service, modules and settings from the phone,
#      and installs Realtek's USB NIC firmware (needs Wi-Fi internet)
set -eu
t="$HOME/talkman/tools"
phone="${PHONE:-ankit@172.16.42.1}"   # PHONE=ankit@lumia950.lan for Wi-Fi
pkg=$(ls -t "$HOME"/talkman/ota/linux-postmarketos-qcom-msm8994-*.apk | head -1)
case "$pkg" in *-r4[8-9].apk|*-r[5-9][0-9].apk) ;; *) echo "newest kernel is $(basename "$pkg"); build r48 first" >&2; exit 1 ;; esac

echo "### 1/4 kernel $(basename "$pkg")"
sh "$t/ota-update.sh" "$pkg"

echo "### 2/4 USB Ethernet drivers"
sh "$t/install-modules.sh" \
	drivers/net/usb/sr9700.ko drivers/net/usb/ch9200.ko drivers/net/usb/aqc111.ko \
	drivers/net/usb/cdc_eem.ko drivers/net/usb/rndis_host.ko

echo "### 3/4 GRUB config"
sh "$t/install-grub-cfg.sh"

echo "### 4/4 remove CPU scaling leftovers, add Realtek NIC firmware"
ssh -t "$phone" '
sudo systemctl disable talkman-cpufreq 2>/dev/null || true
sudo rm -rf /usr/local/lib/talkman-cpufreq
sudo rm -f /etc/systemd/system/talkman-cpufreq.service /usr/lib/systemd/system/talkman-cpufreq.service \
	/etc/modprobe.d/talkman-cpufreq.conf /usr/libexec/talkman-cpufreq.sh /var/lib/talkman-cpufreq.loading
sudo systemctl daemon-reload
echo "CPU scaling removed"
sudo apk add linux-firmware-rtl_nic || echo "could not install linux-firmware-rtl_nic (no internet?); RTL8152/8153 adapters still work without it"
echo "rebooting"; sudo reboot' || true
echo "== When the phone is back (~2 min), plug in the Ethernet adapter and run: sh $t/eth-check.sh"
