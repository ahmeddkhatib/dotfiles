<!--
▄▀█ █▀ █▀ █▀▀ ▀█▀ █▀
█▀█ ▄█ ▄█ ██▄ ░█░ ▄█

Why: screenshots and GIFs for the top-level README. chezmoi never sees this
folder: its source root is home/ (.chezmoiroot).
-->
Screenshots and GIFs for the top-level README's gallery: desktop.png,
lockscreen.png, theming.gif, menus.gif, apps.png, crash-diagnose.gif.

The hero video (system-readme.mp4) lives here only as a local file: `*.mp4` is
git-ignored. GitHub plays a README video only from an upload, so drag it into
GitHub's README editor and keep the user-attachments line it inserts (10 MB cap
on a free plan). Check: `git check-ignore .github/assets/system-readme.mp4`.

Stills: `shot all` / `shot monitor`. GIFs: wf-recorder to MP4, then ffmpeg to GIF.
