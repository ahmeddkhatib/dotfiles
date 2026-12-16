<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: one decision per file, written once, so a choice is never re-argued from
memory or undone by someone who didn't know why it was made.
-->
# Architecture decision records

An ADR records one decision: what forced it, what was chosen, and what that
costs. It never changes after it is accepted. To change a decision, write a new
ADR that supersedes the old one, and set the old one's status to
`superseded by NNNN`.

## Writing one

Copy the template, take the next number, and add a line to the index below in
the same commit. Each claim names a file or a command, like every other doc here.

```markdown
<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records <the decision in one line>.
-->
# NNNN. <Decision as a sentence>

- Status: accepted <date> (<source: DECISIONS item, review id, PLAN answer>)
- Related: <other ADR numbers>

## Context
<What forced a choice. Facts, with their source.>

## Decision
<What was chosen, precisely enough to check.>

## Consequences
<What it costs and what follows from it, good and bad.>

## Evidence
- <files that implement it>
- Check: <a command and its expected output>
```

## Index

| ADR | decision | status |
|---|---|---|
| [0001](0001-chezmoi-manages-home.md) | chezmoi manages the files in $HOME | accepted, as built |
| [0002](0002-chezmoiroot-home.md) | `.chezmoiroot` points chezmoi at `home/` | accepted, 2026-11-30 |
| [0003](0003-hyprland-lua-config.md) | Hyprland is configured in Lua only | accepted, as built |
| [0004](0004-no-display-manager.md) | No display manager: tty1 autologin, hyprlock as the login screen | accepted, as built (trade-offs restated 2026-12-01) |
| [0005](0005-uwsm-from-tty1.md) | uwsm starts Hyprland from the tty1 login shell (`exec`) | accepted, as built |
| [0006](0006-matugen-over-wallbash.md) | matugen, not wallbash, derives the colours | accepted, as built |
| [0007](0007-tlp-over-power-profiles-daemon.md) | TLP, not power-profiles-daemon, tunes power | accepted, as built |
| [0008](0008-tlp-pd-for-the-bar.md) | tlp-pd stays, for the bar's profile switcher | accepted, 2026-11-29 |
| [0009](0009-gpu-off-on-battery-boots.md) | gpu-off: the dGPU leaves the PCI bus on battery boots | accepted, as built |
| [0010](0010-generic-profile-z16-overlay.md) | Machine-generic repo; the Z16 is an opt-in overlay named `z16` | accepted, 2026-11-29 |
| [0011](0011-four-gpu-profiles.md) | Four GPU profiles: intel, amd, nvidia, hybrid-intel-nvidia | accepted, 2026-11-29 |
| [0012](0012-optional-groups.md) | Optional groups: dev and gaming default on, Odoo work off | accepted, 2026-11-29 |
| [0013](0013-etc-layer-in-system.md) | The /etc layer lives in `system/`, installed by `system/apply` | accepted, 2026-11-30 |
| [0014](0014-gpl-3-or-later.md) | GPL-3.0-or-later for the whole repo, with two exceptions | accepted, 2026-11-29 |
| [0015](0015-three-dark-themes.md) | Three dark themes; the bar and lock screen stay Mocha | accepted, 2026-11-29 |
| [0016](0016-spotify-discord-follow-palette.md) | Spotify and Discord take the theme's palette | accepted, 2026-12-01 |
| [0017](0017-wallpapers-from-hyde-themes.md) | Wallpapers are fetched from HyDE's hyde-themes, not shipped | accepted, 2026-12-02 |
| [0018](0018-f9-f11-volume.md) | F9, F10, F11 stay volume keys | accepted, 2026-11-29 |
| [0019](0019-super-r-reload-shift-r-record.md) | SUPER+R reloads Hyprland, SUPER+Shift+R records | accepted, 2026-11-30 |
| [0020](0020-rofi-layouts-9-2-3.md) | Three rofi layouts: 9 (launcher), 2 (windows), 3 (files) | accepted, 2026-11-29 |
| [0021](0021-odoo-dotnet-neovim.md) | The Odoo and .NET Neovim setup is in the repo; Odoo lives in `~/Projects/odoo` | accepted, 2026-11-29 |
| [0022](0022-dotnet-kept.md) | .NET stays, and its environment lines with it | accepted, as built |
| [0023](0023-qt6ct-dropped.md) | qt6ct dropped | accepted, 2026-11-29 |
| [0024](0024-vm-rehearsal-later.md) | VM rehearsal: a checklist now, the run later | superseded by 0032 |
| [0025](0025-screenshots.md) | Screenshots: Ahmed takes them; placeholder names stay | accepted, 2026-11-29 |
| [0026](0026-no-off-machine-backup-yet.md) | Off-machine backup: not now | accepted, 2026-11-30 |
| [0027](0027-wall-set-full-reload.md) | `wall-set` keeps the full `hyprctl reload` | accepted, 2026-11-30 |
| [0028](0028-one-upgrade-path.md) | One upgrade path: `sysupdate` | accepted, 2026-11-30 |
| [0029](0029-why-lines-and-comment-lint.md) | Every file has a Why; comments stay 1 to 3 lines; lint enforces both | accepted, 2026-11-30 |
| [0030](0030-repo-rules-in-docs.md) | The repo rules live in docs/CONTRIBUTING.md; .claude/CLAUDE.md imports them | accepted, 2026-12-07 |
| [0031](0031-pcie-aspm-force-on-z16.md) | The Z16 boots with `pcie_aspm=force`, so the NVMe link reaches L1.2 | accepted, 2026-12-15 |
| [0032](0032-vm-rehearsal-before-merge.md) | The VM rehearsal runs before `restructure` merges, with Secure Boot | accepted, 2026-12-16 |
