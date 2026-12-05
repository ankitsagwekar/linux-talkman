#!/bin/sh
# Install the display-off pieces of device package r13 on a running phone
# (talkman-display-off, talkman-panel-off.service/.timer; timer enabled), then
# reboot. 3 minutes after boot the display powers down until the next reboot.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/install-r13.sh
# Asks for the phone's sudo password once.
set -eu
phone="${PHONE:-ankit@172.16.42.1}"
d="$HOME/talkman/device-microsoft-talkman"
apk="$HOME/.local/var/pmbootstrap/packages/v26.06/aarch64/device-microsoft-talkman-1-r13.apk"
[ -f "$apk" ] || { echo "missing $apk (build r13 first)" >&2; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
tar -xzf "$apk" -C "$work" usr/libexec/talkman-display-off 2>/dev/null
scp "$work/usr/libexec/talkman-display-off" "$d/talkman-panel-off.service" "$d/talkman-panel-off.timer" "$phone:/tmp/"
ssh -t "$phone" 'sudo sh -c "
install -Dm755 /tmp/talkman-display-off /usr/libexec/talkman-display-off
install -Dm644 /tmp/talkman-panel-off.service /usr/lib/systemd/system/talkman-panel-off.service
install -Dm644 /tmp/talkman-panel-off.timer /usr/lib/systemd/system/talkman-panel-off.timer
rm -f /tmp/talkman-display-off /tmp/talkman-panel-off.service /tmp/talkman-panel-off.timer
systemctl daemon-reload
systemctl enable talkman-panel-off.timer
echo installed, rebooting
reboot"' || true
