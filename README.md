

https://github.com/user-attachments/assets/87950de6-a882-4fa2-a57a-489de6c884ac

<!--
▄▀█ █▄░█ █░█ █▄▄ █ █▀
█▀█ █░▀█ █▄█ █▄█ █ ▄█

Why: the repo's front page: what Anubis is, how it looks, and where to start
(install/ARCH_INSTALL.md). Gallery images are in .github/assets; the hero video
is uploaded to GitHub instead (.github/assets/README.md).
-->
<div align="center">

<a href="#gallery">
  <img src="https://readme-typing-svg.demolab.com?font=JetBrains+Mono&weight=700&size=34&duration=3200&pause=900&color=CBA6F7&center=true&vCenter=true&width=820&height=64&lines=Anubis;Ahmed+Khatib's+Arch+%2B+Hyprland;One+wallpaper.+One+palette.+Everywhere.;Every+line+understood." alt="Anubis: Ahmed Khatib's Arch + Hyprland dotfiles">
</a>

<p>
  <img src="https://img.shields.io/badge/Arch_Linux-1e1e2e?style=for-the-badge&logo=archlinux&logoColor=89b4fa" alt="Arch Linux">
  <img src="https://img.shields.io/badge/Hyprland_0.57-1e1e2e?style=for-the-badge&logo=lua&logoColor=cba6f7&label=&labelColor=1e1e2e" alt="Hyprland 0.57, Lua config">
  <img src="https://img.shields.io/badge/Catppuccin_Mocha-1e1e2e?style=for-the-badge&logoColor=f5c2e7" alt="Catppuccin Mocha">
  <img src="https://img.shields.io/badge/chezmoi-1e1e2e?style=for-the-badge&logo=git&logoColor=a6e3a1" alt="chezmoi">
</p>
<p>
  <img src="https://img.shields.io/badge/Maintained-Daily_driver-a6e3a1?style=flat-square&labelColor=313244" alt="Maintained: daily driver">
  <img src="https://img.shields.io/badge/Idle_on_battery-7_W-89b4fa?style=flat-square&labelColor=313244" alt="Idle on battery: about 7 W">
  <img src="https://img.shields.io/badge/AUR_packages-8-f9e2af?style=flat-square&labelColor=313244" alt="AUR packages: 8">
  <img src="https://img.shields.io/badge/AI-engine--agnostic-f5c2e7?style=flat-square&labelColor=313244" alt="AI: engine-agnostic">
</p>

<!-- Hero video: drag .github/assets/system-readme.mp4 into GitHub's README editor
     and keep the https://github.com/user-attachments/assets/... line it puts here. -->
https://github.com/user-attachments/assets/ab71202d-5ed0-4a58-969f-3864c1d160d7


</div>

<br>

> **My daily driver**, built by hand on a bare Arch install. I started from HyDE's look,
> threw away everything I didn't understand, and rebuilt the rest one layer at a time.
> No installer, no theme engine, no background daemons: 34 short scripts and a palette
> that follows the wallpaper.

## Gallery

<table>
  <tr>
    <td width="50%"><img src=".github/assets/desktop.png" alt="The Anubis desktop"><p align="center"><b>The desktop.</b> Waybar on top, the launcher floating over the wallpaper.</p></td>
    <td width="50%"><img src=".github/assets/lockscreen.png" alt="Lock screen"><p align="center"><b>Lock = login.</b> tty1 autologin hands off to hyprlock. Clock set in <i>KhatibScript</i>, my own font.</p></td>
  </tr>
  <tr>
    <td width="50%"><img src=".github/assets/theming.gif" alt="Wallpaper recolours the desktop"><p align="center"><b>Wallpaper in, palette out.</b> One pick recolours the bar, menus, terminal, borders, lock screen and GTK.</p></td>
    <td width="50%"><img src=".github/assets/menus.gif" alt="Rofi menus"><p align="center"><b>One menu system.</b> Launcher, wallpapers, emoji, clipboard, keybind cheat sheet, power tiles.</p></td>
  </tr>
  <tr>
    <td width="50%"><img src=".github/assets/apps.png" alt="Vesktop and Spotify themed"><p align="center"><b>Apps follow too.</b> Vesktop and Spotify (Spicetify) take their colours from the same matugen palette.</p></td>
    <td width="50%"><img src=".github/assets/crash-diagnose.gif" alt="Crash diagnosis"><p align="center"><b>Crash → click → diagnosis.</b> An AI agent reads a facts report in read-only mode.</p></td>
  </tr>
</table>

<div align="center">
  <img src="https://readme-typing-svg.demolab.com?font=JetBrains+Mono&weight=600&size=22&duration=2600&pause=1200&color=89B4FA&center=true&vCenter=true&width=600&height=40&lines=What's+inside;Small.+Legible.+Recoverable." alt="What's inside">
</div>

| | |
|---|---|
| 🎨 **Wallpaper-driven theme** | SUPER+Shift+T picks a theme (Catppuccin Mocha, Tokyo Night or Nordic Blue) for the neutrals; matugen derives the accents from that theme's wallpapers, so text is always readable. |
| 🪟 **Polished, not heavy** | Blur, animations, fades to black on logout/reboot, a themed GRUB. All of it is cheap config. |
| 🤖 **AI, my way** | `SUPER+Shift+Return` opens an agent. Crashes offer a one-click diagnosis. Swapping the engine is one line. |
| 🔋 **Laptop-aware** | Idle power on battery cut from 36.8 W to about 7 W on my laptop ([how](docs/POWER.md)). The NVIDIA GPU is unplugged from the bus on battery boots, the Thunderbolt USB controller is allowed to sleep, and the SSD link reaches its deepest power state. Game mode on SUPER+G or a click on the bar. |
| 🛟 **Safe to break** | Btrfs snapshots bootable from GRUB, `/etc` tracked in the repo and in etckeeper, every change previewed (`chezmoi diff`, `system/apply`). |
| 📜 **Every line explained** | Each file starts with a banner and a `Why:` line. One concern per file. Nothing in `$HOME`'s root. |

## What it is

One repo that rebuilds the whole machine: the desktop in `$HOME` (chezmoi), the
`/etc` layer (`system/`), the package lists (`packages/`), and the docs that
take a blank disk to this desktop. It is machine-generic: `chezmoi init` asks
once for the GPU (Intel, AMD, NVIDIA or hybrid Intel + NVIDIA), CPU vendor,
laptop or not, and the optional parts (dev tools, gaming, Odoo work). My own
laptop, an MSI Creator Z16, is an opt-in overlay on top
([docs/hosts/z16.md](docs/hosts/z16.md)).

## Get it

| Step | Where |
|---|---|
| 1. Blank disk → Arch with Btrfs, zram, Timeshift → profile, packages, `/etc`, dotfiles | [**install/ARCH_INSTALL.md**](install/ARCH_INSTALL.md) |
| 2. Finish the machine: the fresh-machine checklist | [**docs/RUNBOOK.md**](docs/RUNBOOK.md) |
| 3. Understand it | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) |

## A 5-minute tour

1. **Boot.** GRUB waits 2 s (a submenu lists every Timeshift snapshot), tty1
   logs in by itself and the first screen is the lock screen. Type your password.
2. **Find your way.** `SUPER+Return` opens a terminal, `SUPER+A` the launcher,
   and `SUPER+grave` (the key left of 1) every key binding, searchable, read
   live from Hyprland.
3. **Recolour everything.** `SUPER+Shift+T` picks a theme (Catppuccin Mocha,
   Tokyo Night, Nordic Blue), `SUPER+Shift+W` a wallpaper. Terminal, menus,
   borders, GTK, notifications, Spotify and Discord follow; the bar and the
   lock screen keep their Mocha base. How: [docs/THEMING.md](docs/THEMING.md).
4. **Update safely.** Click the bar's update icon (or run `sysup`): it lists
   what is pending and takes a snapshot first when a kernel, driver or
   Hyprland package is in the batch.
5. **Break something on purpose.** When a program crashes, a notification
   offers *Diagnose*: a facts report opens in the AI agent, read-only
   (`SUPER+Shift+Return` opens the agent any time).
6. **See the machine as code.** `chezmoi diff` shows any drift in `$HOME`,
   `~/.local/share/chezmoi/system/apply` any drift in `/etc`, and
   `~/.local/share/chezmoi/scripts/lint` checks the whole repo.

## Map of this repo

```
.
├── home/                  chezmoi source state (.chezmoiroot = home): everything in $HOME
│   ├── .chezmoi.toml.tmpl     the host profile questions
│   ├── .chezmoitemplates/     per-machine fragments (monitors)
│   ├── private_dot_config/    ~/.config: hypr, waybar, rofi, mako, kitty, zsh, matugen, themes, nvim…
│   └── dot_local/             ~/.local: bin (the scripts), lib, share (fonts)
├── system/                /etc files at their real paths, installed by system/apply
│   ├── common/                every machine
│   └── hosts/z16/             the MSI Creator Z16 overlay
├── packages/              one list per profile part, a reason on every line
├── install/               ARCH_INSTALL.md, first-launch.sh (hybrid-GPU udev names)
├── docs/                  CONTRIBUTING (rules for changing this repo), RUNBOOK, ARCHITECTURE,
│                          THEMING, POWER, SECURE-BOOT, hosts/, adr/, reviews/
├── scripts/lint           every check CI runs
├── .claude/CLAUDE.md      imports docs/CONTRIBUTING.md for Claude Code
└── LICENSE, NOTICE        GPL-3.0-or-later; what came from HyDE
```

<details>
<summary><b>⌨️ The keys I use most</b></summary>
<br>

| Keys | Action | Keys | Action |
|---|---|---|---|
| `SUPER+Return` | Terminal | `SUPER+A` | Launcher |
| `SUPER+Shift+Return` | AI agent | `SUPER+Shift+W` | Wallpaper + recolour |
| `SUPER+V` | Clipboard history | `SUPER+Shift+S` | Screenshot of a region |
| `SUPER+L` | Lock | `Ctrl+Alt+Del` | Power menu |
| `SUPER+G` | Game mode | `SUPER+Shift+R` | Record the screen |

</details>

<details>
<summary><b>🧱 The stack</b></summary>
<br>

Hyprland (Lua config) · uwsm · hyprlock · hypridle · hyprsunset · waybar · rofi · mako ·
awww · matugen · kitty · zsh · starship · fastfetch · Thunar · Firefox · chezmoi ·
etckeeper · Timeshift · TLP · sbctl · Claude Code (behind an engine-neutral `ai` wrapper).
Every package and why it's here: [`packages/`](packages/README.md). Every
decision and why: [`docs/adr/`](docs/adr/README.md).

</details>

## Honest notes

**Good at:** rebuilding from one repo with reviewed diffs, a small readable
surface, contrast-safe theming, measured power tuning ([docs/POWER.md](docs/POWER.md)),
cheap recovery ([docs/RUNBOOK.md](docs/RUNBOOK.md#recovery)).

**Limits:**
- **Never rehearsed end to end.** The install has not been run from a blank
  disk in its current order, and only the hybrid Intel + NVIDIA profile runs on
  real hardware; the Intel, AMD and NVIDIA profiles are checked by rendering
  and `pacman -Si` only ([ADR 0024](docs/adr/0024-vm-rehearsal-later.md)).
- **The power numbers are one laptop's.** The 7 W, gpu-off, `pcie_aspm=force` and the TLP settings
  belong to the Z16 overlay; another machine gets none of it.
- **HDR is off on the G5**: the driver sent HDR metadata while Hyprland rendered
  SDR and the screen went pink. Root cause not found.
- **Security trade-offs**, accepted on a single-owner laptop: tty1 autologin with
  hyprlock as the only gate, no disk encryption, Discord's theme imported from
  GitHub on every start ([ADR 0004](docs/adr/0004-no-display-manager.md)).
- **No off-machine backup**: snapshots live on the same disk
  ([ADR 0026](docs/adr/0026-no-off-machine-backup-yet.md)).
- **Hyprland's Lua API is young**, so Hyprland updates get a snapshot and a
  `hyprctl configerrors` check.
- **`$HOME` is clean except for what upstream hard-codes**: Steam's `.steam`,
  `.steampath`, `.steampid`, `.pki` from the old Chromium inside Steam and
  Heroic, and `.dotnet` (the .NET runtime's per-user certificate store, which
  ignores `DOTNET_CLI_HOME`). A fake-HOME wrapper could hide the Steam ones, but
  would move native games' saves.
- **The screenshots above are placeholders** until I capture real ones.

<details>
<summary><b>🗺️ Next</b></summary>
<br>

- [ ] Rebuild test in a VM, then fix whatever the docs got wrong
- [ ] Off-machine backups
- [ ] Real screenshots and GIFs in place of the placeholders above
- [x] CI: shellcheck, Lua and JSON lint on every push (`scripts/lint`)
- [x] `/etc` and power setup in the repo (`system/`)

</details>

<br>

<div align="center">

<sub>Built and maintained by <a href="https://github.com/ahmeddkhatib"><b>Ahmed Khatib</b></a> on <b>Anubis</b> 🐺 ·
look inspired by <a href="https://github.com/HyDE-Project/HyDE">HyDE</a> ·
colours by <a href="https://catppuccin.com">Catppuccin</a> ·
crash-to-AI idea from <a href="https://github.com/basecamp/omarchy">Omarchy</a></sub>

</div>
