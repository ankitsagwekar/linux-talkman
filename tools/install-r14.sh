#!/bin/sh
# Install the charge-limit pieces of device package r14 on a running phone
# (talkman-charge-limit.sh/.service/.conf, service enabled and started). The
# kernel side (6.18.66-r3, charge_behaviour) comes from:
#   KEEP_PREV=1 sh ~/talkman/tools/kernel-upgrade.sh
# Settings: /etc/talkman-charge-limit.conf on the phone (default 80 / 75).
#   PHONE=USER@PHONE-IP sh ~/talkman/tools/install-r14.sh
# Asks for the phone's sudo password once.
set -eu
. "$(dirname "$0")/phone.sh"
d="$HOME/talkman/device-microsoft-talkman"
scp "$d/talkman-charge-limit.sh" "$d/talkman-charge-limit.service" "$d/talkman-charge-limit.conf" "$phone:/tmp/"
ssh -t "$phone" 'sudo sh -c "
install -Dm755 /tmp/talkman-charge-limit.sh /usr/libexec/talkman-charge-limit.sh
install -Dm644 /tmp/talkman-charge-limit.service /usr/lib/systemd/system/talkman-charge-limit.service
[ -f /etc/talkman-charge-limit.conf ] || install -Dm644 /tmp/talkman-charge-limit.conf /etc/talkman-charge-limit.conf
rm -f /tmp/talkman-charge-limit.sh /tmp/talkman-charge-limit.service /tmp/talkman-charge-limit.conf
systemctl daemon-reload
systemctl enable --now talkman-charge-limit.service
echo installed"'
