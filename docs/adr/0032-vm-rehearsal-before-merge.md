<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records that the VM rebuild rehearsal runs now, before the restructure merges.
-->
# 0032. The VM rehearsal runs before `restructure` merges, with Secure Boot

- Status: accepted 2026-12-16 (Phase 9 brief, item 3; Ahmed's answers: temporary QEMU packages, rehearse Secure Boot)
- Related: 0024 (superseded), 0010

## Context
[0024](0024-vm-rehearsal-later.md) deferred the run because there was no VM on
this machine. The Phase 9 brief asks for the run itself: Ahmed runs it and pastes
the results, and each failure is fixed in its own commit. qemu-desktop 11.1.4 and
edk2-ovmf 202611 are now installed for the run.

## Decision
Ahmed runs `install/ARCH_INSTALL.md` in a QEMU VM, following
[RUNBOOK, Appendix: VM rehearsal](../RUNBOOK.md#appendix-vm-rehearsal-qemu--ovmf-hardwaregeneric):
`hardware = generic`, `gpu = intel`, branch `restructure`, Secure Boot firmware in
Setup Mode, then [SECURE-BOOT.md](../SECURE-BOOT.md) inside the VM. The appendix
lists the only deviations allowed. The two host packages are removed after the
run and are not added to `packages/`.

## Consequences
- The install guide and the fresh-machine checklist are tested from a blank disk
  before the merge. NVIDIA, the panel, TLP and the Z16 overlay stay untested,
  because a VM can't run them.
- Each failure becomes a `(R20)` commit. Only a clean run removes the
  "Not rehearsed" note (install/ARCH_INSTALL.md) and the README's honest note.
- The run takes Ahmed's time and a few GB of downloads.

## Evidence
- docs/RUNBOOK.md, Appendix: VM rehearsal
- docs/reviews/2026-11-22-review.md (R20, D9 rows)
- Check: `pacman -Q qemu-desktop edk2-ovmf` during the run; "not found" after the undo.
