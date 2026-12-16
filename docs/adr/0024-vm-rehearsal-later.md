<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records that the VM rebuild rehearsal is deferred, and what that leaves unproven.
-->
# 0024. VM rehearsal: a checklist now, the run later

- Status: superseded by 0032 (was: accepted 2026-11-29, DECISIONS R20 "Later"; PROGRESS: checklist only)
- Related: 0010

## Context
The review's strongest reproducibility point: the rebuild was never rehearsed.
A VM (QEMU + OVMF) cannot test NVIDIA or the panel, but it does test
partitioning, packages, chezmoi, `system/apply` and every first-login path.
There is no VM on this machine for now.

## Decision
Phase 9 writes a follow-along checklist for a `hardware = generic` VM. Running
it is deferred.

## Consequences
- `install/ARCH_INSTALL.md` is **unrehearsed** end to end, and says so. The
  per-profile `chezmoi init` lines were rehearsed in a scratch config, and the
  package counts come from the lists, but nobody has installed from a blank
  disk with this order.
- The README's honest notes keep "not rehearsed in a VM" until a run happens.

## Evidence
- install/ARCH_INSTALL.md (the "unrehearsed" note)
- docs/reviews/2026-11-22-review.md (R20, D9 rows)
