#!/bin/sh
# Read-only: show what the display controller (MDP) the UEFI set up is still
# doing. Ping-pong auto-refresh (bit 31) pushes frames to the command-mode
# panel; an interface timing engine (bit 0) streams video mode.
#   PHONE=ankit@192.168.1.186 sh ~/talkman/tools/display-regs.sh
# MDP mapped at 0xfd901000 (MSM8994 MDP5 v1.10): PP n at +0x70000 + 0x800*n,
# AUTOREFRESH_CONFIG at PP + 0x30; INTF n at +0x6a000 + 0x800*n, TIMING_ENGINE_EN
# at INTF + 0x0. Asks for the phone's sudo password once.
phone="${PHONE:-ankit@172.16.42.1}"
ssh -t -o ConnectTimeout=8 "$phone" 'sudo sh -c "
rp=/usr/local/bin/regpoke
for n in 0 1 2 3; do a=\$(printf 0x%x \$((0xfd971030 + 0x800 * n))); echo \"PP\$n autorefresh  \$a = \$(\$rp r \$a)\"; done
for n in 0 1 2 3 4; do a=\$(printf 0x%x \$((0xfd96b000 + 0x800 * n))); echo \"INTF\$n timing-en  \$a = \$(\$rp r \$a)\"; done
"'
