#!/bin/sh
# Rebuild the kernel and device packages from pmaports, copy the kernel
# package to ~/talkman/ota and refresh v26.06-talkman.patch. Run it in a
# terminal: pmbootstrap asks for your PC sudo password.
#   sh ~/talkman/tools/build-packages.sh
set -eu
T="$HOME/talkman"
PM="$HOME/.local/var/pmbootstrap/cache_git/pmaports"
log="$T/logs/build-$(date +%Y%m%d-%H%M%S).log"; mkdir -p "$T/logs"
pmbootstrap shutdown >/dev/null 2>&1 || true
pmbootstrap checksum linux-postmarketos-qcom-msm8994 device-microsoft-talkman
cp "$PM/device/testing/device-microsoft-talkman/APKBUILD" "$T/device-microsoft-talkman/APKBUILD"
echo "== Building (log: $log)"
pmbootstrap build --arch aarch64 linux-postmarketos-qcom-msm8994 device-microsoft-talkman > "$log" 2>&1 || { tail -30 "$log"; exit 1; }
ver=$(sed -n 's/^pkgver=//p' "$PM/device/testing/linux-postmarketos-qcom-msm8994/APKBUILD")
rel=$(sed -n 's/^pkgrel=//p' "$PM/device/testing/linux-postmarketos-qcom-msm8994/APKBUILD")
cp "$HOME/.local/var/pmbootstrap/packages/v26.06/aarch64/linux-postmarketos-qcom-msm8994-$ver-r$rel.apk" "$T/ota/"
git -C "$PM" add -N device/testing/device-microsoft-talkman device/testing/linux-postmarketos-qcom-msm8994
git -C "$PM" diff -- device/testing/device-microsoft-talkman device/testing/linux-postmarketos-qcom-msm8994 > "$T/linux-postmarketos-qcom-msm8994/v26.06-talkman.patch"
echo "== Done: ota/linux-postmarketos-qcom-msm8994-$ver-r$rel.apk"
