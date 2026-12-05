# postmarketOS on Microsoft Lumia 950 (microsoft-talkman)

Install guide for the postmarketOS **v26.06** (stable) port in this folder.

- Device: Microsoft Lumia 950 (`microsoft-talkman`, Snapdragon 808 / MSM8992)
- Kernel: `linux-postmarketos-qcom-msm8994` **6.18.66-r3**, the 6.18 long-term
  (LTS) kernel (mainline + USB networking, Wi-Fi, battery, idle states,
  thermistors, screen blank, RPM fix, plus an untested Venus driver; patches
  0002-0015 and 0020-0034). Moved from 6.16 on 2026-12-05.
  Device package `device-microsoft-talkman` r14.
- CPU frequency scaling was **removed** in r48 (see "CPU clocks"). USB host
  mode was tried in r49-r54 and **removed** in r55 (see "USB host mode").
  Everything below "Works" is tested on the phone.
- User: the one you choose at `pmbootstrap init` (written `USER` below),
  hostname: `lumia950`, UI: console
- Boot chain: Windows Boot Manager -> BootShim -> Lumia UEFI -> GRUB -> Linux
  (the image's systemd-boot does not start on this 2020 UEFI; GRUB lives on
  EFIESP, config in `update/grub-efiesp.cfg`, see "Boot menu (GRUB)")

> Make the full backup in Part 3 before changing anything on the phone.

---

## What works / what doesn't

| Feature | Status |
|---|---|
| Boot, display (UEFI framebuffer), touchscreen, volume keys, hall sensor | Works |
| USB networking to a PC + SSH (172.16.42.1) | Works |
| Wi-Fi (QCA6174), joins saved networks by itself ~65 s after boot | Works |
| Bluetooth (hci0) | Radio off by default (driver must stay loaded: Wi-Fi needs it); `tools/bluetooth-off.sh on` turns it on |
| CPU frequency scaling | **Removed** (r48): all 6 cores run at the firmware clocks, see "CPU clocks" |
| Venus video decoder/encoder (H.264, MPEG-2/4, VC-1, VP8) | Experimental, **untested**, not loaded at boot, see below |
| USB host via USB-C (hubs, Ethernet adapters, disks) | **Not working**: the port is device-only (USB networking to a PC), see "USB host mode" |
| Charging (SMBCHG) | Works on a wall charger (~1.2 A); a PC USB port cannot cover the idle draw, so the battery drains slowly there |
| Battery percentage, voltage, current, temperature (`/sys/class/power_supply/battery`) | Works |
| Charge limit: stops charging at 80 % and runs from the charger, resumes at 75 % (kernel 6.18.66-r3, device r14) | Works (measured: battery current -1 mA while inhibited on a wall charger) |
| CPU idle states (PSCI) | Works |
| Display off 3 minutes after boot (panel and display pipeline powered down, ~106 mA saved; back on only with a reboot) | Works (device package r13) |
| Board temperature sensors (`/sys/class/thermal`): shutdown at 115 °C | Works (r40+; node names fixed in r46; no throttling, as there is no CPU scaling) |
| Camera keys | Removed (the focus key reads as held and blocked screen blanking) |
| Power button, native display, GPU, audio, camera, mobile data | Not working |

> A weak or empty battery makes the phone restart at random points during
> boot (no error on screen). Charge it from a wall charger with the phone off,
> or replace the battery.

---

## Part 0 - What you need

- Lumia 950 with an **unlocked bootloader**, battery above 50 %
- A **Windows PC** (Part 1 only)
- A **Linux PC** (Parts 2 and 3), about 35 GB free for the backup
- A good USB-C **data** cable
- Prebuilt boot files (BootShim, GRUB `bootaa64.efi` and its config, kernel
  package, `vmlinuz`, device tree) are on the GitHub release page
  (<https://github.com/ankitsagwekar/linux-talkman/releases>). The release
  has no root image, because the image carries the builder's account. Build
  your own with Part 2.
- The two images from the Linux PC:
  - `microsoft-talkman-boot.img` (512 MB)
  - `microsoft-talkman-root.img` (about 844 MB)

  On the build PC they are in
  `~/.local/var/pmbootstrap/chroot_native/home/pmos/rootfs/`
  (symlinked in `/tmp/postmarketOS-export/`, which is cleared on reboot).

---

## Part 1 - Install the Lumia UEFI (Windows PC)

1. Install **WPinternals**: <https://github.com/ReneLergner/WPinternals/releases>
   Connect the phone and confirm it reports the bootloader as unlocked.

2. Download:
   - `MSM8992.UEFI.Lumia.950.zip` from
     <https://github.com/WOA-Project/Lumia950XLPkg/releases/tag/2.24b>
     (use the **MSM8992 / Lumia 950** file, not the 950 XL one).
     You only need `MSM8992 UEFI (Lumia 950)\ELF\UEFI.elf`.
   - From this port's release page
     (<https://github.com/ankitsagwekar/linux-talkman/releases>):
     - `BootShim.efi`: the msm8994-pcie BootShim build that works on this
       phone. (The 2018 `elf-aa64-loader-pre1` release from imbushuo/boot-shim
       makes the phone reboot.)
     - `bootaa64.efi`: GRUB 2 for ARM64, the boot menu that starts Linux.
     - `grub-efiesp.cfg`: its configuration.

3. In WPinternals choose **Switch mode -> Mass Storage**.
   The phone's partitions appear as drives. Find **EFIESP** (this guide uses `E:`).
   If it has no letter: `diskpart` -> `list volume` -> `select volume N` -> `assign letter=E`.

4. **Back up** `E:\EFI\Microsoft\Boot\BCD` somewhere safe.

5. Copy the files (create `E:\EFI\Boot` if it does not exist):
   - `UEFI.elf` -> `E:\UEFI.elf`
   - `BootShim.efi` -> `E:\EFI\Boot\BootShim.efi`
   - `bootaa64.efi` -> `E:\EFI\Boot\bootaa64.efi` (the Lumia UEFI starts
     this file: it is GRUB)
   - `grub-efiesp.cfg` -> `E:\EFI\Boot\grub.cfg` (renamed; GRUB reads its
     menu from here, not from the pmOS_boot partition)

6. Open **Command Prompt as Administrator** and create the boot entry:

   ```bat
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /create /d "UEFI" /application BOOTAPP
   ```

   It prints a GUID like `{xxxxxxxx-xxxx-...}`. Use it in place of `{GUID}`:

   ```bat
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {GUID} path \EFI\Boot\BootShim.efi
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {GUID} device partition=E:
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {GUID} testsigning on
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {GUID} nointegritychecks on
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /displayorder {GUID} /addlast
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {bootmgr} displaybootmenu on
   bcdedit /store E:\EFI\Microsoft\Boot\BCD /set {bootmgr} timeout 10
   ```

7. **Leave the phone in mass-storage mode** and move the cable to the Linux PC.
   The mode should survive the move. If the phone drops out of it, switch it
   on again in WPinternals.

---

## Part 2 - Build the images (Linux PC, optional)

Skip this if you already have the two `.img` files.

```bash
sudo apt install git
```

```bash
git clone --depth 1 --branch 3.12.1 https://gitlab.nura.eco/nura/pmbootstrap.git ~/.local/src/pmbootstrap-3.12.1 && mkdir -p ~/.local/bin && ln -sf ~/.local/src/pmbootstrap-3.12.1/pmbootstrap.py ~/.local/bin/pmbootstrap
```

```bash
git clone -b v26.06 https://gitlab.postmarketos.org/postmarketOS/pmaports.git ~/.local/var/pmbootstrap/cache_git/pmaports
```

Copy this port in (run from the folder that contains this README):

```bash
cp -r device-microsoft-talkman ~/.local/var/pmbootstrap/cache_git/pmaports/device/testing/ && git -C ~/.local/var/pmbootstrap/cache_git/pmaports apply "$PWD/linux-postmarketos-qcom-msm8994/v26.06-talkman.patch"
```

Configure (choose channel **v26.06**, vendor **microsoft**, device **talkman**,
a **username of your choice**, UI **console**):

```bash
pmbootstrap init
```

```bash
pmbootstrap config sudo_timer True
```

Build (stay at the terminal: it asks for your PC sudo password and sets the
phone user's password):

```bash
pmbootstrap checksum linux-postmarketos-qcom-msm8994 device-microsoft-talkman && pmbootstrap install --split
```

If the install fails right after building the kernel with
`losetup: unrecognized option: json`, just run it again:

```bash
pmbootstrap shutdown && pmbootstrap install --split && pmbootstrap export
```

Notes:
- postmarketOS was renamed **Nura**. `gitlab.postmarketos.org` redirecting to
  `gitlab.nura.eco` is expected.
- The images end up in `/tmp/postmarketOS-export/`.

---

## Part 3 - Install to internal storage (Linux PC, phone in mass-storage mode)

**Warning:** never use `pmbootstrap install --disk` on this phone. It wipes
EFIESP, DPP (IMEI/calibration) and the modem partitions and bricks the phone.
These steps only replace the **Data** partition. **Windows Phone will stop
working** (restore it from the backup if needed).

1. **Find the phone's disk** (about 29 GB, partitions named EFIESP, MainOS, Data, DPP).
   Below it is `/dev/sdX`. **Double-check it**: the wrong disk gets wiped.

   ```bash
   lsblk -o NAME,SIZE,PARTLABEL,FSTYPE
   ```

2. **Full backup** (about 32 GB). This is your only way back:

   ```bash
   sudo dd if=/dev/sdX of=~/lumia950-emmc-backup.img bs=4M status=progress conv=fsync
   ```

3. **Find the Data partition number** (`N`). Touch nothing else, especially DPP:

   ```bash
   sudo sgdisk -p /dev/sdX
   ```

4. **Replace Data with two partitions.** `N` = Data's number,
   `M` = a number no other partition uses:

   ```bash
   sudo sgdisk -d N -n N:0:+512M -t N:ef00 -c N:pmOS_boot -n M:0:0 -t M:8300 -c M:pmOS_root /dev/sdX
   ```

   ```bash
   sudo partprobe /dev/sdX
   ```

5. **Write postmarketOS.** On the build PC, collect the images with
   `sh ~/talkman/tools/make-image.sh` (into `~/talkman/image`), then:

   ```bash
   sh ~/talkman/tools/flash-clean.sh
   ```

   It finds the phone by its partition names (and stops unless EFIESP,
   MainOS and DPP are on the same disk), asks you to type `FLASH`, then writes
   the root image to `pmOS_root` and grows it, copies `vmlinuz`, `initramfs` and
   the device tree to `pmOS_boot`, and installs the GRUB config on EFIESP.
   Everything on `pmOS_root` is replaced. By hand, the same is:

   ```bash
   sudo mkfs.vfat -n pmOS_boot /dev/sdXN
   ```

   (first install only; then copy `vmlinuz`, `initramfs` and
   `msm8992-msft-lumia-octagon-talkman.dtb` from `~/talkman/image` onto it)

   ```bash
   sudo dd if=microsoft-talkman-root.img of=/dev/sdXM bs=4M status=progress conv=fsync
   ```

   ```bash
   sudo e2fsck -f /dev/sdXM && sudo resize2fs /dev/sdXM
   ```

   Do not write `microsoft-talkman-boot.img`: it holds pmbootstrap's
   systemd-boot, which does not start on this UEFI.

6. Hold the **power** button until the phone vibrates to restart it.

To update later, repeat only step 5 with new images (the partitions stay).

---

## Part 4 - First boot

1. In the Windows boot menu pick **UEFI** (volume keys to move, power to select).
   The UEFI starts GRUB from EFIESP (`EFI/Boot/bootaa64.efi`, copied in
   Part 1), which reads `EFI/Boot/grub.cfg` and starts postmarketOS from the
   `pmOS_boot` partition (`vmlinuz`, `initramfs`, device tree). The
   pmbootstrap image's own systemd-boot does not start on this UEFI.
2. Log in on the console with the username you chose.
3. **SSH over USB**: plug the phone into the Linux PC:

   ```bash
   ssh USER@172.16.42.1
   ```

### Internet over the USB cable (works without Wi-Fi)

On the **PC** (replace `enxXXXX` with the USB interface that has
`172.16.42.2`, and `wlan0` with the PC's internet interface):

```bash
ip -br addr | grep 172.16.42
```

```bash
sudo sysctl -w net.ipv4.ip_forward=1
```

```bash
sudo iptables -t nat -A POSTROUTING -o wlan0 -j MASQUERADE && sudo iptables -A FORWARD -i enxXXXX -j ACCEPT && sudo iptables -A FORWARD -o enxXXXX -m state --state RELATED,ESTABLISHED -j ACCEPT
```

On the **phone**:

```bash
sudo ip route add default via 172.16.42.2 && echo "nameserver 1.1.1.1" | sudo tee /etc/resolv.conf
```

### Boot menu (GRUB)

GRUB boots from the phone's `EFIESP` partition and reads
`EFIESP:/EFI/boot/grub.cfg` (not `/boot/grub.cfg`). It has two entries:
the current kernel and "previous kernel (fallback)", which boots the kernel,
device tree and initramfs (`vmlinuz.prev`, `*.dtb.prev`, `initramfs.prev`) kept
from before the last update. To change the kernel
command line, edit `update/grub-efiesp.cfg` and run
`sh ~/talkman/tools/install-grub-cfg.sh` (it keeps `grub.cfg.orig`).
`sh ~/talkman/tools/screen-blank.sh N` sets the blank time to N minutes.

### How the tools reach the phone

The scripts in `tools/` connect to `USER@172.16.42.1` (USB networking), where
`USER` is the user pmbootstrap created: they read `user` from pmbootstrap's
config (`~/.config/pmbootstrap_v3.cfg`). Override it for one command:

```bash
PHONE=USER@PHONE-IP sh ~/talkman/tools/ota-update.sh
```

`PHONE_USER=...` or `PHONE_HOST=...` change only one part, for example
`PHONE_HOST=lumia950.lan` to go over Wi-Fi with the same user.

### Updating the kernel over SSH (no mass-storage mode)

Build the kernel and device packages on the PC (the kernel package lands in
`ota/`):

```bash
sh ~/talkman/tools/build-packages.sh
```

**Same kernel version** (a new `-rN` of 6.18.66): only `vmlinuz` and the
device tree change. This keeps the running kernel as the fallback:

```bash
sh ~/talkman/tools/ota-update.sh
```

`KEEP_PREV=1 sh ~/talkman/tools/ota-update.sh` leaves the current fallback
alone, for example while a new kernel is still being tested.

**New kernel version** (e.g. 6.16 -> 6.18): the modules and initramfs change
too. This installs the package with apk (new modules, new initramfs) and keeps
the running kernel, its initramfs and its `/lib/modules` directory as the
fallback:

```bash
sh ~/talkman/tools/kernel-upgrade.sh
``` Reboot with `ssh -t USER@172.16.42.1 'sudo reboot'`. If the phone no
longer boots, put it in mass-storage mode and run
`sh ~/talkman/tools/recover-kernel.sh` on the Linux PC.

### Wi-Fi

`talkman-wifi.service` powers the Wi-Fi chip (QCA6174, 2.4 and 5 GHz) at boot;
`wlan0` appears about a minute after boot. NetworkManager saves every network
you join and reconnects to it by itself after a reboot.

Run these on the phone: on its console, or over SSH from the PC
(`ssh USER@172.16.42.1`, USB cable).

1. Check that the Wi-Fi interface is up:

   ```bash
   nmcli dev status
   ```

   `wlan0` should be listed as `wifi`. If it is missing, wait a minute after
   boot, or check `systemctl status talkman-wifi`.

2. List the networks in range:

   ```bash
   nmcli dev wifi list
   ```

3. Join a network. `--ask` prompts for the password, so it never ends up in
   your shell history:

   ```bash
   sudo nmcli dev wifi connect YOUR-SSID --ask
   ```

   For a hidden network add `hidden yes`:

   ```bash
   sudo nmcli dev wifi connect YOUR-SSID --ask hidden yes
   ```

4. Check that it is connected and note the phone's Wi-Fi address (use it for
   SSH over Wi-Fi: `ssh USER@ADDRESS`):

   ```bash
   nmcli -t -f DEVICE,STATE,CONNECTION dev
   ```

   ```bash
   ip -4 addr show wlan0
   ```

From the PC in one go (type the phone's sudo password, then the Wi-Fi
password):

```bash
ssh -t USER@172.16.42.1 'sudo nmcli dev wifi connect YOUR-SSID --ask'
```

Manage saved networks:

```bash
nmcli con show
```

```bash
sudo nmcli con down YOUR-SSID
```

```bash
sudo nmcli con up YOUR-SSID
```

```bash
sudo nmcli con delete YOUR-SSID
```

With several saved networks, the phone prefers the one with the higher
priority:

```bash
sudo nmcli con modify YOUR-SSID connection.autoconnect-priority 10
```

If Wi-Fi does not come up after a reboot: Bluetooth's driver must stay loaded
(Wi-Fi does not start without it), and the chip can take up to about two
minutes to appear. `journalctl -b -u talkman-wifi` shows what the service did.

### Charge limit (80 %) and running from the charger

Keeping a battery at 100 % on the charger wears it out. `talkman-charge-limit.service`
(device package r14) watches the battery: with a charger connected it stops
charging at **80 %** and resumes at **75 %**. While charging is stopped the
phone runs from the charger (the charger chip's charging is switched off, the
USB input stays on), so the battery is neither charged nor drained. Measured on
a wall charger: +327 mA charging, **-1 mA** with charging inhibited.

- Needs kernel **6.18.66-r3** or later: patch 0034 adds the standard
  `charge_behaviour` property (`auto` / `inhibit-charge`) to
  `/sys/class/power_supply/qcom-smbchg-usb`.
- Use a **wall charger** (detected as DCP, input limit 1.5 A). A PC port or
  hub (SDP, about 0.5 A) cannot carry the phone, so the battery covers the
  rest and the level still falls.
- Change the levels in `/etc/talkman-charge-limit.conf`
  (`CHARGE_STOP=80`, `CHARGE_START=75`; `CHARGE_STOP=0` switches the limit
  off), then `sudo systemctl restart talkman-charge-limit`.
- By hand: `echo inhibit-charge | sudo tee /sys/class/power_supply/qcom-smbchg-usb/charge_behaviour`
  (and `auto` to charge again). `tools/charge-bypass-test.sh` repeats the
  measurement. Install on a running phone with `tools/kernel-upgrade.sh` (with
  `KEEP_PREV=1` for the same kernel version) and `tools/install-r14.sh`.

### Display off after 3 minutes (saves about 106 mA)

There is no display driver on this kernel: the UEFI's display setup keeps
running and the 3-minute console blank only draws black frames. So 3 minutes
after boot, `talkman-panel-off.timer` runs `/usr/libexec/talkman-display-off`,
which stops the display controller pushing frames to the panel and holds the
panel in reset (GPIO 78). Measured on the battery current:

| Step | Saving |
|---|---|
| panel held in reset | about 44-53 mA |
| frame push stopped (MDP auto-refresh, both DSI interfaces) | about 62 mA |
| **total** | **about 106 mA** |

**The screen can not be turned back on without a reboot** (releasing the
panel reset is not enough: the panel needs the start-up commands only the UEFI
sends). SSH over Wi-Fi or USB keeps working. To keep the screen on:

- for one boot: add `talkman.panel=on` to the `linux` line in GRUB;
- until you change it back:

  ```bash
  ssh -t USER@172.16.42.1 'sudo systemctl disable talkman-panel-off.timer'
  ```

  (`enable` switches it on again.)

The camera, GPU and Venus video blocks are already powered down (their power
domains are off), so they cost nothing. The GPU's supply rail (VDD_GFX) must
stay on: turning it off kills the RPM (see the RPM notes).

### Bluetooth

A udev rule (`90-talkman-bluetooth-off.rules`) soft-blocks the Bluetooth radio
at boot. The `hci_uart` driver stays loaded because Wi-Fi does not come up
without it. Turn the radio on or off with `sh ~/talkman/tools/bluetooth-off.sh on`
(or `off`).

### CPU clocks (no frequency scaling)

All six cores run at the clocks the Lumia UEFI sets: the four A53 cores at
about 780 MHz (estimated from the benchmark below) and the two A57 cores at
384 MHz. Mainline4Lumia's Lumia 950
kernel does the same; there is no working CPU scaling for this phone.

Kernel r36-r47 carried an experimental clock driver (`clk-cpu-8994`, patches
0016-0019 and 0033, now in `patches-dropped/cpu-scaling/`). It was removed in
r48 because it was not worth it:

- Changing the A57 clock hangs the phone (its "ACC" registers are secure-only on
  the Lumia), so scaling needed the A57 cores switched off (`maxcpus=4`).
- Even then, A53-only scaling (600-960 MHz) froze the phone after 6-10 minutes
  of full load.
- The gain was small: one A53 core at 960 MHz finished a benchmark in 8.75 s,
  against 10.8 s at the firmware clock (about 20 % faster). That is less than
  the throughput of the two A57 cores it cost.

`tools/cpu-bench.sh` times a fixed workload on each core and on all of them.

### Venus video codec (experimental, untested)

Patches 0031-0032 add the MSM8974-style Venus IOMMU and MSM8994/MSM8992
support to the `venus` driver (HFI 1xx, firmware loaded into `venus_mem`). The
target is headless transcoding (for example Jellyfin with V4L2 M2M). The modules
are blocked from auto-loading (`talkman-venus.conf`) until they have been tested.

The firmware is proprietary and is not in this folder's history. It comes from
the phone's own Windows partition (`MainOS:\Windows\System32\qcvss8994.mbn`,
VIDEO.VE.1.10, no HEVC/VP9). With the phone in mass-storage mode:

```bash
sh ~/talkman/tools/get-venus-fw.sh
```

Then, with the phone booted, install the firmware and modules and try it:

```bash
sh ~/talkman/tools/install-venus.sh
```

```bash
sh ~/talkman/tools/venus-test.sh
```

Run `install-venus.sh` after the current kernel is installed: it copies the
modules from the newest kernel package in `ota/`.

### USB host mode (not working, removed in r55)

The USB-C port only works as a USB device (USB networking to a PC). Host mode
(hub, Ethernet adapter, disk) was tried in kernels r49-r54 and taken out again.
What was learned, for anyone picking it up (patches and test scripts are in
`linux-postmarketos-qcom-msm8994/patches-dropped/usb-host/`):

- The DWC3 controller and xHCI work as a host once the port is put in host
  mode by hand. A WCH CH336 hub and its CH397 Ethernet (`cdc_ether`) came up,
  got DHCP and passed traffic.
- That needs the host-mode USB2 PHY tuning `0x00D1C9A7` (MSM8994 downstream
  `qcom,hsphy-host-init`); with the Lumia's device tuning `0x00D1D9A4` hubs fail
  with `error -71`. USB CDC Ethernet adapters also need NetworkManager to keep
  their real MAC address (postmarketOS sets a random "stable" one).
- The UC120 USB-C chip, which should detect attached devices and switch the
  role, never answers over SPI (every register reads 0). Its SPI clock pin
  (GPIO 56) was missing from the pin setup. The boot firmware does load its
  FPGA bitstream, and pulsing its reset (PMI8994 GPIO 4) from Linux resets the
  whole phone, so never do that.
- A powered hub could not charge the phone well enough in host mode (no USB-PD
  negotiation without the UC120). With the weak battery the phone browned out
  and boot-looped, so host mode is not safe on this phone as it is.

---

## Troubleshooting

- **Hangs with no messages:** the GRUB config already leaves out `quiet` and
  adds `earlycon=efifb ignore_loglevel`. After a crash, `sh ~/talkman/tools/crash-log.sh`
  reads the kernel log that ramoops saved (it often stops partway through boot).
- **New kernel does not boot:** pick "previous kernel (fallback)" in the GRUB
  menu, or run `sh ~/talkman/tools/recover-kernel.sh` with the phone in
  mass-storage mode.
- **Black screen right after the kernel starts:** add `efi=novamap` to the
  `linux` line in `update/grub-efiesp.cfg` and run `tools/install-grub-cfg.sh`.
- **Phone gets hot or charges oddly:** the new charger driver may be at fault.
  Block it with `echo "blacklist qcom_smbchg" | sudo tee /etc/modprobe.d/no-smbchg.conf`
  and reboot (this also disables USB host power).
- **UEFI entry won't start / signature error:** the unlock is incomplete. In
  WPinternals, check that "Unlock bootloader" was done, not just "Root access".

### Restore Windows Phone

Put the phone in mass-storage mode (WPinternals) and write the backup back:

```bash
sudo dd if=~/lumia950-emmc-backup.img of=/dev/sdX bs=4M status=progress conv=fsync
```

---

## Files in this folder

| Path | Contents |
|---|---|
| `device-microsoft-talkman/` | Device package r14 (deviceinfo, kernel command line, initramfs modules, Wi-Fi and USB-debug services, display-off timer, Bluetooth-off rule, Venus module block) |
| `linux-postmarketos-qcom-msm8994/v26.06-talkman.patch` | All pmaports changes (device package + kernel 6.18.66-r3); apply to pmaports v26.06 |
| `linux-postmarketos-qcom-msm8994/patches/` | The kernel patches on their own (0002-0015, 0020-0034), for Linux 6.18.66 |
| `linux-postmarketos-qcom-msm8994/patches-dropped/` | Superseded patches, kept for reference: `cpu-scaling/` (the removed CPU clock driver), `usb-host/` (USB host mode and UC120 work, with its test scripts in `usb-host/tools/`) |
| `update/grub-efiesp.cfg` | The GRUB config installed on EFIESP (two entries, `consoleblank=180`) |
| `next/patches/` | Carry-over patch for EpicLPer's 7.2-based octagon tree (built, not tested) |
| `tools/` | Install and update: `ota-update.sh`, `recover-kernel.sh`, `install-grub-cfg.sh`, `install-modules.sh`, `kernel-upgrade.sh`, `install-wifi-service.sh`, `install-venus.sh`, `get-venus-fw.sh`, `make-image.sh`, `flash-clean.sh`, `build-packages.sh`, `usb-internet.sh`, `add-wifi.sh`. Settings: `screen-blank.sh`, `bluetooth-off.sh`. Diagnostics: `crash-log.sh`, `blank-diag.sh`, `cpu-bench.sh`, `display-regs.sh`, `display-off-test.sh`, `panel-off.sh`, `clk-on.sh`, `venus-test.sh`, `rpm-watch`, and the older `pcie-*`, `wifi-*`, `talkman-usb-exp*`, `regpoke.c` |

Not in git (see `.gitignore`): built packages and images (`ota/`, `update/`
binaries, `image/`, `*.apk`), the 7.2 source tarball, logs, and
`firmware/` (proprietary Qualcomm firmware from the phone).

## Credits

- Mainline Lumia 950 device tree: Konrad Dybcio, Gustave Monce
- Lumia UEFI: WOA-Project (Lumia950XLPkg); BootShim: imbushuo
- UC120 USB-C driver and SMBCHG backport base: Android4Lumia950/linux
  (sonic011gamer); SMBCHG original: Yassine Oudjana, Alejandro Tafalla
- CPU clock driver, PMI8994 fuel gauge, PSCI idle states, thermistors and the
  MSM8974-style Venus IOMMU: EpicLPer's Lumia 950/950 XL kernel work
