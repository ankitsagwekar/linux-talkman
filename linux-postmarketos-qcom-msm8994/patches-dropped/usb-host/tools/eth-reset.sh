#!/bin/sh
# Reset the USB Ethernet adapter behind the hub (de-authorize and
# re-authorize it, so it re-enumerates from scratch), then watch its link and
# DHCP. Default USB path 1-1.5 = CH397 on port 5 of the CH336 hub.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/eth-reset.sh [usb-path]
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
dev="${1:-1-1.5}"
ssh -t -o ConnectTimeout=8 "$phone" "
sudo sh -c 'echo 0 > /sys/bus/usb/devices/$dev/authorized; sleep 2; echo 1 > /sys/bus/usb/devices/$dev/authorized' || exit 1
sleep 10
c=''; for i in 1 2 3 4 5 6 7 8 9 10; do c=\"\$c\$(cat /sys/class/net/eth0/carrier 2>/dev/null)\"; sleep 0.5; done
echo \"carrier over 5 s: \$c\"
echo \"speed=\$(cat /sys/class/net/eth0/speed 2>/dev/null) rx_packets=\$(cat /sys/class/net/eth0/statistics/rx_packets 2>/dev/null)\"
sleep 20
nmcli -t -f DEVICE,STATE dev | grep eth0
ip -4 addr show eth0 | grep inet || echo 'no IPv4 address yet'
"
