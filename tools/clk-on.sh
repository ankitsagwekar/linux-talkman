#!/bin/sh
# Read-only: list the clocks that are running (from the kernel's clock
# summary), marking the ones no driver uses (left on by the bootloader and
# kept by clk_ignore_unused), plus power domains and regulators that are on.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/clk-on.sh
# Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
log="$HOME/talkman/logs/clk-on-$(date +%H%M%S).txt"; mkdir -p "$HOME/talkman/logs"
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<'PHONE'
#!/bin/sh
S=/sys/kernel/debug/clk/clk_summary
echo "== clocks running in hardware (en=0: no driver uses it)"
awk 'NR > 3 && $2 ~ /^[0-9]+$/ && $5 == "Y" { printf "%-42s en=%s prep=%s rate=%s\n", $1, $2, $3, $6 }' "$S" | sort
echo "== power domains"
cat /sys/kernel/debug/pm_genpd/pm_genpd_summary 2>/dev/null | head -40
echo "== regulators that are on"
for r in /sys/class/regulator/*; do
	[ "$(cat "$r/state" 2>/dev/null)" = enabled ] && echo "  $(cat "$r/name") $(cat "$r/microvolts" 2>/dev/null) uV users=$(cat "$r/num_users")"
done
PHONE
scp -q "$tmp" "$phone:/tmp/clk-on-phone.sh"
ssh -t -o ConnectTimeout=8 "$phone" 'sudo sh /tmp/clk-on-phone.sh; rm -f /tmp/clk-on-phone.sh' 2>&1 | tee "$log"
echo "== saved: $log"
