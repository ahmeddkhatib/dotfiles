<!--
▄▀█ █▀▄ █▀█
█▀█ █▄▀ █▀▄

Why: records where the rules for changing this repo live, and how an agent finds them.
-->
# 0030. The repo rules live in docs/CONTRIBUTING.md; .claude/CLAUDE.md imports them

- Status: accepted 2026-12-07 (replaces PLAN T11's root AGENTS.md + CLAUDE.md link, 2ec0e07)
- Related: 0001, 0029

## Context
The rules for changing this repo (where files go, checks, the never list)
first sat at the root as `AGENTS.md`, with `CLAUDE.md` linking to it. Two files
at the root for one document. Ahmed wants the root to hold only what has to be
there. The machine-wide habits are a separate file, `~/.config/agents/AGENTS.md`
(deployed from `home/private_dot_config/agents/`), loaded in every project.

## Decision
- The rules are `docs/CONTRIBUTING.md`, next to the other docs; GitHub also
  shows a CONTRIBUTING file found in `docs/`.
- `.claude/CLAUDE.md` holds one import line, `@../docs/CONTRIBUTING.md`.
  Claude Code reads `.claude/CLAUDE.md` when it starts in the repo, and
  `ai-term` starts it there (the chezmoi working tree).
- `.claude/settings.local.json` is git-ignored.

## Consequences
- Both instruction files load only inside this repo; a session started
  elsewhere sees only the machine-wide file.
- Agents other than Claude Code don't find the rules by themselves (most look
  for a root `AGENTS.md`). If one is adopted, add a root `AGENTS.md` link then
  (steps, with the lint change it needs: RUNBOOK, AI agent CLI, Another engine).

## Evidence
- `.claude/CLAUDE.md`, `docs/CONTRIBUTING.md`, `.gitignore`, `home/dot_local/bin/executable_ai-term`
- Check: in a new session at the repo root, `/memory` lists `.claude/CLAUDE.md`
  and `docs/CONTRIBUTING.md`
