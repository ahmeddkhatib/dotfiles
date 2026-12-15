# system/: the /etc layer

Why: chezmoi manages `$HOME` only. These are the files under `/etc` that make a
machine Anubis, kept at their real paths and installed by hand after review.

```
system/apply                     # dry run: common + the overlay named by chezmoi data .hardware
system/apply --install           # ask y/N per differing file, sudo install -D
system/apply --host z16          # name the overlay yourself (--host generic: common only)
```

- `common/` is for every machine; `hosts/<name>/` adds files for one machine (`z16`: MSI Creator Z16).
- Lines starting `#:` at the top of a file are documentation for this repo: what, why, verify, undo.
  `apply` strips them, and replaces `@USER@` with `$USER`, before it compares or installs.
- `apply` never runs a follow-up command; it prints the ones the installed files need, once, at the end.
  It keeps the first original as `<file>.anubis-bak`, so undo is `sudo mv <file>.anubis-bak <file>`.
- `common/units` and `hosts/<name>/units` list unit states (`enable`, `mask`), which are symlinks in /etc: checked, never changed.
- Exit status: 0 nothing differs, 1 something differs or is unreadable (dry run), 2 usage error.

## Files

| file (under /etc) | host | purpose | follow-up after install |
|---|---|---|---|
| `systemd/system/grub-btrfsd.service.d/override.conf` | common | grub-btrfsd follows Timeshift's snapshot folders (`-t`) | `systemctl daemon-reload` |
| `systemd/system/getty@tty1.service.d/autologin.conf` | common | tty1 autologin of `@USER@`; `.zprofile` starts uwsm, Hyprland starts locked | `systemctl daemon-reload` |
| `systemd/zram-generator.conf.d/zram.conf` | common | zram swap: RAM/2, zstd, priority 100 | `systemctl daemon-reload`, reboot |
| `sysctl.d/99-zram.conf` | common | VM tuning for swap on zram | `sysctl --system` |
| `modprobe.d/nowatchdog.conf` | common | blacklist the Intel TCO watchdog | `mkinitcpio -P` |
| `environment` | common | EDITOR, VISUAL = nvim | log out and in |
| `locale.gen` | common | en_US.UTF-8, ar_EG.UTF-8 | `locale-gen` |
| `pacman.conf` | common | Color, ParallelDownloads, [multilib], IgnorePkg postgresql | – |
| `systemd/journald.conf.d/10-anubis.conf` | common | journal capped at 200M (stock journald.conf untouched) | `systemctl restart systemd-journald` |
| `xdg/reflector/reflector.conf` | common | reflector: 20 latest HTTPS mirrors by rate | – |
| `ssh/ssh_known_hosts` | common | github.com host keys (checked against api.github.com/meta, 2026-11-30) | – |
| `mkinitcpio.conf.d/10-anubis.conf` | common | systemd HOOKS with grub-btrfs-overlayfs, no fsck | `mkinitcpio -P` |
| `mkinitcpio.conf.d/20-z16.conf` | z16 | `MODULES=(i915)`: early KMS on the iGPU | `mkinitcpio -P` |
| `default/grub.d/10-anubis.cfg` | common | 2 s menu, theme, kernel line (loglevel=3 quiet, zswap off, nowatchdog), no BOOTNEXT entries | `grub-mkconfig -o /boot/grub/grub.cfg` |
| `default/grub.d/50-z16.cfg` | z16 | gfxmode 2560x1600 (nvidia_drm options dropped: driver defaults, D8); `pcie_aspm=force` so the NVMe link gets its L1 substates (ADR 0031) | `grub-mkconfig -o /boot/grub/grub.cfg` |
| `systemd/system/gpu-off.service` | z16 | remove the RTX 4070 from PCI on battery boots | `systemctl daemon-reload`, `systemctl enable gpu-off.service` |
| `tlp.d/10-z16.conf` | z16 | TLP profiles, EPP, turbo caps, dGPU runtime PM | `tlp start` |
| `udev/rules.d/90-battery-brightness.rules` | z16 | cap the backlight at 40 % on unplug | `udevadm control --reload` |
| `udev/rules.d/90-touchscreen-off.rules` | z16 | deauthorize the unused ELAN touchscreen | `udevadm control --reload`, reboot |
| `modprobe.d/spd5118.conf` | z16 | blacklist spd5118 (resume fails with -6) | `mkinitcpio -P` |
| unit: `fstrim.timer` enabled | common | weekly TRIM where online discard is off (D7) | `systemctl enable fstrim.timer` (runs from next boot; `start` for now) |
| unit: `gpu-off.service` enabled | z16 | link in `sysinit.target.wants/` | `systemctl enable gpu-off.service` |
| unit: `systemd-rfkill.service`, `.socket` masked | z16 | asked for by TLP's radio switching | `systemctl mask …` |

Stock files stay stock: `default/grub`, `journald.conf` and `mkinitcpio.conf` are changed only through drop-ins.

## Stays local (not tracked)

| file (under /etc) | why |
|---|---|
| `NetworkManager/system-connections/*`, `sudoers.d/10-wheel`, `shadow`, `gshadow`, `*-` backups | secret (sudoers content: install/ARCH_INSTALL.md) |
| `passwd`, `group`, `subuid`, `subgid` | accounts, created with the users |
| `fstab`, `timeshift/timeshift.json` | device UUIDs; written by genfstab and Timeshift |
| `hostname`, `locale.conf`, `vconsole.conf`, `localtime` | machine identity; install/ARCH_INSTALL.md Phase 4 writes them |
| `udev/rules.d/10-gpu-names.rules` | generated from the PCI addresses by `install/first-launch.sh` |
| `pacman.d/mirrorlist`, `resolv.conf`, `shells`, `mkinitcpio.d/linux.preset`, `cron.d/timeshift-hourly`, `ca-certificates/extracted/*`, `pacman.d/gnupg/*`, `ld.so.cache`, etckeeper files | generated by their tools |
