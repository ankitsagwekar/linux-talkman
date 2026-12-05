#!/bin/sh
# Clean-flash postmarketOS onto the Lumia 950 from ~/talkman/image (made by
# tools/make-image.sh). The phone must be in mass-storage mode (WPinternals)
# and plugged into THIS Linux PC, with the partitions from README Part 3
# (pmOS_boot + pmOS_root) already created.
#   sh ~/talkman/tools/flash-clean.sh
# Writes ONLY:
#   pmOS_root  <- microsoft-talkman-root.img (then e2fsck + resize2fs)
#   pmOS_boot  <- vmlinuz, initramfs, dtb (also as .prev for the fallback
#                 entry) and grub.cfg; old kernel files are removed
#   EFIESP     <- EFI/boot/grub.cfg from update/grub-efiesp.cfg (backup .orig)
# Everything on pmOS_root is replaced (settings, saved Wi-Fi, home).
# Asks for your PC sudo password, and for "FLASH" before writing anything.
set -eu
img="$HOME/talkman/image"
dtb=msm8992-msft-lumia-octagon-talkman.dtb
R=/dev/disk/by-partlabel/pmOS_root
B=/dev/disk/by-partlabel/pmOS_boot
E=/dev/disk/by-partlabel/EFIESP

for f in microsoft-talkman-root.img vmlinuz initramfs "$dtb" grub.cfg SHA256SUMS; do
	[ -f "$img/$f" ] || { echo "missing $img/$f: run make-image.sh first" >&2; exit 1; }
done
echo "== Checking the images"
( cd "$img" && sha256sum -c --quiet SHA256SUMS ) || { echo "checksum mismatch" >&2; exit 1; }

test -b "$R" && test -b "$B" && test -b "$E" || { echo "phone partitions not found: is it in mass-storage mode on this PC?" >&2; exit 1; }
disk=/dev/$(lsblk -no PKNAME "$(readlink -f "$R")")
for p in pmOS_boot EFIESP MainOS DPP; do
	[ "/dev/$(lsblk -no PKNAME "$(readlink -f /dev/disk/by-partlabel/$p)" 2>/dev/null)" = "$disk" ] || {
		echo "partition $p is not on $disk: this does not look like the phone, stopping" >&2; exit 1; }
done
echo "== Phone disk: $disk ($(lsblk -dno SIZE "$disk"))"
lsblk -o NAME,SIZE,PARTLABEL,FSTYPE "$disk" | grep -E 'NAME|pmOS|EFIESP|MainOS|DPP'
echo
echo "This REPLACES everything on pmOS_root ($(readlink -f "$R")) with a clean image,"
echo "and the kernel files on pmOS_boot ($(readlink -f "$B")). EFIESP gets the GRUB config."
printf 'Type FLASH to continue: '
read ans
[ "$ans" = FLASH ] || { echo "not flashing"; exit 1; }

m=$(mktemp -d)
cleanup() { sudo umount "$m" 2>/dev/null || true; rmdir "$m" 2>/dev/null || true; }
trap cleanup EXIT
for p in "$R" "$B" "$E"; do sudo umount "$(readlink -f "$p")" 2>/dev/null || true; done

echo "== 1/3 root filesystem -> $(readlink -f "$R")"
sudo dd if="$img/microsoft-talkman-root.img" of="$(readlink -f "$R")" bs=4M status=progress conv=fsync
sudo e2fsck -f -y "$(readlink -f "$R")" || true
sudo resize2fs "$(readlink -f "$R")"

echo "== 2/3 kernel files -> pmOS_boot"
sudo mount "$(readlink -f "$B")" "$m"
sudo rm -f "$m/vmlinuz" "$m/vmlinuz.prev" "$m/initramfs" "$m/initramfs.prev" "$m/$dtb" "$m/$dtb.prev"
for f in vmlinuz initramfs "$dtb"; do sudo cp "$img/$f" "$m/$f"; done
sudo cp "$img/vmlinuz" "$m/vmlinuz.prev"
sudo cp "$img/initramfs" "$m/initramfs.prev"
sudo cp "$img/$dtb" "$m/$dtb.prev"
sudo cp "$img/grub.cfg" "$m/grub.cfg"
sync; ls -la "$m"; sudo umount "$m"

echo "== 3/3 GRUB config -> EFIESP"
sudo mount "$(readlink -f "$E")" "$m"
t="$m/EFI/boot/grub.cfg"
sudo test -f "$t" || { echo "no EFI/boot/grub.cfg on EFIESP: GRUB not set up, leaving it" >&2; exit 1; }
sudo test -f "$t.orig" || sudo cp "$t" "$t.orig"
sudo cp "$HOME/talkman/update/grub-efiesp.cfg" "$t"
sync; echo "   $(sudo grep -c menuentry "$t") GRUB entries"; sudo umount "$m"

echo "== Done. Unplug, hold power until the phone vibrates, and boot as usual."
