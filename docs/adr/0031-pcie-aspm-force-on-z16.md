<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records why the Z16 boots with pcie_aspm=force against its firmware's word, and what that risks.
-->
# 0031. The Z16 boots with `pcie_aspm=force`, so the NVMe link reaches L1.2

- Status: accepted 2026-12-15 (idle-wakeups investigation; plan approved by Ahmed)
- Related: 0009, 0010

## Context
At idle on battery the CPU package never went deeper than PC3 (`turbostat`,
2026-12-15: `Pkg%pc3` 77 to 95 %, PC6 and deeper 0 %, `PkgWatt` about 3 W).
The cores were not the cause: `Any%C0` was 2 to 7 %.

The NVMe sits behind Intel VMD (controller 8086:a77f). The kernel's `vmd`
driver enables every ASPM state on the links behind it, L1 substates
included, and sets their LTR when the BIOS left it at zero
(`VMD_FEAT_BIOS_PM_QUIRK`, `vmd_pm_enable_quirk()` in
`drivers/pci/controller/vmd.c`). The firmware's FADT declares ASPM
unsupported, so the kernel keeps no ASPM control and refuses that request:
`journalctl -k -b -1 -g "can't override BIOS ASPM"` names `10000:e1:00.0`
on a normal boot. `pcie_aspm=force` stops the FADT path from taking that
control away (`pcie_no_aspm()` in `drivers/pci/pcie/aspm.c`).

One battery boot with `pcie_aspm=force` (2026-12-15), adding the NVMe link's
states one at a time through `/sys/bus/pci/devices/10000:e1:00.0/link/`:

| NVMe link | deepest package state | `PkgWatt` |
|---|---|---|
| all off (the BIOS setting) | PC3 92 to 94 % | 2.72 to 2.77 W |
| L1 | PC3 94 to 95 % | 1.22 to 1.29 W |
| + L1.1 | PC8 84 to 90 % | 0.26 to 0.40 W |
| + L1.2 | PC10 56 to 85 % | 0.30 to 0.34 W |

The battery read 11.4 W with the states off and 6.1 W with them on, on the
same boot. On that boot a btrfs scrub (59.8 GiB) found no errors, and an
s2idle suspend and resume kept the states. The kernel logged no nvme, PCIe
or AER warnings. With the parameter installed, a normal boot idled at 6.7 to
7.0 W under POWER.md's standard conditions, against 12.8 to 13.2 W before.

## Decision
The Z16 adds `pcie_aspm=force` to the kernel line through its own GRUB
drop-in. Nothing else changes: the ASPM policy stays `default`, so links
keep the BIOS settings unless a driver asks, as vmd does.

## Consequences
- About 6 W less at idle on battery (12.8 to 13.2 → 6.7 to 7.0 W), and the
  package reaches PC10.
- The kernel now overrides the firmware's "ASPM unsupported". The kernel
  documentation warns that forcing ASPM "may cause system lockups". The
  sign would be NVMe timeouts or AER errors in `journalctl -k`.
  Escape for one boot: at the GRUB menu press `e` and delete the
  parameter (docs/RUNBOOK.md, Recovery).
- The kernel owns ASPM on every link, so `link/*_aspm` appears in sysfs and
  writes there take effect. Writing 0 to `l1_aspm` also clears the
  substates, and writing 1 brings back L1 only (`aspm_attr_store_common()`).
- AC boots keep the dGPU on its link. The BIOS keeps ASPM off there, and
  `force` leaves it so (`LnkCtl: ASPM Disabled`). Checked 2026-12-15: nvidia
  binds (`nvidia-smi -L`), the G5 works, and the PCIe error counters
  (`aer_dev_*`) read 0. G5 artifacts on one boot turned out unrelated: they
  persisted on a boot without `force` and cleared when the cable was replugged.
- Not tried: turning VMD (Intel RST) off in the firmware. The NVMe would then
  sit on a plain root port. The kernel would still have no ASPM control, so
  the link would keep whatever the BIOS sets there, which is unknown.
  Whether this firmware offers the switch at all is not checked.

## Evidence
- `system/hosts/z16/etc/default/grub.d/50-z16.cfg`
- docs/POWER.md, Measurements
- Check (after a reboot): `cat /sys/bus/pci/devices/10000:e1:00.0/link/l1_2_aspm` prints `1`,
  and `journalctl -k -b -g "can't override BIOS ASPM"` prints nothing
