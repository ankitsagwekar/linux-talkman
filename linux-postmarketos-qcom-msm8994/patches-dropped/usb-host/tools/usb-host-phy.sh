#!/bin/sh
# USB host-mode PHY experiments on the phone's DWC3 QSCRATCH registers, with
# /usr/local/bin/regpoke (r = read, s = set bits, c = clear bits, w = write).
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/usb-host-phy.sh show
#   ... usb-host-phy.sh nopullup       clear VBUSVLDEXT0 (device D+ pull-up)
#   ... usb-host-phy.sh pullup         set it again (as the glue driver does)
#   ... usb-host-phy.sh tune 0x00D1C9A7  write PARAMETER_OVERRIDE_X (PHY tuning)
# Every action ends with a device -> host cycle and the USB log, so the hub
# re-enumerates with the new setting. Asks for the phone's sudo password.
phone="${PHONE:-ankit@172.16.42.1}"
act="${1:-show}"; val="${2:-}"
HS_PHY_CTRL=0xf92f8810; PARAM_X=0xf92f8814; COMMON=0xf92f88ec
case "$act" in
show) cmd="" ;;
nopullup) cmd="regpoke c $HS_PHY_CTRL 0x2000" ;;
pullup) cmd="regpoke s $HS_PHY_CTRL 0x2000" ;;
tune) [ -n "$val" ] || { echo "tune needs a value" >&2; exit 1; }; cmd="regpoke w $PARAM_X $val" ;;
*) echo "usage: $0 show|nopullup|pullup|tune VALUE" >&2; exit 1 ;;
esac
log="$HOME/talkman/logs/usb-host-phy-$act-$(date +%H%M%S).log"; mkdir -p "$HOME/talkman/logs"
ssh -t -o ConnectTimeout=8 "$phone" "sudo sh -c '
M=/sys/kernel/debug/usb/f9200000.usb/mode
show() { echo \"  HS_PHY_CTRL=\$(regpoke r $HS_PHY_CTRL)  PARAM_X=\$(regpoke r $PARAM_X)  COMMON=\$(regpoke r $COMMON)  mode=\$(cat \$M)\"; }
echo before:; show
if [ -n \"$cmd\" ]; then
	echo device > \$M; sleep 2
	$cmd
	echo after $act, in device mode:; show
	echo host > \$M; sleep 1
	echo right after switching to host:; show
	sleep 8
	echo 8 s later:; show
	echo == USB log; dmesg | grep -iE \"usb [0-9]-|hub 1-|disconnect|error|power cycle|cdc|enx\" | tail -14
	echo == net; ls /sys/class/net
fi
'" 2>&1 | tee "$log"
echo "== saved: $log"
