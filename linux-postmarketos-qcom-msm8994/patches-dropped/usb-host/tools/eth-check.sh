#!/bin/sh
# Show what the phone made of a USB Ethernet adapter on the USB-C port.
# The adapter takes the only USB port, so this connects over Wi-Fi:
#   sh ~/talkman/tools/eth-check.sh <phone-wifi-ip>
# (find the IP while still on USB with: ssh ankit@172.16.42.1 ip -4 -br addr show wlan0)
# Needs no password.
ip="${1:?usage: $0 <phone-wifi-ip>}"
ssh -o ConnectTimeout=5 "ankit@$ip" '
echo "== USB devices"; for d in /sys/bus/usb/devices/*; do [ -r $d/idVendor ] && echo "$(cat $d/idVendor):$(cat $d/idProduct) $(cat $d/manufacturer 2>/dev/null) $(cat $d/product 2>/dev/null) [driver: $(basename $(readlink $d/*/driver 2>/dev/null | head -1) 2>/dev/null)]"; done
echo "== USB role: $(cat /sys/class/usb_role/*/role 2>/dev/null)  data role: $(cat /sys/class/typec/port0/data_role 2>/dev/null)"
echo "== Network interfaces"; ip -br link; ip -4 -br addr
echo "== Kernel log"; dmesg | grep -iE "usb [0-9]|xhci|r8152|r8153|ax88179|asix|cdc_ether|cdc_ncm|sr9700|ch9200|aqc111|rndis|eth[0-9]|enx|rtl_nic|role|uc120" | tail -30'
