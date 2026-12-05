# Audit: 6.16 port (r55) vs EpicLPer's 7.2 tree (2026-12-05)

7.2 tree: EpicLPer `linux-octagon-next` at `e276e358` (Linux 7.2.0), plus our
carry-over `patches/0001-lumia-950-fixes-on-octagon-next.patch` (USB glue PHY
init, CSR wake, TCSR port routing, UC120 and clk-cpu fixes). Userspace stays
postmarketOS **v26.06**; postmarketOS edge is not part of this plan.

Method: each r55 kernel patch was dry-run against the 7.2 tree (reverse = already
there, forward = missing), then conflicting ones were checked by hand by
their key markers (drivers, DT nodes, properties).

## Per patch

| r55 patch | Feature | In 7.2? | Action |
|---|---|---|---|
| 0002 | UC120 USB-C driver | yes (own version, no role switch) | none (device mode only) |
| 0003 | PMI8994 SMBCHG charger | yes (`qcom-smbchg.c`) | none |
| 0004 | USB-C OTG / charger DT | yes (own version) | none |
| 0005 | hall sensors, camera keys DT | yes | none |
| 0006 | BLSP DMA fix | yes (identical) | none |
| 0007 | DWC3 peripheral mode | yes (`dr_mode = "peripheral"` in msm8994.dtsi) | none |
| 0008 | USB HS PHY rails, uc120 autoload | yes (identical) | none |
| 0009/0011/0012 | DWC3 SNPS PHY init, CSR wake, TCSR routing | via our carry-over 0001 | none |
| 0010 | PCIe + QCA6174 Wi-Fi | yes (own MSM8994 PCIe + QMP PHY + Wi-Fi node) | none |
| 0013 | PCIe bring-up trace | no | not needed (debug only) |
| **0014** | PCIe root port kept awake (oops fix) | **no** (`pm_runtime_forbid` missing) | **port by hand** (1 hunk) |
| **0015** | PCIe slow link wait (10 s) | **no** | **port by hand** (1 hunk) |
| 0020 | VDD_GFX always-on (RPM fix) | yes | none |
| 0021-0023, 0025, 0026 | PMI8994 fuel gauge, signed current | yes (`qcom-pmi8994-fg.c`) | none |
| 0024 | fuel gauge DT + BV-T5E profile | yes (talkman dts) | none (applying it would duplicate nodes) |
| 0027 | PSCI idle states | yes (msm8994.dtsi) | none |
| 0028 | board thermistors, ramoops | yes (octagon dtsi, talkman dts) | none |
| 0029 | console soft blank (simpledrm) | no | keep as fallback if the native display fails |
| **0030** | drop camera keys (stuck focus key blocks blanking) | **no** (keys still in octagon dtsi) | **apply** (applies cleanly) |
| 0031 | Venus IOMMU (MSM8974 style) | yes | none |
| **0032** | Venus MSM8994 resources + talkman node | **no** | port if Venus is wanted (untested on 6.16 too) |

## Things 7.2 adds or changes

- **Native display**: `panel-microsoft-duke.c` (Duke 1440p dual-DSI command-mode
  panel) and MDSS/dual-DSI enabled in the talkman dts. **But the built
  7.2-r1 package does not include the panel driver**: `CONFIG_DRM_PANEL_MICROSOFT_DUKE`
  is missing from `config-postmarketos-qcom-msm8994-next.aarch64`. It must be
  set (`=m`) for the display to work. Status upstream: work in progress.
- **CPU frequency scaling is wired in by default**: msm8994.dtsi has the OPP
  tables, `apcc` CPU clocks and `cpu-supply`, and the package config has
  `CONFIG_QCOM_CLK_CPU_MSM8994=m` + `CONFIG_CPUFREQ_DT=m`, which autoload. That is
  the setup that froze the phone on 6.16. To keep scaling off: set
  `CONFIG_QCOM_CLK_CPU_MSM8994` off (the CPUs then keep the firmware clocks).
- GPU: disabled in the talkman dts (fine).

## Work to get a 7.2 test kernel at r55's level (no edge)

1. Config: `CONFIG_DRM_PANEL_MICROSOFT_DUKE=m`, `# CONFIG_QCOM_CLK_CPU_MSM8994 is not set`.
2. Port 0014 and 0015 by hand (PCIe; two single-hunk changes).
3. Add 0030 (camera keys) and 0029 (soft blank fallback); both apply cleanly.
4. Optional: port the driver part of 0032 (Venus).
5. Rebuild `linux-postmarketos-qcom-msm8994-next` (first 7.2 build without ccache:
   expect 30-60 min), install kernel-only with `ota-update.sh`; r55 stays as the
   GRUB fallback.

Estimate: steps 1-4 about 1-2 hours; then boot tests, which need a battery
that holds a charge. Native display / real screen-off depends on EpicLPer's
work-in-progress panel and DSI code and may not work on the first try.
