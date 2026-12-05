#!/bin/sh
# Does the phone run from the charger when charging is inhibited? Measures the
# battery current in three steps (charging "auto", "inhibit-charge", then
# "auto" again) and always restores "auto" at the end, even on Ctrl-C.
# Needs kernel 6.18.66-r3 or later and a wall charger (DCP).
#   PHONE=USER@PHONE-IP sh ~/talkman/tools/charge-bypass-test.sh
# Asks for the phone's sudo password once.
. "$(dirname "$0")/phone.sh"
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<'PHONE'
#!/bin/sh
U=/sys/class/power_supply/qcom-smbchg-usb; B=/sys/class/power_supply/battery; W=$U/charge_behaviour
[ -e "$W" ] || { echo "no $W (kernel without the charge_behaviour patch)"; exit 1; }
trap 'echo auto > $W; echo "restored: $(cat $W)"' EXIT INT TERM
avg() { s=0; n=0; while [ $n -lt 20 ]; do s=$((s + $(cat $B/current_now))); n=$((n + 1)); sleep 0.5; done; echo $((s / n / 1000)); }
echo "charger: $(cat $U/usb_type), online=$(cat $U/online), battery $(cat $B/capacity)% $(cat $B/voltage_now)uV"
a=$(avg); echo "1. charging (auto):            $a mA   status=$(cat $B/status)"
echo inhibit-charge > $W; sleep 5
b=$(avg); echo "2. inhibit-charge (bypass?):   $b mA   status=$(cat $B/status) behaviour=$(cat $W)"
echo "   charger still online: $(cat $U/online)"
echo auto > $W; sleep 5
c=$(avg); echo "3. back to auto:               $c mA   status=$(cat $B/status)"
if [ "$b" -le 40 ] && [ "$b" -ge -80 ]; then echo "RESULT: battery current near zero while inhibited: the phone runs from the charger"
elif [ "$b" -lt -80 ]; then echo "RESULT: battery is DISCHARGING while inhibited: the charger input is not enough"
else echo "RESULT: still charging while inhibited ($b mA)"; fi
PHONE
scp -q "$tmp" "$phone:/tmp/charge-bypass-test-phone.sh"
ssh -t "$phone" 'sudo sh /tmp/charge-bypass-test-phone.sh; rm -f /tmp/charge-bypass-test-phone.sh'
