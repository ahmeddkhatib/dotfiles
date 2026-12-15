<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records who takes the README screenshots and under which names.
-->
# 0025. Screenshots: Ahmed takes them; placeholder names stay

- Status: accepted 2026-11-29 (DECISIONS R21; TRIAGE §4.3); amended 2026-12-16 (b87f846)

## Context
The README's images are placeholders, so the repo cannot show what it does (review D50).

## Decision
Ahmed captures them. The file names stay generic and fixed, so the README never
changes when an image does: `desktop.png` (16:10, the hero), `lockscreen.png`,
`menus.png`, `terminal.png`, `theming.gif`, `crash-diagnose.gif`, each under about 3 MB.

## Consequences
- Until replaced, the README shows placeholders; R21 and D50 stay open in the register.

## Amendment, 2026-12-16
The real captures (b87f846) changed the set once: `menus.png` became
`menus.gif`, `terminal.png` gave way to `apps.png` (Vesktop and Spotify), and
the hero is a video uploaded to GitHub rather than `desktop.png`, because a
README plays video only from an upload. The `*.mp4` files stay local
(`.gitignore`). The GIFs are 5 to 14 MB, above the 3 MB aim. R21 and D50 are
closed.

## Evidence
- `.github/assets/README.md` (names, size, capture commands)
- `README.md` (gallery, the hero video comment)
- Check: `git ls-files .github/assets` lists the six gallery files and `README.md`, no `.mp4`
