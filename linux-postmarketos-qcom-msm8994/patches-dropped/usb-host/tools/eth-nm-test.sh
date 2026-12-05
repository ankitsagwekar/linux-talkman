#!/bin/sh
# Is NetworkManager making the USB Ethernet link flap? Unmanage eth0, watch
# the carrier for 10 s, then hand it back to NetworkManager and watch again.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/eth-nm-test.sh
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
ssh -t -o ConnectTimeout=8 "$phone" "
watch_carrier() { c=''; for i in \$(seq 1 20); do c=\"\$c\$(cat /sys/class/net/eth0/carrier 2>/dev/null)\"; sleep 0.5; done; echo \"  carrier over 10 s: \$c  rx_packets=\$(cat /sys/class/net/eth0/statistics/rx_packets)\"; }
sudo sh -c 'nmcli dev set eth0 managed no; ip link set eth0 up' || exit 1
echo '== eth0 NOT managed by NetworkManager (link up, no DHCP)'
sleep 3; watch_carrier
sudo nmcli dev set eth0 managed yes
echo '== eth0 managed again'
sleep 3; watch_carrier
journalctl -b --no-pager -o short-monotonic -u NetworkManager | grep eth0 | grep -vi 'link connected' | tail -6
"
