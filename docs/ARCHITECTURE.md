<!--
▄▀█ █▀█ █▀▀ █░█ █ ▀█▀ █▀▀ █▀▀ ▀█▀ █░█ █▀█ █▀▀
█▀█ █▀▄ █▄▄ █▀█ █ ░█░ ██▄ █▄▄ ░█░ █▄█ █▀▄ ██▄

Why: the whole system in boot order, seven layers, each owned by one tool and
one folder, so a reader can find where any behaviour comes from.
-->
# Architecture: seven layers, in boot order

**Anubis is seven layers, each owned by one tool and one folder.** Read them in
the order the machine starts them and the whole system fits in your head. Each
section names the files; the decisions behind them are in [`adr/`](adr/README.md).

| # | layer | owner | where it lives in this repo |
|---|---|---|---|
| 1 | Disk and boot | Btrfs, GRUB, grub-btrfs, mkinitcpio | `system/common/etc/` (GRUB, initramfs, zram), install/ARCH_INSTALL.md |
| 2 | Login and session start | getty, zsh, uwsm | `system/common/etc/systemd/system/getty@tty1.service.d/autologin.conf`, `home/dot_zshenv`, `home/private_dot_config/zsh/`, `home/private_dot_config/uwsm/` |
| 3 | Hyprland's configuration | Hyprland (Lua) | `home/private_dot_config/hypr/` |
| 4 | Colour | matugen, `wall-set` | `home/private_dot_config/themes/`, `home/private_dot_config/matugen/` |
| 5 | Bar, menus, notifications | waybar, rofi, mako | `home/private_dot_config/{waybar,rofi,mako}/`, `home/dot_local/bin/` |
| 6 | Keeping it safe | chezmoi, `system/apply`, etckeeper, Timeshift | `home/`, `system/`, `packages/`, `scripts/lint` |
| 7 | Power | TLP, gpu-off | `system/hosts/z16/` |

Across all seven sits the **host profile**: `chezmoi init` asks once per machine
for `hardware`, `gpu`, `cpu`, `laptop` and the optional groups, and only the
files that differ per machine read it ([ADR 0010](adr/0010-generic-profile-z16-overlay.md),
[ADR 0011](adr/0011-four-gpu-profiles.md), [ADR 0012](adr/0012-optional-groups.md)).
Check: `chezmoi data | jq '{hardware, gpu, cpu, laptop, dev, gaming, work_odoo}'`.

## From power button to desktop

```mermaid
flowchart TD
    fw[UEFI firmware<br>Secure Boot with own keys: Z16] --> grub[GRUB<br>menu + grub-btrfs snapshot entries]
    grub --> initrd[initramfs<br>systemd hooks + grub-btrfs-overlayfs]
    initrd --> sysinit[systemd: sysinit<br>z16 on battery: gpu-off removes the dGPU]
    sysinit --> getty[getty on tty1<br>autologin]
    getty --> zsh[zsh login shell<br>~/.zshenv sets ZDOTDIR]
    zsh --> zprofile[.zprofile<br>uwsm check may-start]
    zprofile -->|exec| uwsm[uwsm start hyprland.desktop<br>reads uwsm/env, env-hyprland]
    uwsm --> hypr[Hyprland<br>hyprland.lua + modules]
    hypr -->|hyprland.start| lock[hyprlock<br>= the login screen]
    hypr --> apps[autostart.lua: awww-daemon,<br>wl-clip-persist, playerctld]
    uwsm --> target[graphical-session.target]
    target --> units[user units: waybar, mako, hypridle,<br>hyprsunset, cliphist, polkit agent,<br>ssh-agent, crash-notify.path, battery-notify.timer]
```

## 1. Disk and boot

Three partitions: a 1 GiB ESP at `/efi`, a Btrfs root, and an ext4 `/games`
outside every snapshot. The Btrfs root has flat subvolumes (`@`, `@home`,
`@log`, `@cache`, `@docker`, `@libvirt`), and only `@` is snapshotted, so a
rollback never erases logs or grows with Docker layers. `/boot` lives inside
`@`, so a Timeshift restore brings back the kernel that matches its modules.
(install/ARCH_INSTALL.md, Decisions.)

GRUB's menu has a submenu of snapshots that grub-btrfsd regenerates whenever
Timeshift makes one, so every snapshot is bootable. The initramfs hook
`grub-btrfs-overlayfs` lays a writable overlay on a read-only snapshot so it can
boot. Swap is zram (half of RAM, zstd), so there is no hibernation.

Files: `system/common/etc/default/grub.d/10-anubis.cfg`,
`system/common/etc/mkinitcpio.conf.d/10-anubis.conf`,
`system/common/etc/systemd/system/grub-btrfsd.service.d/override.conf`,
`system/common/etc/systemd/zram-generator.conf.d/zram.conf`.
Secure Boot: [SECURE-BOOT.md](SECURE-BOOT.md).

## 2. Login and session start

1. getty logs the user in on tty1 with no prompt (the autologin drop-in).
2. zsh reads `~/.zshenv`, the only dotfile in `$HOME`'s root; it points
   `ZDOTDIR` at `~/.config/zsh`.
3. `.zprofile` asks `uwsm check may-start` (tty1, login shell, no session yet)
   and `exec`s `uwsm start hyprland.desktop`. Because of `exec`, logging out ends
   the login and getty starts over, landing on the lock screen
   ([ADR 0005](adr/0005-uwsm-from-tty1.md)).
4. uwsm loads `~/.config/uwsm/env` (XDG directories, `PATH`, toolkit and cache
   variables) and `env-hyprland` (`AQ_DRM_DEVICES` on the hybrid profile).
5. Hyprland starts, and its `hyprland.start` hook runs hyprlock first: the lock
   screen is the login screen ([ADR 0004](adr/0004-no-display-manager.md)).
6. uwsm activates `graphical-session.target`, which starts every enabled user
   unit (the list is in `home/run_onchange_after_enable-user-units.sh.tmpl`).
7. `autostart.lua` starts the three programs that have no unit (awww-daemon,
   wl-clip-persist, playerctld), each in its own scope via `uwsm app`.

If Hyprland cannot start, step 3 loops; the escape is another tty
([RUNBOOK, Recovery](RUNBOOK.md#recovery)).

## 3. Hyprland's configuration

`hyprland.lua` only `require`s eight modules, in an order that matters:
`monitors` first (everything else assumes the outputs), then `input`, `look`,
`animations`, `rules`, `binds`, `autostart`, and `gamemode` last so its
overrides win. `monitors.lua` is rendered from the host profile
(`home/.chezmoitemplates/hypr/monitors-<hardware>.lua`).

State that scripts change lives in tiny generated modules, loaded with
`pcall(require, …)` and a fallback, so a missing or broken file never breaks
the config: `accents.lua` and `palette.lua` (matugen), `animation-choice.lua`
(`anim-pick`), `gamemode-state.lua` (`gamemode`). A script writes one of those
files and runs `hyprctl reload`. Check after any change:
`hyprctl reload && hyprctl configerrors` prints nothing.

## 4. Colour

Neutrals come from the theme (`~/.config/themes/<id>/palette.json`), accents
from the wallpaper through matugen; `wall-set` is the one entry point. The bar
and the lock screen keep Mocha neutrals in every theme. Full pipeline:
[THEMING.md](THEMING.md).

```mermaid
flowchart LR
    pick[SUPER+Shift+W wall-pick<br>SUPER+Alt+Left/Right wall-step<br>SUPER+Shift+T theme-pick → theme-set] --> ws[wall-set]
    pal[themes/&lt;id&gt;/palette.json<br>neutrals] --> mg
    img[wallpaper image<br>accents] --> mg
    ws --> awww[awww: show the image]
    ws --> mg[matugen<br>18 templates]
    mg --> files[generated files:<br>palette.* and accents.* per app]
    files --> sig[signalled by wall-set:<br>kitty, waybar, mako,<br>Hyprland, cava]
    files --> lazy[read on next open:<br>rofi, hyprlock, GTK, starship,<br>hyprtoolkit, Vesktop, Heroic, Neovim]
    files --> sp[Spotify: spicetify refresh<br>+ spotify-reload]
```

The split on the right is what removes the daemon: only five programs hold
colours in memory, so only they get a signal.

## 5. Bar, menus, notifications

waybar's layout is `layout.jsonc.tmpl` (templated: battery and backlight only
on laptops); each module is a file under `waybar/modules/`. `config.jsonc.tmpl`
picks the outputs: on laptops eDP-1 gets its own bar with shorter title,
weather and media text, because the full bar overlaps on its 1536 px. Custom modules are
scripts that print one JSON line; they refresh on a timer and, for instant
feedback, on a real-time signal the script sends: 10 weather, 11 notifications
bell, 12 game mode, 13 night light, 14 pomodoro, 20 updates.
Check: `grep -rn '"signal"' ~/.config/waybar/modules/`.

rofi draws every menu (launcher, wallpapers, themes, clipboard, emoji, power
tiles, keybinds, games). `keyhint` (SUPER+grave, the key left of 1) builds the cheat sheet live from
`hyprctl binds`, so it cannot drift. mako shows notifications and doubles as the
volume and brightness slider (`osd`).

## 6. Keeping it safe

- **Dotfiles**: chezmoi, source in this repo's `home/`. Edit there, `chezmoi diff`,
  `chezmoi apply`. The `dots` function refuses to commit while home and repo
  disagree ([ADR 0001](adr/0001-chezmoi-manages-home.md)).
- **/etc**: the non-secret files are in `system/`, installed one reviewed diff at a
  time by `system/apply`; etckeeper keeps a local history of every live change
  ([ADR 0013](adr/0013-etc-layer-in-system.md)).
- **Packages**: `packages/*.lst`, one reason per line; `packages/lists` turns
  the profile into the list files ([packages/README.md](../packages/README.md)).
- **Snapshots**: Timeshift on a schedule, plus `sysupdate` (the bar's update
  icon), which snapshots first when the batch holds a kernel, driver, systemd,
  mesa or Hyprland-stack package ([ADR 0028](adr/0028-one-upgrade-path.md)).
- **Housekeeping**: `spring-clean` prunes caches and audits the installed
  packages against the lists, asking before each destructive step.
- **Checks**: `scripts/lint` (shellcheck, Lua, JSON, templates for every
  profile, links, Why lines, README numbers), also run by CI.
- **Crashes**:

```mermaid
flowchart LR
    crash[a process crashes] --> cd[systemd-coredump<br>/var/lib/systemd/coredump]
    cd --> path[crash-notify.path<br>PathChanged]
    path --> notify[crash-notify<br>notification with an action]
    notify -->|click| diag[diag<br>writes a facts report]
    diag --> ai[ai -r: agent reads the report<br>read-only]
```

The core file itself never leaves the machine; the agent sees only the report.

## 7. Power

On a battery boot of the Z16, `gpu-off.service` takes the RTX 4070 off the PCI
bus before its driver binds; TLP caps the CPU at 60 % with no dynamic boost;
the panel runs at 60 Hz; the border animation runs once instead of looping (on
every machine). In every power state TLP also lets the idle Thunderbolt 4 USB
controller suspend, which its defaults skip (about 5.7 W on battery). The Z16's
kernel line carries `pcie_aspm=force`, so the NVMe link reaches L1.2 and the CPU
package PC10 (about 6 W, [ADR 0031](adr/0031-pcie-aspm-force-on-z16.md)). On AC the
dGPU stays and TLP switches to performance. Numbers,
files and what failed: [POWER.md](POWER.md). The machine itself:
[hosts/z16.md](hosts/z16.md).
