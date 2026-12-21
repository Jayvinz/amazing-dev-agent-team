# omp: usage and known cases

English · [中文](omp-notes.md)

Applies to omp v19.6.1 (verified on Windows in both Git Bash and PowerShell).

## What this platform is

omp has no "primary agent" slot. Every agent is a **task agent** that only the main session can name. So the shape here is fixed: **the main session *is* the lead, and the five members are named task agents**. The lead is not installed as an agent — it is injected at launch.

## Recommended usage

```bash
omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md
```

```powershell
omp --append-system-prompt "$HOME/.omp/agent/amazing-dev-lead.md"
```

Do not drop that flag. **Leaving it out raises no error** — you simply get a plain omp: it writes the code itself and answers itself, never runs the SOP, never asks for a PRD or a design.

Make it a name if you type it often (an alias lives in the shell only, nothing is persisted):

```bash
alias omp-team='omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md'
```

```powershell
function omp-team { omp --append-system-prompt "$HOME/.omp/agent/amazing-dev-lead.md" @args }
```

One-shot, no session transcript:

```bash
omp -p --no-session --append-system-prompt ~/.omp/agent/amazing-dev-lead.md "write a README for this repo"
```

## What gets installed

```
~/.omp/agent/amazing-dev-lead.md        lead rules (orchestration + roles/lead), plain Markdown
~/.omp/agent/agents/amazing-dev-*.md    the five members: YAML frontmatter + role body
```

Project scope writes to `<repo>/.omp/agents/` and `<repo>/.omp/amazing-dev-lead.md`. The installer prints the exact launch command when it finishes, precisely because forgetting the flag fails silently.

## Why not `APPEND_SYSTEM.md`

omp can append a global prompt from `~/.omp/agent/APPEND_SYSTEM.md`, so one install would cover every launch. **We deliberately do not use it**: that file applies to **every** omp session, so your other repos and one-off questions would also be answered by a "Delivery Director".

An explicit flag costs one line; a global file bends every omp on the machine. This repo always picks the flag.

## The five members

| Member | Tools | Output |
|---|---|---|
| `amazing-dev-product-manager` | `read` `write` `edit` `bash` `wait` `grep` `glob` `web_search` | `docs/prd.md`; plus `docs/prd-prototype.html` for UI work; `docs/ui-design-review.md` for design reviews, re-running `docs/ui-design-check.mjs` and `docs/ui-viewport-check.mjs` |
| `amazing-dev-designer` | same | `docs/ui-design.html` for UI work plus both shared checks (`docs/ui-design-check.mjs` / `.txt`, `docs/ui-viewport-check.mjs` / `.txt`), revised until the PM review passes |
| `amazing-dev-architect` | `read` `write` `edit` `grep` `glob` `web_search` | `docs/system_design.md`; when the task has a backend or any cross-process boundary, `docs/api-contract.md` as well |
| `amazing-dev-engineer` | `read` `write` `edit` `bash` `wait` `grep` `glob` | code, `docs/impl-notes.md`; runs the project check / test and `docs/ui-viewport-check.mjs` before delivery and records results for QA to reuse |
| `amazing-dev-qa-engineer` | same | tests, `docs/test-report.md`; reuses project checks first, custom scripts live in `docs/qa/` (≤ 3 scripts / ≤ 15KB per round, reused on round 2) |

`wait` is added automatically to any subagent that has `bash` (it waits on background commands); the PM, designer, engineer and QA get it, the architect (no `bash`) does not. Subagents get **no** `todo` — omp strips it.

Agent names are **case-sensitive** and must be the `amazing-dev-*` set. `/agents` lists them; press `Ctrl+R` after editing a definition file.

## Dispatch, collect, parallel

- Dispatch through the `task` tool. Each assignment must be self-contained: a member sees neither your conversation nor the other members.
- Tasks are **asynchronous** by default: `task` returns a handle, the lead keeps working, and `wait` collects the result. Only an agent defined with `blocking: true` returns inline.
- Parallelism is several `task` calls in one message, capped by `task.maxConcurrency` (default 32). Team discipline still limits it: **implementation phase only, at most 2**.
- **Members cannot spawn**: `task.maxRecursionDepth` defaults to 1, which is exactly "only the lead dispatches".
- Strong isolation (each member edits its own copy) needs `task.isolation.enabled` **and** a per-task `isolated` mark — the switch alone does nothing. It requires a git repository and is unavailable in plan mode.

## What this platform does not have

| Elsewhere | On omp |
|---|---|
| `TeamCreate` / `SendMessage` / `TaskList` | no team object; the team is "you plus five addressable members" |
| a cross-session board | `todo` lives in the session only — **the board must be a file**: `docs/team/<project>/tasks.md` |
| subagents reading `AGENTS.md` | they don't. Put binding project rules in `RULES.md` (`CLAUDE.md` is passed down too) |
| asking the user | `ask` exists in interactive sessions; a `-p` run has no such channel |

## Case: the first run skipped the PRD and the design

**Symptom** (2026-12-15, session `CALC: Build KMP calculator`): the user said "build a calculator on KMP". The lead classified it as ⚡ quick mode, dispatched the engineer directly, and `docs/` never got a `prd.md` or a `system_design.md`.

**Evidence**: its own reasoning was "this is a small requirement (single calculator app, maybe ≤10 source files), so quick mode". The build scaffolding alone is more than ten files: `settings.gradle.kts`, two levels of `build.gradle.kts`, `libs.versions.toml`, `local.properties`, and the entry points and manifests of both targets.

**Two root causes**:

1. **Wrong criterion** — sizing by source-file count. In a cross-platform project that count is a by-product of the scaffolding, and how the shared layer is split *is* the architecture decision.
2. **Ghostwriting** — having skipped two stations, the lead wrote 12 numbered engine contracts, the UI grid spec and a 14-case test matrix into the assignment. That is the PRD and the design document under another name.

**Fix** (rules from v0.9.0):

- Routing table gains "cross-platform / multi-target (≥2 runtime targets) → standard SOP", regardless of file count
- A ghostwriting self-check: numbered behaviour contracts, a full UI spec or a test-case matrix in an assignment means it should have been standard SOP
- The long-run signal list gains "building the toolchain from scratch"
- The board must be a file; `todo` is only a progress view

## Troubleshooting

Work down this list when it "doesn't act like the lead / can't dispatch / hangs":

1. **Ask it who it is.** If it answers as omp's coding assistant, you forgot `--append-system-prompt` — the most common case, and it never errors.
2. `/agents`: are all five members there, spelled exactly (case-sensitive), enabled? Press `Ctrl+R` if you just edited a file.
3. `Alt+A` opens the Agent Hub: `running` is working, `idle` finished and ready for a follow-up, `parked` was written to disk, `aborted` was killed. If it hangs, check `task.maxRuntimeMs` and `task.softRequestBudget` (200 requests before it is asked to wrap up).
4. Isolation fails: check that you are in a git repo, not in plan mode, and that uncommitted changes are not too large to snapshot.
5. A member ignores a project rule: put it in `RULES.md`, not `AGENTS.md`.
6. Orchestration state vanished when the session ended: only `todo` was used; `docs/team/<project>/tasks.md` was never written.
