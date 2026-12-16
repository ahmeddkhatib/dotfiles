<!--
█▀█ █░█ █▄░█ █▄▄ █▀█ █▀█ █▄▀
█▀▄ █▄█ █░▀█ █▄█ █▄█ █▄█ █░█

Why: the pilot for a running Anubis machine. Read it in order on a fresh
install, then return to a section when you operate it or when something breaks.
Every step has a check and an undo.
-->
# Runbook

**On a fresh machine, start with the checklist below; after that, look up the
section you need.** ARCH_INSTALL ends at a working desktop; this page finishes
the machine, runs it, and gets it back when it breaks. The last chapter,
[Recovery](#recovery), puts the escape first in every entry.

Each entry gives the why, the commands, a **check** with its expected output,
and an **undo**. `/etc` files come from [`system/`](../system/README.md) through
`system/apply`, never by hand. After any `/etc` change, record it:
`sudo etckeeper commit "<what>"`. Take a Timeshift snapshot before anything
risky: `sudo timeshift --create --comments "<what>"`.

## Fresh machine, in order

After [install/ARCH_INSTALL.md](../install/ARCH_INSTALL.md) ends with Hyprland running (to rehearse the whole path first: [Appendix: VM rehearsal](#appendix-vm-rehearsal-qemu--ovmf-hardwaregeneric)):

1. **Nothing failed.** `systemctl --failed; systemctl --user --failed` lists 0
   units, and `hyprctl configerrors` prints nothing.
2. **`/etc` matches the repo.** `~/.local/share/chezmoi/system/apply` ends with
   `… identical, 0 differ` (files and unit states; [Boot](#boot)).
3. **Dotfiles match.** `chezmoi diff` prints nothing.
4. **A theme is set.** `theme-get` prints a theme id and the wallpaper shows
   ([Theming](#theming)).
5. **GRUB looks right** (theme and font): [GRUB](#grub-theme-and-font).
6. **Laptop:** TLP runs ([Power](#power)). **Hybrid GPU:** the card links exist ([GPU and monitors](#gpu-and-monitors)).
7. **Apps:** the one-time Spotify, Discord, Steam and Heroic setup ([Apps](#apps)); Odoo machines also [odoo-ls](#odoo-ls).
8. **AI agent:** [install and log in](#ai-agent-cli).
9. **Secure Boot** (optional): [SECURE-BOOT.md](SECURE-BOOT.md).
10. **Snapshot the finished machine:** `sudo timeshift --create --comments "fresh machine done"`.
    Check: `sudo timeshift --list` shows it.

## Boot

What happens from power-on to the login, and why: [ARCHITECTURE.md](ARCHITECTURE.md#1-disk-and-boot).
The GRUB settings (2 s timeout, kernel line, theme path, no BOOTNEXT entries)
are drop-ins in `system/common/etc/default/grub.d/10-anubis.cfg` and, on the
Z16, `system/hosts/z16/etc/default/grub.d/50-z16.cfg` (2560x1600). The stock
`/etc/default/grub` stays untouched.

### GRUB theme and font

Why: a dark Mocha boot menu that matches the desktop. GRUB is never recoloured
from the wallpaper. The theme files are copied by hand (no package), so a
reinstall needs this again. Source: github.com/catppuccin/grub.

1. Install the Mocha flavour (clone to /tmp, nothing in `$HOME`):

   ```sh
   git clone --depth 1 https://github.com/catppuccin/grub.git /tmp/catppuccin-grub
   sudo cp -r /tmp/catppuccin-grub/src/catppuccin-mocha-grub-theme /usr/share/grub/themes/
   rm -rf /tmp/catppuccin-grub
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

   `10-anubis.cfg` already sets `GRUB_THEME` to this path; until the files
   exist, `grub-mkconfig` skips the theme (`/etc/grub.d/00_header` checks the file).
   Check: `grub-mkconfig` prints `Found theme: …catppuccin-mocha…`; on reboot
   the menu is dark with a mauve selection, the snapshot submenu too.

2. A larger menu font. The stock Unifont 16 is small at 2560x1600. No new
   package: `grub-mkfont` ships with grub, and the source is the JetBrains Mono
   Nerd Font already installed. Only the glyphs a menu needs are converted, so
   the file stays small, and the theme's stock `font.pf2` (full Unifont, read
   every boot) is removed. The layout is scaled 1.25× to fit; icons stay at 32 px.

   ```sh
   T=/usr/share/grub/themes/catppuccin-mocha-grub-theme
   src=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Regular')
   sudo grub-mkfont -s 20 -r 0x20-0x7e,0xa0-0x17f,0x2500-0x259f -o "$T/jbmono-20.pf2" "$src"
   name=$(grep -a -o 'JetBrains[^[:cntrl:]]*20' "$T/jbmono-20.pf2" | head -n1); echo "font name: $name"
   # Runs only if a name was found (an empty name would blank the theme's fonts).
   [ -n "$name" ] && sudo sed -i \
     -e "s/Unifont Regular 16/$name/g" \
     -e 's/left = 50%-240/left = 50%-300/; s/width = 480/width = 600/' \
     -e 's/item_height = 36/item_height = 45/; s/item_padding = 5/item_padding = 6/' \
     -e 's/item_spacing = 10/item_spacing = 12/; s/item_icon_space = 20/item_icon_space = 25/' \
     -e "s/  align = \"center\"/  align = \"center\"\n  font = \"$name\"/" \
     "$T/theme.txt" \
   && sudo rm "$T/font.pf2" \
   && sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

   Check: `font name:` prints `JetBrainsMono NF Regular 20`;
   `sudo grep loadfont /boot/grub/grub.cfg` lists `jbmono-20.pf2` and no `font.pf2`.
   (On the Z16 the installed `theme.txt` differs from upstream in exactly these lines.)

Undo: `sudo rm -r /usr/share/grub/themes/catppuccin-mocha-grub-theme && sudo grub-mkconfig -o /boot/grub/grub.cfg`
(the menu falls back to GRUB's plain look; the drop-in can stay).

### Watchdogs off

Why: two unrelated "watchdogs", neither useful on an attended machine.
The Intel TCO hardware timer (`iTCO_wdt`) resets a hung server; systemd arms
it during reboot and the kernel prints "watchdog did not stop!" at shutdown.
The kernel soft-lockup watchdog keeps checking for stuck CPUs. Both off is the
Arch wiki's advice for desktops and laptops.

Done by two `system/common` files, installed with `system/apply`:
- `modprobe.d/nowatchdog.conf` blacklists `iTCO_wdt` and `iTCO_vendor_support`;
- `default/grub.d/10-anubis.cfg` adds `nowatchdog` to the kernel line.

`nowatchdog` alone also turns off the NMI watchdog, so the old
`nmi_watchdog=0` is not on the line (review D56).
Check after a reboot: `lsmod | grep -ci tco` prints 0;
`cat /proc/sys/kernel/watchdog /proc/sys/kernel/nmi_watchdog` prints 0 and 0.
Undo: remove the two lines from the repo files, `system/apply --install`, `sudo mkinitcpio -P`, `sudo grub-mkconfig -o /boot/grub/grub.cfg`.

## Login

Why tty1 autologin with hyprlock as the login screen, and the trade-offs
(the desktop exists a moment before the lock draws; no disk encryption):
[ADR 0004](adr/0004-no-display-manager.md).

- The autologin drop-in is `system/common/etc/systemd/system/getty@tty1.service.d/autologin.conf`;
  `system/apply` fills in your user name (`@USER@`).
- `~/.config/zsh/.zprofile` `exec`s `uwsm start` on tty1 only; the other ttys
  still ask for a password.
- `~/.config/hypr/modules/autostart.lua` runs hyprlock before anything else.

Check: `systemctl cat getty@tty1 | grep autologin` shows your user; a reboot
ends on the lock screen without a user-name prompt.

**If Hyprland can't start, tty1 loops** (the shell exits, getty logs in again).
The escape is tty2: [Recovery](#hyprland-wont-start-login-loop).

Undo: `sudo rm -r /etc/systemd/system/getty@tty1.service.d && sudo systemctl daemon-reload`
(tty1 then asks for a password; after login, `.zprofile` still starts Hyprland).

## Power

Numbers, files and what failed: [POWER.md](POWER.md). On laptops
(`laptop = true`), `packages/hw/laptop.lst` installs TLP and tlp-pd; enable them once:

```sh
sudo systemctl enable --now tlp.service tlp-pd.service
```

Check: `tlp-stat -s` shows `tlp = enabled` and `tlp-pd = enabled, running`; `tlpctl get` prints a profile.
Undo: `sudo systemctl disable --now tlp.service tlp-pd.service`.

On the Z16 the overlay adds the TLP drop-in, `gpu-off.service`, the brightness
cap and the rfkill masks TLP asks for (`system/apply` lists the `systemctl`
lines for the units). Measure watts with the loop in
[POWER.md](POWER.md#measurements), on battery only.

Low battery: `battery-notify` warns at 20, 10 and 5 %; UPower powers off at 2 %.

## GPU and monitors

**Hybrid Intel + NVIDIA** (`gpu = hybrid-intel-nvidia`): the card numbers swap
between boots, so `install/first-launch.sh` writes a udev rule
(`/etc/udev/rules.d/10-gpu-names.rules`, generated from the PCI addresses, so
not in `system/`) with fixed names. `env-hyprland` lists them in `AQ_DRM_DEVICES`.

```sh
~/.local/share/chezmoi/install/first-launch.sh
```

Check: `ls -l /dev/dri` shows `intel-igpu` and `intel-igpu-render`, plus
`nvidia-dgpu` and `nvidia-dgpu-render` after an AC boot; the script prints `OK:`
per link. Undo: `sudo rm /etc/udev/rules.d/10-gpu-names.rules && sudo udevadm control --reload`
(it keeps a previous rule as `.bak`). Without the card links Hyprland does not start.

**Single GPU**: nothing to do; Hyprland picks the card.

**Monitors**: `home/private_dot_config/hypr/modules/monitors.lua.tmpl` renders
`home/.chezmoitemplates/hypr/monitors-<hardware>.lua`. `generic` uses each
output's preferred mode, auto position and auto scale. The Z16's file and the
G5 pink-screen fix: [hosts/z16.md](hosts/z16.md#monitors).
To give your own machine fixed modes, add an overlay:
1. add its name to the `hardware` choices in `home/.chezmoi.toml.tmpl`;
2. copy `monitors-generic.lua` to `monitors-<name>.lua` and set modes taken
   from `hyprctl monitors all` (`availableModes`; a mode not listed is rejected);
3. `chezmoi init --prompt`, pick the name, `chezmoi diff`, `chezmoi apply`.

Check: `hyprctl reload && hyprctl configerrors` prints nothing and
`hyprctl monitors` shows the modes. Undo: `chezmoi init --prompt`, pick `generic`, apply.

## Theming

How it works and how to add a theme: [THEMING.md](THEMING.md). Day to day:
`SUPER+Shift+T` picks a theme, `SUPER+Shift+W` a wallpaper in it.
Wallpapers live in `~/Pictures/Wallpapers/<theme id>/` (where they come from:
install/ARCH_INSTALL.md, Phase 7).

## Apps

### Spotify (Spicetify) and Discord (Vesktop)

Why native, not Flatpak: no second runtime or update channel, and both theming
tools patch the app's own files. Both take the active theme's palette, the
same colours kitty uses ([ADR 0016](adr/0016-spotify-discord-follow-palette.md)).
The one-time setup is manual.

Spotify: spotify-launcher keeps Spotify in `~/.local/share/spotify-launcher`,
user-writable, so Spicetify needs no sudo and no `chmod` on `/opt`.

```sh
paru -S --needed spotify-launcher spicetify-cli
spotify-launcher            # first run installs Spotify; log in, then quit
spicetify                   # first run creates ~/.config/spicetify/config-xpui.ini
spicetify config spotify_path "$HOME/.local/share/spotify-launcher/install/usr/share/spotify"
spicetify config prefs_path "$HOME/.config/spotify/prefs"
git clone --depth 1 https://github.com/catppuccin/spicetify.git /tmp/cat-spice
mkdir -p ~/.config/spicetify/Themes && cp -r /tmp/cat-spice/catppuccin ~/.config/spicetify/Themes/ && rm -rf /tmp/cat-spice
mkdir -p ~/.config/spicetify/Extensions
curl -fsSL https://raw.githubusercontent.com/rxri/spicetify-extensions/main/adblock/adblock.js -o ~/.config/spicetify/Extensions/adblock.js
spicetify config extensions adblock.js
spicetify config current_theme anubis color_scheme palette
spicetify config inject_css 1 inject_theme_js 1 replace_colors 1 overwrite_assets 1
spicetify backup apply
```

The `anubis` theme links to Catppuccin's layout (so `Themes/catppuccin` must
stay) and takes its colours from a `color.ini` matugen writes: run one
`wall-set` (pick a wallpaper) after `chezmoi apply`. Adblock is the adblockify
extension (rxri/spicetify-extensions, MIT); it survives theme switches.
`~/.config/spotify-launcher.conf` (tracked) opens Spotify's DevTools port on
localhost, which lets `wall-set` recolour a running Spotify.
Check: Spotify opens in the active theme's colours; `spicetify config current_theme` prints `anubis`.
After Spotify updates itself the theme is gone until `spicetify backup apply`.
Undo: `spicetify restore`.

Discord: Vesktop has Vencord built in, so Discord updates never undo it.

```sh
paru -S --needed vesktop-bin
```

Then in Vesktop: Settings → Vencord → Themes → tick "Enable Custom CSS".
`~/.config/vesktop/settings/quickCss.css` is rendered by matugen
(`matugen/templates/vesktop-quickcss.css`): it imports Midnight
(refact0r/midnight-discord, MIT) and sets its colour variables. Edit the
template, not Vesktop's editor.
Check: Discord shows the theme's colours after a `wall-set`. Undo: untick "Enable Custom CSS".

Spicetify and Vencord modify the official clients, which their terms forbid;
cosmetic mods are rarely acted on.

### Gaming: Steam, Heroic and the game launcher

Why: one picker (`SUPER+Shift+G`, `gamelauncher`) for Steam games in every
library, Heroic's installed games and portable games in `/games`, as a cover
grid. Code: `~/.local/bin/gamelauncher` and `~/.local/lib/gamelauncher/`
(standard library only). Packages: `packages/gaming.lst` plus the 32-bit
drivers in `packages/hw/<gpu>.gaming.lst`; `[multilib]` is in
`system/common/etc/pacman.conf`.

1. Steam: Settings → Storage → add `/games/SteamLibrary`.
2. Heroic: log in to the stores; Settings → General: install path
   `/games/Heroic`, Wine prefixes `/games/Heroic/Prefixes` (the `/games`
   scanner skips both, so games are not listed twice). Theme: Custom Themes
   Path `~/.config/heroic/themes`, Theme `matugen`. Or, with Heroic closed:

   ```sh
   h=~/.config/heroic
   jq --arg p "$h/themes" '.defaultSettings.customThemesPath = $p' $h/config.json > $h/c.tmp && mv $h/c.tmp $h/config.json
   jq '.theme = "matugen.css"' $h/store/config.json > $h/s.tmp && mv $h/s.tmp $h/store/config.json
   ```

3. Frame image (optional; GPL-3.0, from HyDE, so not committed). Without it the
   picker is a plain glass panel:

   ```sh
   curl -fsSL --create-dirs -o ~/.local/share/gamelauncher/steamdeck_holographic.png \
     https://raw.githubusercontent.com/HyDE-Project/HyDE/master/Configs/.local/share/hyde/rofi/assets/steamdeck_holographic.png
   ```

4. Portable games: one folder each under `/games`. A `run_game.sh` or `start.sh`
   at the top, or an executable in `bin/`, is found by itself; anything else
   gets a `.gamelauncher.json` in its folder, for example
   `{ "name": "SuperTuxKart", "exec": "bin/supertuxkart", "icon": "data/stk_256.png" }`,
   `{ "run": "WINEPREFIX=/games/Prefixes/foo wine Foo.exe" }` or `{ "skip": true }`.

Check: `gamelauncher --list` prints one line per game with its backend and
launch target (`icon=no`: open the game's page once in Steam or Heroic).
Each backend runs alone for debugging: `python3 ~/.local/lib/gamelauncher/heroic.py`.

### Fonts

Why: `~/.config/fontconfig/conf.d/60-arabic-naskh.conf` makes Noto Naskh Arabic
the Arabic font everywhere, including Electron apps whose pages say `lang=en`
(IPTVnator). Part of it is a scan rule that fontconfig stores in its cache, so
rebuild the cache after the file changes and after a noto-fonts update.

```sh
fc-cache -f
```

Check: `fc-match 'sans-serif:charset=0627:lang=en'` prints Noto Naskh Arabic;
`fc-match 'sans-serif:lang=en'` still prints Noto Sans. Restart the app
(Electron reads fontconfig at start). Undo: none needed (a cache rebuild).

### odoo-ls

Why: on Odoo machines (`work_odoo = true`), Neovim's Odoo language server.
It is not packaged: the release binary lives under `~/.local/share/odoo-ls/<version>/`,
with a link in `~/.local/bin`. The workflow (clients, databases, `onv`) is in
`~/.config/odoo/README.md`.

1. From github.com/odoo/odoo-ls/releases, download the Linux x86_64 archive
   and `typeshed.zip` of the version the plugin expects (`:checkhealth odoo_ls`
   names it).
2. Install side by side, so an upgrade is a new folder and a new link:

   ```sh
   v=<version>
   mkdir -p ~/.local/share/odoo-ls/$v
   # extract the archive so odoo_ls_server lands in ~/.local/share/odoo-ls/$v/
   # extract typeshed.zip into ~/.local/share/odoo-ls/$v/typeshed/ (the server looks next to its binary)
   ln -sfn ~/.local/share/odoo-ls/$v/odoo_ls_server ~/.local/bin/odoo_ls_server
   ```

Check: `odoo_ls_server --version` prints the version; in Neovim,
`:checkhealth odoo_ls` has no errors. Undo: point the link back at the previous
folder, or `rm ~/.local/bin/odoo_ls_server`.
(The archive's exact file name is not recorded here; check the release page.)

## AI agent CLI

Why: the agent behind `ai` (`SUPER+Shift+Return`, `ask`, crash diagnosis).
Claude Code's native installer, not pacman: the vendor's recommended method,
no Node.js, self-updating. Launcher `~/.local/bin/claude`, versions in
`~/.local/share/claude`. Settings, login and history go to `~/.config/claude`
because `CLAUDE_CONFIG_DIR` is set in `~/.config/uwsm/env`; set before the first
run, or it creates `~/.claude` and `~/.claude.json`. None of that state is in
the dotfiles (`.chezmoiignore`).

`uwsm/env` is read at login, so after the first `chezmoi apply` **log out and
back in** (a new terminal is not enough; the `ai` wrapper sets the variable
itself, a bare `claude` in a tty does not). Then run these one at a time; don't
paste the block (a login prompt swallows the rest):

```sh
echo "$CLAUDE_CONFIG_DIR"                # /home/<you>/.config/claude
curl -fsSL https://claude.ai/install.sh | bash
claude --version                         # "<version> (Claude Code)"
ai                                       # first run: log in through the browser
ls -A ~ | grep -i claude                 # nothing: no ~/.claude, no ~/.claude.json
```

Account sync is off: `settings.json` is seeded once (a `create_` file) with
`disableClaudeAiConnectors`, `syncClaudeAiPlugins=false` and
`syncClaudeAiSkills=false`, so logging in does not import the account's
connectors, plugins and skills. Turn one on in `~/.config/claude/settings.json`
when you want it.

Safety: never start it with permissions skipped. System changes: plan mode
first, a Timeshift snapshot, then review `chezmoi diff` or `sudo etckeeper vcs diff`.
Undo: `rm ~/.local/bin/claude; rm -rf ~/.local/share/claude ~/.config/claude`
(the last deletes login and history; the tracked links come back on apply).

Engine switch: `~/.config/ai/agent` plus a branch in `~/.local/bin/ai`; the
whole procedure is below.

### Another engine, step by step (worked example: Codex)

Why: `ai` is the only file that knows the engine, so the keybind, `ask`, `diag`
and `tutor` stay as they are. Adding an engine touches five things: the package,
its config folder under XDG, links to the shared instructions and skills in
`~/.config/agents/`, the repo rules, and one branch in `ai`. Codex (OpenAI's
CLI, `openai-codex` in extra) is the example.

**Status: not run on this machine.** The Codex facts below come from its docs
and source as read on 2026-12-16 (extra had 0.177.4). Check every flag with
`codex --help` and `codex <command> --help` before you rely on it; they change
between releases.

1. **Install it.** It is in the official repos, so it goes through pacman and a
   list (Claude Code is the exception: native installer, above). Add
   `openai-codex                # second engine behind ai (RUNBOOK, AI agent CLI)`
   to `packages/dev.lst`, then:
   ```sh
   sudo timeshift --create --comments "install openai-codex"
   sudo pacman -S openai-codex
   ```
   Check: `codex --version` prints a version. `codex doctor` checks install,
   config and login. Undo: `sudo pacman -Rns openai-codex` and drop the line.

2. **Keep its state out of `$HOME`'s root.** Codex writes to `~/.codex` unless
   `CODEX_HOME` is set. It also refuses to start when `CODEX_HOME` points at a
   folder that doesn't exist. Add this under the Claude lines in
   `home/private_dot_config/uwsm/env.tmpl`:
   ```sh
   # Codex: config, login and sessions in ~/.config/codex, not ~/.codex. Set before the first run.
   export CODEX_HOME="$XDG_CONFIG_HOME/codex"
   ```
   The folder is created by step 3's link. `chezmoi apply`, then **log out and
   back in** (uwsm reads `env` at login). Check: `echo "$CODEX_HOME"` prints
   `/home/<you>/.config/codex`. Undo: delete the two lines, apply, re-login.

3. **Same machine-wide instructions.** Codex reads `$CODEX_HOME/AGENTS.md` in
   every session. Point it at the shared file, as Claude's `CLAUDE.md` does:
   ```sh
   printf '../agents/AGENTS.md' > home/private_dot_config/codex/symlink_AGENTS.md
   ```
   In `home/.chezmoiignore`, next to the `.config/claude` lines, add
   `.config/codex/*` and `!.config/codex/AGENTS.md`, so login and history are
   never picked up by `chezmoi add`. The Codex folder holds a login token, so
   add `~/.config/codex` to the never-read list in
   `home/private_dot_config/agents/AGENTS.md` (Safety) and in
   [CONTRIBUTING](CONTRIBUTING.md) (Never).
   Check: `chezmoi diff` shows the new link and the edited lines only; after
   apply, `readlink ~/.config/codex/AGENTS.md` prints `../agents/AGENTS.md`.
   Undo: `git rm` the link, revert the lines, `rm ~/.config/codex/AGENTS.md`.

4. **Skills.** `diag` asks the agent to follow the *diagnose* skill, and `tutor`
   relies on *socratic-tutor*, so an engine without them gives worse answers.
   Codex reads the same `SKILL.md` format (`name` and `description` front
   matter) and follows symlinked skill folders. It reads personal skills from
   `~/.agents/skills`, though, and that is a new folder in `$HOME`'s root. Pick
   one:
   - Preferred: Codex's config reference also lists `skills.config` entries
     with a `path` to a `SKILL.md`. Point them at
     `~/.config/agents/skills/<name>/SKILL.md` in `$CODEX_HOME/config.toml`.
     The exact table shape is not verified here: copy it from the reference
     for your version.
   - Otherwise accept `~/.agents` as a known exception: add
     `home/dot_agents/symlink_skills` containing `.config/agents/skills`, and
     list `~/.agents` with the other exceptions (README, Honest notes; the
     XDG line in `agents/AGENTS.md`).

   Check: a Codex session asked "which skills do you have?" names diagnose,
   rice and socratic-tutor. Undo: remove the entries
   or the link.

5. **The repo rules.** Codex reads `AGENTS.md` files from the git root down to
   the folder it starts in, and nothing under `.claude/`. That means it never
   sees [CONTRIBUTING](CONTRIBUTING.md). [ADR 0030](adr/0030-repo-rules-in-docs.md)
   already plans for this: add a root link when another engine is adopted.
   ```sh
   ln -s docs/CONTRIBUTING.md AGENTS.md
   ```
   `scripts/lint` follows the link and checks CONTRIBUTING's relative links
   from the root, where `../README.md` doesn't exist. Make its link loop skip
   symlinks (`[[ -L $f ]] && continue`), because the target is checked under
   its own path. Add the file to the README map and the table in
   CONTRIBUTING, and amend ADR 0030. The tutor folder needs the same kind of
   link:
   `printf 'CLAUDE.md' > home/dot_local/share/tutor/symlink_AGENTS.md`.
   Its `.claude/settings.json` has no Codex equivalent.
   Check: `scripts/lint` ends with `lint: ok`; a Codex session at the repo
   root, asked for the first heading of its project instructions, answers
   "Working in this repo". Undo: `git rm AGENTS.md` and revert the lint line.

6. **The adapter.** Add a branch to `home/dot_local/bin/executable_ai`, before
   the `*)` case:
   ```bash
       codex)
           # State in ~/.config/codex, not ~/.codex (uwsm/env also sets it, for a
           # bare `codex`); Codex refuses a CODEX_HOME that doesn't exist.
           export CODEX_HOME="${CODEX_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/codex}"
           mkdir -p "$CODEX_HOME"
           command -v codex >/dev/null ||
               { echo "ai: 'codex' is not installed (RUNBOOK.md: AI agent CLI)" >&2; exit 127; }
           case "$mode" in
               chat)     exec codex "$@" ;;
               plan)     exec codex --sandbox read-only --ask-for-approval on-request "$@" ;;
               print)    exec codex exec "$@" ;;
               continue) exec codex resume --last "$@" ;;
           esac ;;
   ```
   How the four modes map, and where they differ from Claude's:

   | `ai` | Claude Code | Codex | difference |
   |---|---|---|---|
   | (none) | `claude` | `codex` | none: an optional first prompt in both |
   | `-r` | `--permission-mode plan` | `--sandbox read-only --ask-for-approval on-request` | Codex has no plan mode. The sandbox blocks writes, and any step outside it asks first: say no to keep the diagnosis read-only |
   | `-p` | `-p` | `exec` | the answer goes to stdout and progress to stderr; piped stdin plus a prompt is appended as a `<stdin>` block, so `ask` works unchanged |
   | `-c` | `--continue` | `resume --last` | both pick the latest session in the current folder (`resume --all` lifts that) |

   Never add `--dangerously-bypass-approvals-and-sandbox` (alias `--yolo`):
   it is Codex's version of skipping permissions.
   Check: `scripts/lint` (shellcheck) ends with `lint: ok`. Undo: delete the
   branch.

7. **Switch and log in.** Change the last line of
   `home/private_dot_config/ai/agent` from `claude` to `codex`, then
   `chezmoi diff` and `chezmoi apply`. Run these one at a time (a login prompt
   swallows the rest):
   ```sh
   codex login            # browser sign-in; on a tty or over SSH: codex login --device-auth
   codex login status     # exit status 0 = logged in
   ai -p "reply with the word ok"
   ls -A ~ | grep -iE 'codex|agents'   # nothing, unless you chose ~/.agents in step 4
   ```
   Then `SUPER+Shift+Return` opens Codex in the dotfiles folder, and
   `diag errors` opens it read-only on a fresh report. To keep the login in
   the system keyring instead of a file, set `cli_auth_credentials_store` in
   `config.toml` (`file`, `keyring`, `auto` or `ephemeral`).
   Undo (back to Claude, one word): write `claude` back into `ai/agent` and
   apply. To remove Codex completely: `codex logout`, `rm -rf ~/.config/codex`
   (this deletes login and history), then step 1's undo.

8. **Record it.** Write an ADR for the switch (why this engine), update
   README's "Claude Code (behind an engine-neutral `ai` wrapper)" line, and
   remove the *not run* status above once every check has passed.

## Secure Boot

Setup, upkeep and recovery: [SECURE-BOOT.md](SECURE-BOOT.md). The one rule to
remember: after any manual `grub-install`, run `sudo sbctl sign-all` and
`sudo sbctl verify` before rebooting.

## Maintenance

### Upgrades

**`sysupdate` is the normal way** (the bar's update icon, or `sysup` in a
terminal): it lists what is pending and snapshots first only when the batch
holds a kernel, firmware, NVIDIA, systemd, mesa or Hyprland-stack package
([ADR 0028](adr/0028-one-upgrade-path.md)). After a Hyprland update:
`hyprctl reload && hyprctl configerrors` (expect nothing), then log out and in.
Check: `systemctl --failed` lists 0 units.
Undo: boot the snapshot it took ([Recovery](#restore-a-timeshift-snapshot-from-grub)).

Monthly: `spring-clean --upgrade` (snapshot, `paru -Syu`, pacdiff on the
terminal, then the clean-up and the package audit below). Its log is in
`~/.local/state/spring-clean/`.

Snapshots made on demand are never pruned by Timeshift: `sudo timeshift --list`,
then `sudo timeshift --delete --snapshot '<name>'`.

### Package audit

Why: the lists in `packages/` should match what is installed on purpose, so a
rebuild installs exactly this system. Run it after adding or removing software.
`spring-clean` runs it (section 7) along with cache, journal, coredump and Trash
clean-up, asking before each destructive step. By hand:

```sh
L=~/.local/share/chezmoi/packages
comm -3 <($L/lists | xargs awk '!/^[[:space:]]*#/ && NF {print $1}' | sort -u) <(pacman -Qqe | sort)
echo "orphans:"; pacman -Qqdt
```

Check: both columns empty (left: listed, not installed explicitly; right:
installed, not listed). Anything on the right gets a line or gets removed; the
dependencies left out on purpose are in [packages/README.md](../packages/README.md).

Files no package owns: `sudo pacreport --unowned-files`. Expected and fine:
generated caches (`*.cache`, `modules.*`, `hwdb.bin`, `locale-archive`),
`/etc/fonts/conf.d` links, systemd `*.wants/` links, NetworkManager and upower
state, etckeeper's `/etc/.git`, and this machine's own `/etc` files. Look closer
at anything in `/usr/lib` or `/var/lib/<app>` whose app is gone. pacreport's
"Unneeded Packages Installed Explicitly" are leaf packages, not a removal list.

Package cache (pacman-contrib):

```sh
sudo paccache -rk2              # keep the last 2 versions of each package
sudo paccache -ruk0             # drop cached packages that are no longer installed
```

### Dotfiles

Edit in `~/.local/share/chezmoi/home/`, never the deployed file. Then
`chezmoi diff` (read every line), `chezmoi apply`, and `dots` to check: it
refuses to commit while home and repo disagree; `dots "message"` commits and pushes.
Before a commit: `~/.local/share/chezmoi/scripts/lint` ends with `lint: ok`.

Health check: `TMPDIR="${XDG_CACHE_HOME:-$HOME/.cache}" chezmoi doctor`. Plain
`chezmoi doctor` reports a `hardlink` **error** only because `/tmp` is tmpfs and the
source is on Btrfs (a hardlink can't cross filesystems). With TMPDIR on the same
filesystem it passes. Check: no `error` line. A `version` warning stays (cause not traced).

### /etc

`system/apply` (dry run) shows any drift between `/etc` and `system/`;
`system/apply --install` asks y/N per file and prints the follow-up commands it
needs (it never runs them). After installing, `sudo etckeeper commit "<what>"`.
Check: `system/apply` ends with `0 differ`. Undo: [Recovery](#undo-an-etc-change).

## Recovery

### First: get a shell on tty2

**Ctrl+Alt+F2**, log in with your password. tty1 belongs to the session (and
its autologin); tty2 to tty6 are plain logins. Back to the session: **Ctrl+Alt+F1**.

### Hyprland won't start (login loop)

**Escape:** on tty2, stop the loop until the next boot:
`sudo systemctl stop getty@tty1.service`. If you can't reach tty2 at all, boot
with the loop off: at the GRUB menu press `e`, add `systemd.mask=getty@tty1.service`
to the `linux` line, Ctrl+X, then log in on tty2.
(Not tested: whether a failing Hyprland keeps pulling the screen back to tty1.)

Then find the cause:
- `journalctl --user -b -u wayland-wm@hyprland.desktop.service | tail -50`
- the last log: `ls -t $XDG_RUNTIME_DIR/hypr/*/hyprland.log | head -1` (from a
  previous attempt in this boot)
- hybrid GPU: `ls -l /dev/dri`. A missing `intel-igpu` means the udev rule is
  gone: re-run `install/first-launch.sh`.
- a bad config change: undo it ([chezmoi](#undo-a-dotfile-change-chezmoi)),
  or a bad update: [boot a snapshot](#restore-a-timeshift-snapshot-from-grub).

Back to normal: `sudo systemctl start getty@tty1.service` (or reboot).

### The lock screen died

hyprlock shows a red "lockscreen died" screen.
**Escape:** Ctrl+Alt+F3, log in, then
`hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'`,
Ctrl+Alt+F1, unlock as usual. (Also in the header of `~/.config/hypr/hyprlock.conf`.)
Then look at why: `journalctl --user -b | grep -i hyprlock | tail`.

### Boot hangs on battery (Z16, gpu-off)

**Escape:** plug in the charger and reboot: `gpu-off.service` only runs on
battery. Or, at the GRUB menu, `e`, add `systemd.mask=gpu-off.service` to the
`linux` line, Ctrl+X.
Then: `journalctl -b -1 -u gpu-off.service` shows what it did. To keep it off
until fixed: `sudo systemctl disable gpu-off.service`. Background: [POWER.md](POWER.md#gpu-off-how-the-dgpu-is-removed-without-hanging-the-boot).

### Freezes or NVMe errors (Z16, pcie_aspm=force)

The Z16 boots with `pcie_aspm=force` ([ADR 0031](adr/0031-pcie-aspm-force-on-z16.md)).
If the machine freezes, or `journalctl -k -b -1 | grep -iE 'nvme|aer'` shows
timeouts or errors from the last boot, rule it out first.
**Escape:** at the GRUB menu, `e`, delete `pcie_aspm=force` from the `linux`
line, Ctrl+X. That boot keeps the firmware's ASPM settings.
To keep it off: delete the `pcie_aspm=force` line from
`/etc/default/grub.d/50-z16.cfg` (and from the repo copy in
`system/hosts/z16/`), then `sudo grub-mkconfig -o /boot/grub/grub.cfg`.
Check: `grep -c pcie_aspm=force /proc/cmdline` prints `0` after a reboot.

### Restore a Timeshift snapshot from GRUB

**Escape:** at the GRUB menu open **Arch Linux snapshots**, pick a snapshot from
before the problem, boot it. It runs read-only with a temporary overlay: good
for checking, not for working. With Secure Boot on, snapshots holding an
unsigned kernel won't boot ([SECURE-BOOT.md](SECURE-BOOT.md#recovery-first)).

To make it permanent, from that boot (or any working one):

```sh
sudo timeshift --list
sudo timeshift --restore --snapshot '<name>' --skip-grub
```

`--skip-grub` keeps the installed (signed) GRUB; a reinstalled one would be
unsigned and Secure Boot would refuse it. Reboot when it finishes.
Check: `sudo sbctl verify` all ✓ (with Secure Boot), and the problem is gone.
Undo: restore a newer snapshot the same way. (Whether Timeshift keeps the replaced state as a snapshot of its own was not checked: look at `sudo timeshift --list` before relying on it.)

### Secure Boot Violation

Firmware → Security → Secure Boot → Disabled, boot, fix, re-enable:
[SECURE-BOOT.md](SECURE-BOOT.md#recovery-first).

### Undo a dotfile change (chezmoi)

The deployed files are copies of the repo, so undo is git plus apply:

```sh
cd ~/.local/share/chezmoi
git log --oneline -5 -- home/<path>
git revert <sha>            # or for one file: git checkout <sha>~ -- home/<path>
chezmoi diff                # check what will change back
chezmoi apply
```

Check: `chezmoi diff` prints nothing afterwards; for Hyprland files,
`hyprctl reload && hyprctl configerrors` prints nothing.
From a tty with no session, the same works; `hyprctl` checks wait for the next login.

### Undo an /etc change

- A file installed by `system/apply`: the first original is kept, so
  `sudo mv /etc/<file>.anubis-bak /etc/<file>` (a new file has no backup:
  `sudo rm /etc/<file>`). Each repo file's `#: Undo:` line says what else to run
  (`daemon-reload`, `mkinitcpio -P`, `grub-mkconfig`).
- Anything else: etckeeper. `sudo etckeeper vcs log --oneline -- <path>` (path
  relative to `/etc`), then `sudo etckeeper vcs checkout <sha> -- <path>`, then
  `sudo etckeeper commit "revert <path>"`.
- Can't boot: boot a snapshot (above), or the Arch ISO and chroot
  (install/ARCH_INSTALL.md, If boot breaks).

## Appendix: VM rehearsal (QEMU + OVMF, hardware=generic)

Why: proves [install/ARCH_INSTALL.md](../install/ARCH_INSTALL.md) and
[Fresh machine, in order](#fresh-machine-in-order) from a blank disk, with
[SECURE-BOOT.md](SECURE-BOOT.md) in Setup Mode
([ADR 0032](adr/0032-vm-rehearsal-before-merge.md)). A VM can't test NVIDIA, the panel,
TLP or the Z16 overlay. It does test partitioning, the package lists,
`system/apply`, chezmoi, the first login, theming and enrolling our own keys.

**Recovery first.** The rehearsal touches only `~/.local/share/anubis-vm/` and
two host packages. **Ctrl+Alt+G** releases the keyboard and mouse from the VM
window. A hung VM: `pkill -f anubis-vm/OVMF`. Inside the VM window, don't press
Ctrl+Alt+Delete or Ctrl+Alt+F*n*: the host may act on them (its power menu, or a
switch to a host tty). For a guest tty, press Ctrl+Alt+2 (QEMU monitor), type
`sendkey ctrl-alt-f2`, then press Ctrl+Alt+1 to go back.

### Host setup (temporary)

`sudo pacman -S --needed qemu-desktop edk2-ovmf` (not in `packages/`: removed
after the run). Check: `pacman -Q qemu-desktop edk2-ovmf` prints both.

```sh
VM=~/.local/share/anubis-vm
mkdir $VM && chattr +C $VM && cd $VM     # new and empty: no copy-on-write for the disk
curl -fLO https://geo.mirror.pkgbuild.com/iso/latest/archlinux-x86_64.iso
curl -fLO https://geo.mirror.pkgbuild.com/iso/latest/archlinux-x86_64.iso.sig
pacman-key -v archlinux-x86_64.iso.sig   # checked against pacman's keyring; no ~/.gnupg
qemu-img create -f qcow2 disk.qcow2 80G
cp /usr/share/edk2/x64/OVMF_VARS.4m.fd .
lsattr -d $VM
```

Check: `pacman-key` prints `Good signature`, and `lsattr` shows `C`.

The launcher (extra arguments are passed through, for example `-cdrom`):

```sh
cat > $VM/run <<'RUN'
#!/bin/sh
# Anubis rehearsal VM: q35 + SMM, Secure Boot OVMF, NVMe disk, virgl display.
VM=$HOME/.local/share/anubis-vm
exec qemu-system-x86_64 \
  -machine q35,smm=on -accel kvm -cpu host -smp 4 -m 8G \
  -global driver=cfi.pflash01,property=secure,value=on \
  -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd \
  -drive if=pflash,format=raw,unit=1,file="$VM/OVMF_VARS.4m.fd" \
  -drive if=none,id=d0,format=qcow2,discard=unmap,file="$VM/disk.qcow2" \
  -device nvme,serial=anubisvm,drive=d0 \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0,romfile= \
  -device virtio-vga-gl -display gtk,gl=on \
  -device virtio-keyboard-pci -device virtio-tablet-pci \
  -audiodev pipewire,id=a0 -device intel-hda -device hda-duplex,audiodev=a0 \
  -device virtio-rng-pci "$@"
RUN
chmod +x $VM/run
```

Why these options:
- `smm=on` and the `secure` pflash: the Secure Boot firmware requires SMM
  (`requires-smm` in `/usr/share/qemu/firmware/50-edk2-ovmf-x86_64-secure-4m.json`).
  The VARS template holds no keys, so the VM starts in **Setup Mode**: nothing is
  enforced, which stands in for Phase 0's "Secure Boot off".
- `nvme`: the disk is `/dev/nvme0n1`, so Phase 2's `${DISK}p1` lines run as written.
- `romfile=`: no iPXE option ROM, which our keys would refuse once Secure Boot is on.
- `-cpu host`: the guest sees the host's Intel CPU, so `chezmoi init` defaults to `cpu=intel`.
- `hostfwd` (127.0.0.1 only): SSH from the host, so the guide's commands can be pasted.

Checked on qemu-desktop 11.1.4 and edk2-ovmf 202611: the devices are listed in
`qemu-system-x86_64 -device help`, and the same line with `-display none` booted
the firmware without errors. Not tested before the run: `virtio-vga-gl` with
`gtk,gl=on`. If the window stays black, replace them with `-device virtio-vga`.

**Pasting commands.** In the live ISO run `passwd` (root password), then from a
host terminal:
`ssh -p 2222 -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no root@127.0.0.1`
(this writes nothing to `~/.ssh`). On the installed system, `sudo systemctl start sshd`
(not `enable`) and log in as your user the same way.

**Checkpoints.** Only with the VM powered off, in a shell where `VM` is set as above. Each one saves the disk
(an internal qcow2 snapshot) and the firmware variables:

```sh
snap() { qemu-img snapshot -c "$1" $VM/disk.qcow2 && cp $VM/OVMF_VARS.4m.fd "$VM/vars-$1.fd"; }
back() { qemu-img snapshot -a "$1" $VM/disk.qcow2 && cp "$VM/vars-$1.fd" $VM/OVMF_VARS.4m.fd; }
qemu-img snapshot -l $VM/disk.qcow2
```

### The run: ARCH_INSTALL with these deviations, and only these

Start with `$VM/run -cdrom $VM/archlinux-x86_64.iso` and boot the ISO's first entry.

| where | ARCH_INSTALL says | in the VM |
|---|---|---|
| Phase 0 | Secure Boot off | nothing to do (Setup Mode) |
| Phase 1 | `iwctl …` | skip: the network is wired. `ping` and `timedatectl` as written |
| Phase 2 | `sgdisk -n2:0:-500G …` | `sgdisk -n2:0:-8G -t2:8300 -c2:archroot $DISK` (80 G disk; `/games` gets 8 G) |
| Phase 3 | `R=…/dotfiles/main/packages` | `R=https://raw.githubusercontent.com/ahmeddkhatib/dotfiles/restructure/packages` |
| Phase 4 end | `reboot` | `poweroff`, then on the host `snap base` and `$VM/run` (no `-cdrom`) |
| Phase 5 | `nmcli --ask device wifi connect …` | skip (wired comes up by itself) |
| Phase 5 | `chezmoi init https://…` | `chezmoi init --branch restructure --promptDefaults --promptChoice 'GPU=intel' --promptBool 'Laptop=false' https://github.com/ahmeddkhatib/dotfiles.git` |
| Phase 7 | `reboot` (first login) | `poweroff`, `snap pre-login`, `$VM/run` |

Everything else is run as written, including the user name. Two results are
expected and are not failures: `system/apply` installs only `system/common`
(generic), and `bluetooth.service` is skipped, because the VM has no adapter
(`ConditionPathIsDirectory=/sys/class/bluetooth`). Before typing SUPER keys,
press Ctrl+Alt+G so the VM window has the keyboard.

After the first login: [Fresh machine, in order](#fresh-machine-in-order),
items 1 to 4 (5 shows on the next boot; 6 to 8 don't apply to a VM).

### Secure Boot in the VM

`poweroff`, then `snap pre-sb`, then `$VM/run`. Follow [SECURE-BOOT.md](SECURE-BOOT.md),
Setup, with these differences:

1. The VM is already in Setup Mode. Check as written: `sudo sbctl status`.
2. As written (`grub-install` twice, then reboot once).
3. As written, including `-m`. The VM has no TPM. If `sbctl enroll-keys -m`
   refuses, paste its message. Don't add `--yes-this-might-brick-my-machine`.
4. `systemctl reboot --firmware-setup` opens OVMF's menu: Device Manager → Secure
   Boot Configuration. If "Attempt Secure Boot" is unchecked, check it, then F10
   and Reset. (I haven't seen this screen in this OVMF build; write down what it shows.)
5. Skip: the VM's keys are thrown away.

Check as written: `sbctl status` and `bootctl status | grep 'Secure Boot'` (no
`nvidia-smi`). Then the negative test from "Booting a rescue USB": `poweroff`,
`$VM/run -cdrom $VM/archlinux-x86_64.iso`, press Esc at the logo, Boot Manager →
the DVD-ROM entry. Expected: the ISO is refused (it isn't signed by our keys or
Microsoft's).

### Results to paste back

```text
VM rehearsal <date>; ISO <archlinux-YYYY.MM.DD>; restructure @ <git -C ~/.local/share/chezmoi rev-parse --short HEAD>
P1  fw_platform_size / ping:
P2  findmnt -R /mnt (6 btrfs + /efi + /games):
P3  pacstrap.lst count (18) / fstab without subvolid:
P4  locale-gen / multilib synced / visudo -c / rootflags + GRUB entry + both .efi / service symlinks:
    first boot from the disk reaches the tty login:
P5  paru --version / execute-template line / paru -S errors / audit (comm) output:
P6  system/apply last line / follow-ups run / grep -c overlayfs / timeshift --list + "Found snapshot":
P7  chezmoi diff after apply / wallpapers in all 3 folders / lock screen + password:
DoD systemctl --failed / systemctl --user --failed / hyprctl configerrors / theme-get
    chezmoi verify; echo $? / system/apply last line / swapon --show / ls -A ~
SB  sbctl status before / sbctl verify / sbctl status after / bootctl line / ISO refused?
Anything that differed from the page: the command, its output, the phase.
```

For each failure: a commit `<area>: <fix> (R20)`, then a retry from the
nearest checkpoint (`back base`, `back pre-login` or `back pre-sb`).

### Undo

```sh
rm -rf ~/.local/share/anubis-vm
sudo pacman -Rns qemu-desktop edk2-ovmf
```

Check: `pacman -Q qemu-desktop edk2-ovmf` reports both as not found.
