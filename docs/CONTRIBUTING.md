<!--
█▀▀ █▀█ █▄░█ ▀█▀ █▀█ █ █▄▄ █░█ ▀█▀ █ █▄░█ █▀▀
█▄▄ █▄█ █░▀█ ░█░ █▀▄ █ █▄█ █▄█ ░█░ █ █░▀█ █▄█

Why: the rules for any AI agent (or person) changing this repo: where each
kind of file goes, how a change is checked, and what is never done. Machine-wide
habits live in ~/.config/agents/AGENTS.md; .claude/CLAUDE.md imports this file.
-->
# Working in this repo

Anubis is an Arch + Hyprland system kept as one chezmoi repo. Read
[README.md](../README.md) for what it is and [ARCHITECTURE.md](ARCHITECTURE.md)
for how it fits together before changing anything.

## Where things go

| path | holds | deployed by |
|---|---|---|
| `home/` | chezmoi source state (`.chezmoiroot` = `home`): everything under `$HOME` | `chezmoi apply` (by Ahmed) |
| `home/.chezmoi.toml.tmpl` | the host profile questions (`hardware`, `gpu`, `cpu`, `laptop`, `dev`, `gaming`, `work_odoo`) | `chezmoi init` |
| `home/.chezmoitemplates/` | per-profile fragments (monitors) | rendered into templates |
| `system/` | `/etc` files at their real paths: `common/`, `hosts/<name>/`; unit states in `units` | `system/apply --install` (by Ahmed, sudo per file) |
| `packages/` | `*.lst`, one package per line with its reason; `packages/lists` picks them per profile | ARCH_INSTALL, `spring-clean` audit |
| `install/` | blank disk to first login (`ARCH_INSTALL.md`), the hybrid-GPU udev script | by hand |
| `docs/` | CONTRIBUTING (this file), RUNBOOK, ARCHITECTURE, THEMING, POWER, SECURE-BOOT, `hosts/`, `adr/`, `reviews/` | read |
| `.claude/CLAUDE.md` | one line importing this file, so Claude Code loads it when it starts in the repo | read by Claude Code |
| `scripts/lint` | every check CI runs | `scripts/lint`, `.github/workflows/lint.yml` |

Machine-specific values go only where the profile already varies: the monitors
fragment, `uwsm/env*.tmpl`, waybar's templates, `home/.chezmoiignore`,
`system/hosts/<name>/`, `packages/hw/`. Everything else stays host-agnostic.

## How a change is made

1. One concern per change and per commit: `<area>: <what> (<id>)`, body = why
   + how it was verified. Work on a branch; Ahmed merges.
2. Never invent a config key, flag or package name. Check it where it is
   installed: `/usr/share/hypr/stubs/hl.meta.lua` (Hyprland Lua), `man` or
   `--help`, `pacman -Si` / `-Ql`, `chezmoi help <cmd>`. Say what you checked.
3. Every file starts with a small banner and a `Why:` line in its first 20
   lines; comments are 1 to 3 lines and true. Generated files (matugen outputs)
   are never edited: change `home/private_dot_config/matugen/templates/`.
4. Check before handing over:
   - `scripts/lint` ends with `lint: ok`;
   - home files: `chezmoi diff` shows exactly the intended change;
   - Hyprland: `hyprctl reload && hyprctl configerrors` prints nothing (Ahmed runs it after apply);
   - user units: `systemctl --user --failed` lists 0 units;
   - `/etc`: `system/apply` (dry run) shows the intended diff.
5. Docs: every claim names a file or a command; every command has a check and
   an undo. A decision gets an ADR in `docs/adr/` (template in its README); a
   review finding's status is updated in `docs/reviews/2026-11-22-review.md` in
   the commit that resolves it.
6. Packages: official repos over the AUR; an AUR line says why no official
   package fits; never list a hard dependency of a listed package (`packages/README.md`).

## Never

- `sudo`, `chezmoi apply` or `system/apply --install` on Ahmed's behalf: print
  the command and its check, and wait for the result.
- Read or print secrets: `~/.ssh`, keys and tokens, `~/.config/claude`, core
  dumps, NetworkManager connections, sudoers, shadow.
- Run an agent with its permission checks skipped.
- Rewrite pushed history or commit to `main`.
- Add a file to `$HOME`'s root (XDG only; the accepted exceptions are in README, Honest notes).
