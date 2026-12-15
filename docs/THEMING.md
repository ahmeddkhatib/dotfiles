<!--
▀█▀ █░█ █▀▀ █▀▄▀█ █ █▄░█ █▀▀
░█░ █▀█ ██▄ █░▀░█ █ █░▀█ █▄█

Why: how a wallpaper becomes the colours of every app, which file each app
reads, and how to add a theme, in one place for humans (the rice skill holds
the same facts for agents).
-->
# Theming: wallpaper in, palette out

**Every colour comes from two sources.** A **theme** supplies the neutrals
(background, text, surfaces), and the **wallpaper** supplies the accents. One
script, `wall-set`, joins them with matugen, writes a small file per app, then
tells the five programs that keep colours in memory to reload. Nothing runs in
the background. Why matugen: [ADR 0006](adr/0006-matugen-over-wallbash.md).
Which themes exist and what stays fixed: [ADR 0015](adr/0015-three-dark-themes.md).

## The pieces

| piece | file | role |
|---|---|---|
| theme | `~/.config/themes/<id>/palette.json` | neutrals, GTK theme, light/dark, window opacity, Neovim style |
| wallpapers | `~/Pictures/Wallpapers/<id>/` | images for that theme (not in the repo: install/ARCH_INSTALL.md) |
| active theme | `~/.local/state/theme/current` | the theme id; `theme-get` reads it (missing → `catppuccin-mocha`) |
| last wallpaper per theme | `~/.local/state/theme/<id>.wall` | a link, so switching back restores it |
| templates | `~/.config/matugen/templates/` (18) | one per output file |
| matugen config | `~/.config/matugen/config.toml` | which template writes which file; `source_color_index = 0` |

Themes today: `catppuccin-mocha`, `tokyo-night`, `nordic-blue`. All three have
the same keys (Catppuccin's role names: `base`, `mantle`, `crust`, `text`,
`surface0`…, `mauve`, `blue`…, plus `ansi_*` for kitty and a few settings).
Check: `jq -r '.theme|keys[]' ~/.config/themes/*/palette.json | sort | uniq -c`
prints every key with the count 3.

## What happens on a wallpaper pick

`SUPER+Shift+W` (wall-pick) lists the active theme's folder, and `SUPER+Alt+Right`
/ `Left` (wall-step) take the next / previous image in it; either goes to
[`wall-set`](../home/dot_local/bin/executable_wall-set):

1. **Wallpaper**: `awww img` with a grow transition.
2. **Colours**: `matugen image <img> -m <mode> --import-json <palette.json>`.
   Templates read the theme as `{{ theme.<key> }}` and the wallpaper's colours
   as matugen's roles. Every output is rewritten.
   - 2a. **Spotify**, in the background, only if its `color.ini` changed (a
     theme switch): `spicetify refresh`, then `spotify-reload` recolours a running
     Spotify over its local DevTools port (ADR 0016).
   - 2b. **Bar gradient end**: the wallpaper's second colour when its hue is
     within 125° of the first, else a muted fallback (`waybar/accents-end.css`).
3. **Reload, once, after matugen exits**: `kitty` (USR1), `waybar` (USR2),
   `makoctl reload`, `hyprctl reload` (borders; why the full reload:
   [ADR 0027](adr/0027-wall-set-full-reload.md)), `cava` (USR2).
4. **Bookkeeping**: `~/.cache/wall/current` and `<id>.wall` link to the image;
   `wall-cache` rebuilds rofi's crops.

Everyone else reads their file the next time they draw or start:

| app | reads | when |
|---|---|---|
| rofi | `rofi/palette.rasi`, `rofi/accents.rasi` | every time a menu opens |
| hyprlock | `hypr/hyprlock-accents.conf` | every lock |
| GTK 3 (Thunar…) | `gtk-3.0/palette.css`, `gtk-3.0/accents.css` | app start (`theme-set` quits Thunar's daemon) |
| starship | `starship.toml` | every prompt |
| hyprtoolkit (share picker) | `hypr/hyprtoolkit.conf` | watches the file |
| Vesktop | `vesktop/settings/quickCss.css` | watches the file |
| Heroic | `heroic/themes/matugen.css` | app start |
| Neovim | `theme-get nvim_style` | Neovim start |

Waybar and hyprlock take accents only: their neutrals are Mocha literals in
every theme (`waybar/theme.css`, `hypr/hyprlock.conf`).

## What happens on a theme switch

`SUPER+Shift+T` (theme-pick) shows one tile per theme folder; the choice goes
to [`theme-set`](../home/dot_local/bin/executable_theme-set):

1. checks the palette has `theme.mode`, `theme.gtk` and `theme.color_scheme`;
2. picks that theme's last wallpaper (else the first file in its folder);
3. writes the new id to `~/.local/state/theme/current`, then calls `wall-set`,
   and puts the old id back if `wall-set` fails, so state and colours agree;
4. sets GTK's `color-scheme` and `gtk-theme` with gsettings and quits Thunar's daemon.

A theme with no wallpapers fails with "no wallpapers in …" and changes nothing.

## A fresh machine

Until the first `wall-set`, apps read **seeds**: chezmoi `create_` files that
hold the Mocha render of each template, written once and never overwritten
(`git ls-files home | grep create_`). Hyprland's `palette.lua` and `accents.lua`
have no seed: `look.lua` loads them with `pcall` and falls back to Mocha.
Pick a theme once (`SUPER+Shift+T`, even Mocha) after the first login: that
also sets GTK's light/dark and the first wallpaper.

## Rules

- Generated files are never edited by hand: change the template in
  `~/.config/matugen/templates/` (in the repo:
  [`home/private_dot_config/matugen/templates/`](../home/private_dot_config/matugen/templates/)).
- Text on an accent uses matugen's `on_*` role, so it stays readable whatever the wallpaper.
- A seed must stay equal to the Mocha render of its template: change both together.
- After a change to the theming path, compare the favourite wallpapers
  (boat_abondoned, forest_dark_winter, rain_world_1) before and after: their
  colours must not move.

## Add a theme

1. Copy a palette and change the values, not the keys:

   ```sh
   cd ~/.local/share/chezmoi/home/private_dot_config/themes
   mkdir <id> && cp catppuccin-mocha/palette.json <id>/
   $EDITOR <id>/palette.json      # id, name, the colours, gtk, nvim_style, _why
   diff <(jq -r '.theme|keys[]' catppuccin-mocha/palette.json) <(jq -r '.theme|keys[]' <id>/palette.json)
   ```

   Check: the `diff` prints nothing.
2. Wallpapers: put at least one image in `~/Pictures/Wallpapers/<id>/`.
3. Deploy: `chezmoi diff` shows only the new `palette.json`, then `chezmoi apply`.
4. Pick it: `SUPER+Shift+T`. Check: `theme-get` prints `<id>`, the terminal,
   rofi and GTK change, the bar keeps its Mocha neutrals.
5. Lint: `scripts/lint` (the JSON must parse and keep its `"_why"`).

Undo: `theme-set catppuccin-mocha`, then delete the folder in the repo and
`chezmoi apply` (chezmoi does not delete removed files by itself:
`rm -r ~/.config/themes/<id>`).

Spotify and Discord follow automatically (they take the palette). Neovim needs
a valid tokyonight style in `nvim_style` (`moon`, `night` or `storm`).
