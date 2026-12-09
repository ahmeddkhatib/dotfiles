<!--
█▀█ █▀█ █░█░█ █▀▀ █▀█
█▀▀ █▄█ ▀▄▀▄▀ ██▄ █▀▄

Why: how the Z16 went from 36.8 W to about 13 W at idle on battery: each saving,
the file that makes it, how it was measured, and what was tried and failed.
-->
# Power: MSI Creator Z16

**Idle on battery: 36.8 W → about 13 W, about 2.8× the runtime.** Three
changes do most of it: the NVIDIA dGPU leaves the PCI bus on battery boots,
the border animation stops redrawing forever, and the Thunderbolt USB
controller is allowed to suspend. Everything here is the `z16` overlay unless
a row says otherwise; other machines get none of it.

Measured during the power sessions (November 2026: 36.8 W → 17.5 W) and on
2026-12-09 (17.5 W → 12.8 to 13.2 W): idle, Firefox open on one page,
backlight at 40 %. Details: [Measurements](#measurements).

## Where each watt went

| change | saved | file |
|---|---|---|
| Border animation `style = "once"` instead of `"loop"` (no idle redraw) | ~7.0 W | [`home/private_dot_config/hypr/modules/animations.lua`](../home/private_dot_config/hypr/modules/animations.lua) (every machine) |
| dGPU removed from the PCI bus on battery boots | ~8.3 W | [`system/hosts/z16/etc/systemd/system/gpu-off.service`](../system/hosts/z16/etc/systemd/system/gpu-off.service), [`home/private_dot_config/uwsm/env-hyprland.tmpl`](../home/private_dot_config/uwsm/env-hyprland.tmpl) |
| Backlight capped at 40 % on unplug | ~2.4 W | [`system/hosts/z16/etc/udev/rules.d/90-battery-brightness.rules`](../system/hosts/z16/etc/udev/rules.d/90-battery-brightness.rules) |
| eDP-1 at 60.04 Hz, always (the G5 is the gaming screen) | ~1.6 W | [`home/.chezmoitemplates/hypr/monitors-z16.lua`](../home/.chezmoitemplates/hypr/monitors-z16.lua) |
| TLP on battery: EPP `balance_power`, CPU capped at 60 %, no dynamic boost | not measured alone | [`system/hosts/z16/etc/tlp.d/10-z16.conf`](../system/hosts/z16/etc/tlp.d/10-z16.conf) |
| Thunderbolt 4 USB controller (19:00.0) allowed to suspend (December 2026) | ~5.7 W (4.9 to 6.6) | [`system/hosts/z16/etc/tlp.d/10-z16.conf`](../system/hosts/z16/etc/tlp.d/10-z16.conf) |

The four November rows add up to 19.3 W, that session's total saving. They
were measured one at a time, so treat each as approximate. The Thunderbolt row
was measured on one boot by forcing the controller awake and back (see
[Measurements](#measurements)). It saves far more than a USB controller should
draw, but none of it inside the CPU package: `turbostat` read the same package
power and package C-states with the controller awake or suspended. Where the
rest goes (presumably the Thunderbolt hardware the controller powers down with
it) is not measured.

The brightness cap fires on the unplug event only: a boot that starts on
battery keeps whatever brightness the firmware restored. Then set it yourself
(`brightnessctl set 40%`).

## gpu-off: how the dGPU is removed without hanging the boot

The RTX 4070 cannot runtime-suspend on this firmware, so the only way to stop
its 7.5 to 8.3 W idle draw is to take it off the bus. Why that way, and the
trade-off: [ADR 0009](adr/0009-gpu-off-on-battery-boots.md).

- The unit runs before udev coldplug (`Before=systemd-udev-trigger.service`,
  `DefaultDependencies=no`), so nvidia never binds. It removes 01:00.1 (audio)
  and then 01:00.0 (GPU).
- `ConditionACPower=false` skips it on AC. That check needs the kernel's AC
  and battery drivers built in, not modules. Check: `zgrep -E
  'CONFIG_ACPI_(AC|BATTERY)=' /proc/config.gz` prints both `=y`.
- `TimeoutStartSec=10` caps a stuck removal.
- The first version ran at `multi-user.target` and hung the boot forever: the
  removal raced nvidia-drm's start ("Attempting to remove device with non-zero
  usage count").
- `env-hyprland` lists `/dev/dri/nvidia-dgpu` in `AQ_DRM_DEVICES` only if the node exists.

Check (battery boot): `lspci -d 10de:` prints nothing, and
`systemctl status gpu-off.service` shows it ran (`status=0/SUCCESS`).
Bring the GPU back without a reboot: `echo 1 | sudo tee /sys/bus/pci/rescan`,
then log out and in so Hyprland reopens the cards.
Undo for good: `sudo systemctl disable gpu-off.service`.
**If a boot hangs:** plug in the charger (the condition then skips the unit), or
add `systemd.mask=gpu-off.service` to the kernel line from the GRUB menu (`e`).
Details: [RUNBOOK, Recovery](RUNBOOK.md#recovery).

## TLP

TLP does the CPU and runtime-PM tuning; why TLP and not power-profiles-daemon:
[ADR 0007](adr/0007-tlp-over-power-profiles-daemon.md). The drop-in keeps
`/etc/tlp.conf` stock. Profiles: `PRF` on AC, `BAL` on battery, `SAV` by hand
(the bar's profile switcher, through tlp-pd).

| setting | PRF (AC) | BAL (battery) | SAV |
|---|---|---|---|
| EPP | balance_performance | balance_power | power |
| turbo | on | on | off |
| HWP dynamic boost | on | off | off |
| max performance | 100 % | 60 % (~3.2 GHz of 5.4) | 100 % (base clock, turbo is off) |

Also in every profile: `RUNTIME_PM_ENABLE="01:00.0 01:00.1 19:00.0"`. TLP's
default driver denylist (`nvidia xhci_hcd`, in `/usr/share/tlp/defaults.conf`)
would otherwise leave the dGPU and the Thunderbolt USB controller at
`power/control=on`. The chipset's USB controller (00:14.0) needs no entry: the
kernel sets it to `auto` itself. On `SAV` only, Bluetooth goes off when nothing
is connected.

Check: `sudo tlp-stat -c` lists these values; `tlpctl get` shows the profile;
`cat /sys/bus/pci/devices/0000:19:00.0/power/runtime_status` prints `suspended`
with nothing plugged into the USB-C ports.
Undo: `sudo rm /etc/tlp.d/10-z16.conf && sudo tlp start`.

## Low battery

[`battery-notify`](../home/dot_local/bin/executable_battery-notify) runs each
minute from a user timer (laptops only): a notification at 20 %, then critical
ones at 10 % and 5 % that stay on screen and show through do-not-disturb.
Plugging in closes the alert. At 2 % UPower powers the machine off: there is no
hibernation (swap is zram).
Check: `systemctl --user list-timers battery-notify.timer`.

## What does not work on this machine

- **NVIDIA RTD3** (runtime D3): `Runtime D3 status: Not supported`, even with
  `NVreg_DynamicPowerManagement=0x02` (since removed). The driver also keeps
  ASPM off on its link. Hence gpu-off.
- **msi-ec**: firmware `15G3EMS1.105` is unsupported, so there are no charge
  thresholds and no `platform_profile`. Battery health was 61 %.
- **ASPM**: the FADT declares it unsupported and the BIOS keeps control.
  `pcie_aspm=force` works, but NVMe L1/L1.2 saved about 0 W, so it was dropped.
- **Package C-states** go no deeper than PC2, even without the dGPU (turbostat,
  2026-12-09: PC2 6 to 37 %, PC3 and deeper 0 %; the November notes said PC3).
  The Thunderbolt controller is not the blocker: suspending it changed nothing
  there. Some core is awake about half the time (`Any%C0` 34 to 62 %); the cause
  is not found (CNVi, ISH or firmware are the remaining suspects).
- `nvidia-smi`'s 2.86 W idle figure understates the dGPU's real cost (7.5 to
  8.3 W measured at the battery).

## Measurements

Only valid on battery: on AC the battery reports charge current. `BAT1` has no
`power_now`, so the loop multiplies current by voltage, 15 samples 2 s apart:

```sh
for i in $(seq 15); do echo "$(cat /sys/class/power_supply/BAT1/current_now) $(cat /sys/class/power_supply/BAT1/voltage_now)"; sleep 2; done | awk '{s+=$1*$2} END {printf "system avg: %.1f W\n", s/NR/1e12}'
```

Conditions: unplugged for a few minutes, backlight at 40 %
(`brightnessctl set 40%`), Firefox open on one page, nothing else running, no
input during the 30 s.

| date | state | idle on battery |
|---|---|---|
| 2026-11 | before the power work | 36.8 W |
| 2026-11 | after it | 17.5 W |
| 2026-12-09 | same setup, nothing running, Firefox closed; Thunderbolt USB controller stuck at `control=on` | 19.4 W |
| 2026-12-09 | controller set to `auto` (not the standard conditions: one Firefox tab at 25 % CPU with audio open) | 17.7 W |
| 2026-12-09 | after a reboot with `19:00.0` in the TLP drop-in; standard conditions, 3 to 6 min uptime, battery 60 % (two runs of the loop) | 12.8 to 13.2 W |
| 2026-12-09 | same boot, controller toggled: `auto`, then forced `on` (`echo on \| sudo tee /sys/bus/pci/devices/0000:19:00.0/power/control`), then `auto` again | 14.5 W, 19.4 W, 12.8 W |

The first two December readings come from a one-off probe (battery watts plus
interrupt rates), not the loop above. The toggle on one boot is what sets the
controller's saving at 4.9 to 6.6 W.

Package C-states and package power with the controller suspended and awake,
same boot, 30 s settle after each switch, 3 samples of 5 s each (power source
not recorded):

```sh
sudo turbostat --quiet --Summary --interval 5 --num_iterations 3
```

| 2026-12-09, controller | `Pkg%pc2` | `Pkg%pc3` and deeper | `PkgWatt` |
|---|---|---|---|
| `auto` | 6.0 to 24.8 % | 0 % | 10.0 to 10.5 W |
| forced `on` | 13.4 to 36.7 % | 0 % | 10.0 to 10.2 W |
| `auto` again | 12.1 to 20.1 % | 0 % | 10.4 to 13.8 W (a busy last sample) |

`turbostat` is its own package (`pacman -S turbostat`). Its C10 column is
`Pk%pc10`, not `Pkg%pc10`: `--show` refuses a misspelt name.
