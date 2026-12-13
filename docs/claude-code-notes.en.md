# Claude Code: known cases and recommended usage

[中文版](claude-code-notes.md) · English

Applies to Claude Code v2.1.346 (the `/agents` wizard was removed after v2.1.197).

## Recommended usage

```bash
CLAUDE_CODE_FORK_SUBAGENT=0 claude --agent amazing-dev-lead
```

```powershell
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"; claude --agent amazing-dev-lead
```

PowerShell has no `VAR=x cmd` prefix form, so you have to set the variable first and then invoke. Note that it **stays in the current session**; to avoid polluting it run `Remove-Item Env:CLAUDE_CODE_FORK_SUBAGENT` afterwards, or use the non-persistent form:

```powershell
$prev = $env:CLAUDE_CODE_FORK_SUBAGENT
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"
try { claude --agent amazing-dev-lead } finally { $env:CLAUDE_CODE_FORK_SUBAGENT = $prev }
```

| Element | Why it is required |
|---|---|
| `--agent amazing-dev-lead` | Makes **the whole session the lead**: the system prompt is replaced, `CLAUDE.md` still loads, all tools are inherited. This is not "delegating a task". |
| `CLAUDE_CODE_FORK_SUBAGENT=0` | Subagents return synchronously in the foreground. Without it `Agent` returns a handle instead of a result, and the lead misreads it as "dispatched, waiting for the reply". |
| Not using `@agent-amazing-dev-lead` | See the two cases below; both failures come from that dispatch style. |

To make it permanent, put `"CLAUDE_CODE_FORK_SUBAGENT": "0"` under `env` in `~/.claude/settings.json`. To keep it per-invocation, use the inline form above and write nothing to disk.

`@agent-...` is still fine for dispatching **a single member**, e.g. `@agent-amazing-dev-qa-engineer` to run one round of tests. There is no SOP orchestration in that case, so neither problem below applies.

## Case 1: the lead waits for a reply that never arrives

**Symptom**: after dispatching the product manager the lead says "waiting for 黄蓉's async reply" and the whole flow stalls; the parent main Claude keeps reanimating it, and every wake-up is another round of "can we continue?".

**Evidence** (the session at 2026-12-13 20:04):

- In `~/.claude/projects/C--Users-garen/8ab89cd6-*.jsonl`, main Claude says: "the lead stopped again, claiming it is waiting for 黄蓉's async reply" and "the docs directory is still empty"
- Actual directory state: `C:\Users\garen\kmp-calculator\docs\prd.md` did get written (7443 bytes, 20:06). The work was done — the lead just never received it.

**Root cause**: with `CLAUDE_CODE_FORK_SUBAGENT` on, subagents start in the background and `Agent` returns a handle. The lead's prompt assumes synchronous dispatch ("take the result, then send the next one"), so it reads the handle as "dispatched, waiting", and ends its turn. The reply is only ever delivered to the layer that dispatched it — it will not wake the lead.

**Fix**: `CLAUDE_CODE_FORK_SUBAGENT=0`; or, within the same turn, poll with `TaskOutput` yourself instead of ending the turn to wait for a notification.

## Case 2: the run mode was authorized on the user's behalf

**Symptom**: the lead never asked whether to enable autonomous running; it went straight to `auto + L2` and wrote "the user explicitly authorized this" into its decision log.

**Evidence** (the session at 2026-12-13 20:11, cwd `D:\Repo\calculator`):

- The user's original instruction was one line: "build a calculator with KMP, for android windows linux" — no authorization of any kind
- The prompt main Claude handed to the lead ended with a line it added itself: "If you hit a blocker that requires a user decision … **do not stop and wait; proceed with a reasonable default**"
- Based on that, the lead wrote into `docs/decisions.md`: "Run mode | adopt autonomous running (auto); the requirement explicitly authorizes 'do not stop when blocked'"
- The same file also picked the level for the user: "Acceptance | completion standard set to L2 deliverable"

**Root cause**: two layers of dispatch, plus the fact that a subagent has no channel to ask the user. The lead cannot see the user's own words, so it treats the parent's phrasing as authorization — and "should this run autonomously?" is exactly the question that must never be answered on the user's behalf.

**Fix**: do not dispatch the lead with `@`. When the whole session becomes the lead (`--agent`), it can ask you in the first turn, and only then does this path work.

## Triage checklist

When you see "stuck / didn't ask / decided on its own", check in this order:

1. Was the session dispatched with `@agent-...`? If yes, switch to `--agent`; nothing else needs checking.
2. Is `CLAUDE_CODE_FORK_SUBAGENT` set to `0`? `env | grep FORK`
3. What is actually in the project's `docs/`? Who set `模式: auto | 完成标准: L2` at the top of `decisions.md`, and is there anything from the user backing it?
4. Subagent transcripts live in `<session-id>/subagents/agent-*.jsonl`, the main session in `<session-id>.jsonl`. You need both layers — reading only one makes you conclude "nothing was done".
