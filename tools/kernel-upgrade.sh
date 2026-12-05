#!/bin/sh
# Upgrade the phone to a kernel package with a NEW kernel version (e.g. 6.16
# -> 6.18): installs the package with apk (new modules, new initramfs), while
# keeping the running kernel bootable as the GRUB "previous kernel
# (fallback)": its vmlinuz, device tree and initramfs are saved as .prev and
# its /lib/modules directory is kept next to the new one. For a rebuild of the
# SAME kernel version, ota-update.sh is enough.
#   PHONE=USER@PHONE-IP sh ~/talkman/tools/kernel-upgrade.sh [package.apk]
# Default package: newest kernel in ~/talkman/ota. Asks for the phone's sudo
# password once. Reboot afterwards.
set -eu
. "$(dirname "$0")/phone.sh"
pkg="${1:-$(ls -t "$HOME"/talkman/ota/linux-postmarketos-qcom-msm8994-*.apk | head -1)}"
[ -f "$pkg" ] || { echo "package not found: $pkg" >&2; exit 1; }
kver=$(tar -tzf "$pkg" 2>/dev/null | sed -n 's#^lib/modules/\([^/]*\)/.*#\1#p' | head -1)
[ -n "$kver" ] || { echo "no lib/modules/<version> in $pkg" >&2; exit 1; }
echo "== Package: $(basename "$pkg") (kernel modules $kver)"
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<'PHONE'
#!/bin/sh
# Runs on the phone as root. $1 = package, $2 = new module version.
set -e
pkg=$1; new=$2; old=$(uname -r)
dtb=msm8992-msft-lumia-octagon-talkman.dtb
echo "running kernel: $old -> installing modules $new"
# Same kernel version (a new -rN with changed modules): only with KEEP_PREV=1,
# which leaves the current fallback files alone.
if [ "$old" = "$new" ] && [ "${KEEP_PREV:-0}" != 1 ]; then
	echo "same kernel version: use ota-update.sh, or KEEP_PREV=1 to refresh modules and initramfs"; exit 1
fi
[ -d /lib/modules/$old ] || { echo "no /lib/modules/$old"; exit 1; }
if [ "$old" != "$new" ] && [ -d /lib/modules/$new ]; then
	echo "/lib/modules/$new already exists: this kernel is installed (reboot into it first); not touching the fallback"; exit 1
fi

if [ "$old" = "$new" ]; then
	echo "== 1/4 same version: the existing fallback is left alone"
else
	echo "== 1/4 keep the running kernel as the fallback"
	cp /boot/vmlinuz /boot/vmlinuz.prev
	cp /boot/$dtb /boot/$dtb.prev
	cp /boot/initramfs /boot/initramfs.prev
	rm -rf /lib/modules/$old.keep
	cp -a /lib/modules/$old /lib/modules/$old.keep
fi

echo "== 2/4 install the package (new modules + initramfs)"
apk add --allow-untrusted --no-network "$pkg"
[ -d /lib/modules/$old ] || mv /lib/modules/$old.keep /lib/modules/$old
rm -rf /lib/modules/$old.keep 2>/dev/null || true

echo "== 3/4 boot files where GRUB loads them"
if [ -f /boot/dtbs/qcom/$dtb ]; then cp /boot/dtbs/qcom/$dtb /boot/$dtb; fi
ls -la /boot/vmlinuz /boot/initramfs /boot/$dtb /boot/vmlinuz.prev /boot/initramfs.prev /boot/$dtb.prev
strings /boot/vmlinuz 2>/dev/null | grep -m1 'Linux version' || true
n=$( (zcat /boot/initramfs 2>/dev/null || zstdcat /boot/initramfs 2>/dev/null || cat /boot/initramfs) | cpio -t 2>/dev/null | grep -c "lib/modules/$new/" || true)
echo "initramfs: $n files under lib/modules/$new"
[ "$n" -gt 0 ] || { echo "WARNING: the new initramfs has no $new modules"; }
ls -d /lib/modules/*

echo "== 4/4 GRUB fallback entry uses initramfs.prev"
sync
PHONE
scp "$pkg" "$phone:/tmp/kernel-upgrade.apk"
scp "$tmp" "$phone:/tmp/kernel-upgrade-phone.sh"
if ! ssh -t "$phone" "sudo KEEP_PREV=${KEEP_PREV:-0} sh /tmp/kernel-upgrade-phone.sh /tmp/kernel-upgrade.apk $kver"; then
	ssh "$phone" 'rm -f /tmp/kernel-upgrade.apk /tmp/kernel-upgrade-phone.sh' || true
	echo "== Kernel install did not finish (wrong sudo password?): nothing changed, GRUB left as is." >&2
	exit 1
fi
ssh "$phone" 'rm -f /tmp/kernel-upgrade.apk /tmp/kernel-upgrade-phone.sh'
sh "$(dirname "$0")/install-grub-cfg.sh"
echo "== Done. Reboot: ssh -t $phone 'sudo reboot'"
