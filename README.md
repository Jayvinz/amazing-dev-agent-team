# Amazing Dev Team

> A software dev team that runs inside your coding agent: one agent team, six roles, one SOP.

**The selling point is the team, not a pile of prompt templates.** A lead dispatches, a PM writes the PRD, a designer turns the low-fidelity prototype into a high-fidelity HTML design, the PM reviews it, an architect breaks down tasks, an engineer writes code, and QA signs off — every role in the SOP (**requirement → PRD → high-fidelity design → design review → architecture → code → test**; design and review only join when there is a UI) has a named output on disk and an acceptance condition, so a model can perform all the personality it likes and still cannot fake a passing test report. The same team drops into CodeBuddy, Claude Code, opencode, Codex, omp and WorkBuddy, with names entirely swappable: keep it literal with `plain`, make it fun with `wuxia` or `shuihu`, or keep the model most disciplined with `legend`.

[中文说明](README.zh.md)

## Seven naming systems

| System | Lead | PM | Designer | Architect | Engineer | QA |
|--------|------|----|-------------|-----------|----------|-----|
| `plain` | Delivery Director | Product Manager | Designer | Architect | Engineer | QA Engineer |
| `wuxia` **(default)** | Qiao Feng | Huang Rong | A'Zhu | Zhang Sanfeng | Guo Jing | The Sweeping Monk |
| `legend` | Bill Gates | Steve Jobs | Susan Kare | John von Neumann | Linus Torvalds | Alan Turing |
| `sanguo` | Liu Bei | Zhuge Liang | Diaochan | Zhou Yu | Zhao Yun | Hua Tuo |
| `shuihu` | Song Jiang | Yan Qing | Hu Sanniang | Wu Yong | Lin Chong | Lu Zhishen |
| `xiyou` | Tang Sanzang | Guanyin | Chang'e | The Buddha | Sun Wukong | Diting |
| `honglou` | Grandmother Jia | Wang Xifeng | Xue Baochai | Tan Chun | Qing Wen | Bao Yu |

Names are not assigned at random — each `personas/*.yml` explains the match:

- **Qiao Feng** lands every palm fully, so he runs delivery: one node per strike, never half-finished.
- **The Sweeping Monk** swept for forty years and named two masters' hidden wounds at a glance, so he runs QA.
- **Bill Gates** stopped writing code long ago and only asks whether a thing is worth building and whether the date is believable, so he runs delivery.
- **John von Neumann** split the computer into five parts that everyone still fills in eighty years later, so he owns architecture.
- **Linus Torvalds** says talk is cheap and only what runs counts, so he owns implementation.
- **Alan Turing** held that you judge a system only by external behaviour, never by its own account of itself — so he owns black-box acceptance.
- **Hua Tuo** diagnosed before cutting, and scraped the poison off Guan Yu's bone without ruining the arm — so he owns QA. His Qingnang Shu was burned; that is what happens when test cases are never written down.
- **Bao Yu** refused the proper books yet was first to spot a ghostwritten poem or a line delivered for show — so he can own QA too.
- **Diting** lies down, listens, and knows which monkey is real — telling a code bug from a test bug.
- **A'Zhu** is a master of disguise because not one detail may be off, so she owns high-fidelity design: color, spacing and states must all match the PRD and prototype.
- **Susan Kare** drew the original Macintosh's Happy Mac, trash can and ⌘ Command symbol, and says good icons should read like road signs rather than illustrations — so she owns high-fidelity design too.

**`legend` is recommended**: most of the six are names people in the Chinese-speaking tech world actually know, and each one earned their seat by doing the exact job the role needs — strong priors, stable behaviour. `plain` is the safest; the literary systems are the most fun. The installer defaults to **`wuxia`**; pass `-P plain` if you want literal role names.

## Catchphrases

Every persona carries one catchphrase, rendered as a quote block at the top of the role file:

```markdown
> 「孤之有孔明，犹鱼之有水也。」
>
> —— 刘备 的口头禅

开场、卡壳、收尾各用一次即可。**不要每段都念**——口头禅是给自己提气的，不是让用户看你背台词。
```

A few samples:

| System | Role | Catchphrase |
|---|---|---|
| sanguo | Zhou Yu (architect) | Everything is ready; only the east wind is missing. |
| sanguo | Hua Tuo (QA) | Read the symptoms first, then write the prescription. |
| wuxia | Guo Jing (engineer) | I am slow with words. Watch what I build. |
| wuxia | The Sweeping Monk (QA) | Benefactor, you carry three hidden wounds. |
| xiyou | Tang Sanzang (lead) | I come from Tang in the East, bound for the West for the scriptures. |
| legend | Gates (lead) | We always overestimate what we can do in two years. |
| legend | Jobs (PM) | Focus is not about saying yes. It is about saying no. |
| wuxia | A'Zhu (designer) | A disguise is wrong if even one detail is off. |
| legend | Susan Kare (designer) | Good icons are more like road signs than illustrations. |
| legend | Linus (engineer) | Talk is cheap. Show me the code. |
| honglou | Grandmother Jia (lead) | No need to spell it out. I have my reasons. |

Three deliberate constraints keep it flavour rather than noise:

1. **Body text only, never the frontmatter description** — the `/agents` line is already long; a quote would crowd out the actual job description.
2. **The "do not repeat it every paragraph" line ships with it** — otherwise the model treats the catchphrase as a formatting requirement and technical output turns into vaudeville.
3. **`catchphrase` is mandatory** — the installer validates all six before rendering, so an empty `> 「」` can never ship.

Roughly half are the person's actual words (Qiao Feng's "a man does what he does in the open", Jobs' "focus is about saying no"); the rest are distilled from their character. The test is simple: you should know who is speaking from the line alone.

### One thing to know: `note` is never rendered

The `note` field in `personas/*.yml` — the "why this person" paragraph — is **documentation only**. The renderer consumes `name`, `profession` and `catchphrase`, nothing else.

So to change how the model behaves, edit `roles/` (methodology) or `catchphrase` (tone). Editing `note` only changes what a human reader learns.

### Personas have side effects

The more vivid the character, the more likely the model also absorbs the **flaws**:

| Person | Role | Risk | Existing guard |
|---|---|---|---|
| Steve Jobs | PM | Blunt, dismissive of requests, hostile to research | "Judge requirements with your own analysis" sits right under the catchphrase; every requirement must justify its existence |
| Linus | Engineer | Abrasive, contemptuous of meetings | "No catchphrase-style comments in code"; only what runs counts |
| Lu Zhishen / Sun Wukong | QA / Engineer | Rude, unruly, takes over other people's work | `collab.md` opens with "do not schedule other members for the lead" |

What actually holds the line is not the prompt sentence about tone — it is **the SOP**: every role has a named artifact and an acceptance condition, so a model can perform all the personality it likes and still cannot fake a passing `docs/test-report.md`. Personas change the voice, not the process.

## Six platforms

| Platform | Agent directory | Orchestration model | Why the lead can't code it itself |
|----------|-----------------|---------------------|-----------------------------------|
| CodeBuddy | `~/.codebuddy/agents/` | Team primitives (TeamCreate / Agent / SendMessage / TaskList) | prompt discipline |
| Claude Code | `~/.claude/agents/` | Team primitives (experimental, needs `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`) | prompt discipline |
| opencode | `~/.config/opencode/agents/` | primary + subagent | hard `permissions` limit |
| Codex | `~/.codex/agents/` (TOML) + `~/.codex/amazing-dev-lead.md` | injected main session + named subagents | prompt discipline |
| omp | `~/.omp/agent/agents/` + `~/.omp/agent/amazing-dev-lead.md` | injected main session + named task agents | prompt discipline |
| WorkBuddy | expert package (`marketplaces/my-experts/plugins/amazing-dev-team/`) | Team primitives (same core as CodeBuddy) | prompt discipline |

## Install

```bash
git clone https://github.com/Jayvinz/amazing-dev-agent-team.git
cd amazing-dev-agent-team

./bin/install.sh -p all -P legend
```

Windows:

```powershell
.\bin\install.ps1 -Platform all -Persona legend
```

`-p all` **skips platforms you don't have** (it checks for the config directory), so the default is safe.

### Options

| Flag | Meaning | Values | Default |
|------|---------|--------|---------|
| `-p, --platform` | target platform | `codebuddy` `claude` `opencode` `codex` `workbuddy` `omp` `all` | `all` |
| `-P, --persona` | naming system | `plain` `wuxia` `legend` `sanguo` `shuihu` `xiyou` `honglou` | `wuxia` |
| `-s, --scope` | user or project level | `user` `project` | `user` |
| `-d, --dir` | explicit target directory | any path | — |
| `-n, --dry-run` | print without writing | — | — |
| `-u, --uninstall` | remove installed files | — | — |
| `-l, --list` | list systems and platforms | — | — |

PowerShell equivalents: `-Platform` `-Persona` `-Scope` `-Dir` `-DryRun` `-Uninstall` `-List`.

### Environment variables

```bash
export AST_PERSONA=wuxia
export AST_PLATFORM=claude
./bin/install.sh
```

### Switching names

Run it again — it overwrites in place:

```bash
./bin/install.sh -p all -P xiyou
```

### Project scope

```bash
cd your-project
/path/to/amazing-dev-agent-team/bin/install.sh -p opencode -s project -P shuihu
```

Files land in `./.opencode/agents/` and travel with the repo.

With `-s project`, `-p all` only writes to platforms whose directory already exists in the project — it will not scatter `.opencode/` into a repo that has nothing to do with them. To initialise a platform in a fresh project, name it: `-p opencode`.

### Uninstall

```bash
./bin/install.sh -p all -u
```

For WorkBuddy it also removes `plugin.json`, the now-empty directories and the marketplace index entry — deleting only `agents/*.md` would leave an expert you can open but that has no members. A `.bak.<timestamp>` copy is kept beside the index on every change.

## Usage

The team does not assemble itself on any message — point at the lead first.

| Platform | How to switch to the lead | Lead's ID |
|----------|--------------------------|-----------|
| CodeBuddy | `/agents`, or `codebuddy --agent amazing-dev-lead` | `amazing-dev-lead` |
| Claude Code | `claude --agent amazing-dev-lead` (the whole session becomes the lead) | `amazing-dev-lead` |
| opencode | agent picker at the bottom, `/agents`, or `Shift+Tab` | **character name + role**, e.g. `乔峰（Lead）` |
| Codex | inject at launch: `codex -s workspace-write -c 'model_instructions_file="<home>/.codex/amazing-dev-lead.md"'` | no ID — the main session *is* the lead |
| omp | inject at launch: `omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md` | no ID — the main session *is* the lead |
| WorkBuddy | sidebar "专家" → 惊奇开发团队, then just talk (no naming needed) | the character name on the card, e.g. `乔峰` |

To pin it as the default:
- opencode: `"default_agent": "乔峰（Lead）"` in `opencode.json` (lead's name + role in the active naming system)
- CodeBuddy: `{"agent": "amazing-dev-lead"}` in project-level `.codebuddy/settings.json`
- Claude Code: `{"agent": "amazing-dev-lead"}` in `~/.claude/settings.json`

**Recommended Claude Code setup** (the `/agents` wizard was removed after v2.1.197 — typing it just prints a reminder):

```bash
CLAUDE_CODE_FORK_SUBAGENT=0 claude --agent amazing-dev-lead
```

PowerShell has no `VAR=x cmd` prefix form, so set the variable first and call the command (undo with `Remove-Item Env:CLAUDE_CODE_FORK_SUBAGENT` so the whole session is not polluted):

```powershell
$env:CLAUDE_CODE_FORK_SUBAGENT = "0"; claude --agent amazing-dev-lead
```

Three points: `--agent` makes the whole session become the lead (system prompt replaced — it is not delegating a task); `CLAUDE_CODE_FORK_SUBAGENT=0` makes subagents return synchronously, otherwise the lead gets a handle, assumes it is waiting for a reply, and ends its turn; and **do not dispatch the lead into the default session with `@agent-amazing-dev-lead`** — it adds a supervising layer, and a subagent has no channel to the user, so "do you want autonomous mode?" never reaches you. The case is written up in [`docs/claude-code-notes.md`](docs/claude-code-notes.md).

The other five members are never invoked by hand; the lead dispatches them.

### Two run modes: normal / auto

The default is **normal mode**: after each stage the lead reports and suggests the next step, then waits for you. Good when the requirements are still moving and you want a say in every step.

For complex or long-running work there is **auto mode**: the lead decides non-critical questions itself, logs them to `docs/decisions.md`, and keeps dispatching stage after stage until the agreed completion level is met.

| | normal | auto |
|---|---|---|
| Between stages | stops and waits | one progress line, then dispatches the next stage |
| Technical detail | offers options | decides, logs it |
| Deleting files / push / release / global install / missing credentials | asks | **still asks** |
| Finishing | when you are satisfied | when the agreed level is met |

Activating it asks for the **completion level** in the same breath, with three suggestions — or you can write your own acceptance criteria:

- `L1 runnable`: it builds, starts and the main flow works — nothing more
- `L2 deliverable` (default): plus automated tests for the main flow all green, known issues graded
- `L3 shippable`: plus edge and error handling, externalized config and secrets, README and deploy notes, regression script

**The lead offers auto mode on its own** — but only when the task is multi-stage, the requirements are clear enough, or you have already been interrupted several times for non-critical questions. It will not nag you on quick jobs, and if you said "don't ask me" up front it just turns it on.

**Small jobs can opt in too, without waiting to be asked**: say "turn on autonomous mode, take it to L2" and it is on — level included, no confirmation round. On small tasks this is the only way in, since the rules keep the lead from proposing it for quick jobs.

Say "stop" or "back to normal" to drop out; say "take it to shippable" to raise the level without redoing finished work.

### Parallelism: serial by default, parallel must be justified

Parallelism buys wall-clock time with tokens; it is not free throughput. Every parallel member loads its own context, reports back separately, holds its own workspace and ports, and the results must be merged afterwards. So the default is serial, and going parallel means stating what it saves.

**Only the coding stage can run in parallel** — clarification, PRD, architecture, QA and assembly are single-producer stages. Three conditions, all required:

| Gate | Threshold |
|---|---|
| At least two tasks that are both large | each ≥ 8 source files or ≥ 200 changed lines (one big + one small does not count) |
| Zero coupling | no edge in the dependency graph, and no shared files to edit (types, router table, `package.json`, global styles) |
| Boundary frozen | `docs/api-contract.md` for cross-stack work; explicit file ownership within one stack |

Concurrency is **capped at two**. Three needs a stated reason why two is not enough.

**Isolation is optional, in three tiers** — start with the cheapest:

| Tier | Requires | Cost |
|---|---|---|
| **L0 shared dir, no services** | Admission passed; nobody installs deps, runs a repo-wide formatter or writes the same build output; no service needs to run | none |
| **L1 shared dir + port ranges** | Same, but both sides need their service running | port ranges, maybe a db each |
| **L2 worktree** | Someone touches the lockfile, runs codegen or a repo-wide format, needs its own commit history, doesn't want to bet on discipline, or the tasks are big | reinstall deps, merge, conflicts |

Admission decides whether you *may* parallelise; the tier decides whether you can *contain* it. **Isolation cannot fix a blurry boundary** — a worktree separates file systems, not two people's readings of the same file.

An unshared `node_modules` is the expensive part of L2 — usually far more than creating the worktree; reuse the main workspace's copy when the lockfile is unchanged: `ln -s` on Unix, a junction on Windows (`mklink /J`, no elevation — Git Bash's `ln -s` fails with `Operation not permitted`), and `npm ci --prefer-offline` against the package cache when neither works. Two traps come with reuse: a member running `npm install` inside the worktree writes straight into the main workspace, and `rm -rf node_modules/` (trailing slash) follows the link and empties the main workspace's dependencies — only ever `rm node_modules`.

**Dirty trees are handled differently per tier**: L2 must settle it first — a worktree is created from a commit, so uncommitted changes do not travel into it; ask the user whether to fold them into a commit (recommended; `reset --soft HEAD~1` undoes it) or `stash -u`; never "clean up" with `checkout .` or `reset --hard`. L0 / L1 don't need settling, but save a `git status --porcelain` baseline before dispatching, or the user's pre-existing uncommitted work gets misread as an out-of-bounds edit.

**Hand-off**: reconcile against the file list each member reports (in a shared directory `git status` cannot tell you who added what, so every member must report "files I touched"); L2 then merges one branch at a time in task order (`git merge --no-ff`), **building after each merge** → contract reconciliation → check whether `node_modules` is a link or a directory before deleting. Note that an L2 branch **must carry commits**: `merge` only moves commits, so a member who edited the tree without committing gets `Already up to date` and the work is silently lost. Conflicts go back to whoever introduced them; two conflicts on the same task means abandoning the parallel branch and redoing it serially.

**Platform notes**: on opencode `shell` is `ask`, so creating a worktree prompts once — expected.

The classic and most valuable case is front end plus back end once the contract is frozen. That is why the architect also produces `docs/api-contract.md` (endpoints, fields, error codes, auth, data models, version), read-only after freezing, changed only through the lead with a version bump.

### Codex injects the lead; TOML defines the members

On every other platform the lead is an agent file. Codex has no such slot, so the lead is **a block of instructions injected into the main session**:

```
~/.codex/amazing-dev-lead.md           lead rules (orchestration + roles/lead)
~/.codex/agents/amazing-dev-*.toml     the five members: name / description / developer_instructions
```

Use it per-invocation, without touching your global config:

```bash
codex -s workspace-write -c 'model_instructions_file="$HOME/.codex/amazing-dev-lead.md"'
```

Five differences worth knowing:

1. **Members are TOML, not Markdown.** Codex subagents are TOML, with the body inside `developer_instructions = '''...'''` (the installer wraps that layer; `roles/` stays free of TOML syntax).
2. **A subagent cannot spawn another subagent** (nested spawning fails in practice). So only the main session dispatches, and members never delegate to each other — which matches "sequential hand-off, single relay" exactly.
3. **Naming an agent requires `fork_context: false`.** `spawn_agent` forks full history by default, and the child inherits the parent's agent_type; passing `agent_type` then fails with `Full-history forked agents inherit the parent agent type`.
4. **The default sandbox is read-only**, so without `-s workspace-write` even the members cannot write files and `docs/` ends up empty.
5. **Project-level `.codex/agents/` does not take effect outside a git repo.** Tested: drop the TOMLs into an empty directory and the main session cannot resolve those names, only anonymous child threads. The installer defaults to user level; for project level, `git init` that directory first.

### omp: same shape as Codex, with a real shell

omp has no primary-agent slot either — its agents are task agents that only the main session can name. So the lead is injected the same way:

```
~/.omp/agent/amazing-dev-lead.md        lead rules (orchestration + roles/lead)
~/.omp/agent/agents/amazing-dev-*.md    the five members: YAML frontmatter + role body
```

```bash
omp --append-system-prompt ~/.omp/agent/amazing-dev-lead.md
```

Three differences from Codex:

1. **Members have `bash`.** Engineer and QA use it for builds and tests; the designer and PM use it to run the shared design self-checks `docs/ui-design-check.mjs` and `docs/ui-viewport-check.mjs` (the designer runs them before delivery, the PM, engineer and QA re-run the same files) instead of handing commands back to the lead.
2. **Nested delegation is off by default** (`task.maxRecursionDepth=1`), matching "only the lead dispatches" without any configuration.
3. **Subagents do not receive `AGENTS.md`.** The docs are explicit: they get `RULES.md` and `CLAUDE.md`, not `AGENTS.md`. If a project rule must bind the members too, put it in `RULES.md` — that one is passed down.

The installer prints the exact launch command after installing, because omitting the flag silently gives you a plain coding assistant instead of the team lead.

Full usage notes, the reason we skip the global `APPEND_SYSTEM.md`, a real first run that skipped the PRD, and a triage list: [omp: usage and known cases](docs/omp-notes.en.md).

### WorkBuddy needs an expert package, in one specific place

On the other platforms the install is a handful of `.md` files in `agents/`. WorkBuddy only understands **expert packages**, and they **must** live under `marketplaces/my-experts/plugins/` — anywhere else is invisible to the scanner, even with a marketplace entry (that is the app's rule, not our choice).

`-p workbuddy` produces a complete package:

```
~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/
├── .codebuddy-plugin/plugin.json   team manifest
├── settings.json                   default agent (required for team type)
├── agents/*.md                     the six role definitions
├── avatars/*.png                   team + six role icons (persona-agnostic)
└── README.md                       shown on the expert detail page
```

Step-by-step install, the three-command self-check, when the app rescans (and how to force it), and how to open the first conversation: [WorkBuddy expert team: install and initialize](docs/workbuddy-setup.en.md).

Display works on two levels, which is where the naming systems land:

| Level | Fields | Shows |
|---|---|---|
| Team card | `displayName` + `profession` | 惊奇开发团队 |
| Member card | `members[].displayName` | 乔峰 |
| Member card | `members[].profession` | 交付总监（Lead）/ 产品经理（PM）/ … |

Note the team's `profession` must equal `displayName` (both are the team name) — that is a validation rule for `team` type. Roles only appear on members.

### Avatars: icons underneath, a portrait for the lead

The expert-pack spec suggests N+1 avatars for a team (one for the team, one per member), but it is not a hard check — `validate_expert.py` only inspects the top-level `avatar`, so a missing member image is not an error and the app falls back to a default. In other words: you can ship without them, you just look less like a team.

Seven personas × seven images = 49 portraits, which nobody will maintain, so this repo splits it in two:

| Layer | File | Varies by persona |
|---|---|---|
| Team card + six roles | `adapters/workbuddy/avatars/*.png` | No. Seven icons: hub, org tree, PRD sheet, design nib, layered architecture, gear, magnifier |
| Lead | `adapters/workbuddy/avatars/<persona>/amazing-dev-lead.png` | Yes. Qiao Feng, Bill Gates, Liu Bei, Song Jiang, Tang Sanzang, Grandmother Jia |

At install time the seven icons are copied first, then `avatars/<persona>/` is overlaid **by filename**. The `plain` persona has no characters at all and simply keeps the "Delivery Director" icon — which also proves the overlay is optional.

To fill in the remaining five members for a persona later (likely): drop `<agent-id>.png` into `avatars/<persona>/` — **no code change**, and any image you leave out falls back to the icon. The icons themselves are regenerable: `python bin/make-avatar-icons.py` (PIL at 4× supersampling, no SVG toolchain needed). Always 512×512, ≤500KB each.

The lead portraits are AI-generated illustrations, and the generator leaves a corner stamp plus the occasional stray line in the backdrop; `bin/fix-avatar-artifacts.py` patches those out with a diffusion solve (idempotent, no OpenCV). Skip this step when you swap in your own photo or artwork.

**The lead's title carries the persona name**, e.g. "Qiao Feng · Delivery Director (Lead)". The chat header resolves `profession ?? displayName` (one label only), while member task rows render name and profession separately, so both surfaces cannot be clean at once. The default favours the header; the cost is the persona name appearing twice in member rows. Set `LEAD_TITLE_WITH_NAME=0` in `adapters/workbuddy/meta.env` to prefer the rows instead. For `plain`, where the name *is* the role, the installer checks the prefix and skips it. Only **new conversations** pick this up.

Avatars are not part of template rendering (they are not `{{...}}` placeholders), so all seven personas share one `plugin.json`.

**Restart WorkBuddy after installing** — it scans the expert marketplace on startup only. Afterwards the team appears under 专家 in the left sidebar; open it and work, no need to name the lead.

The installer also registers `marketplace.json` (creating it in the app's own format when absent) and keeps a `.bak.<timestamp>` copy before changing it.

The traps in this area are written up in [WorkBuddy package pitfalls](docs/workbuddy-pitfalls.md) (Chinese). One-line summary: **the package belongs in `my-experts`, not `experts`, and the index must list it — the app enumerates the index, it does not walk the directory.** When the Expert Center is blank, read the three numbers on the `[CustomExpertRepo] scanCustomExperts` line in `daemon.log` before changing anything.

Four boundaries:

- **User scope only.** `-s project` fails loudly and `-p all -s project` skips it — files never land in the project root.
- **The package must be self-consistent**: `agents[]` in `plugin.json`, `agent` in `settings.json`, and the lead MD's `name` must all agree, or nothing loads. Generated files always agree; if you hand-edit, change all three.
- **Restart required**, no hot reload.
- **The script does not touch `installed_plugins.json`.** A bad write there breaks loading for *every* plugin; custom experts are discovered through the marketplace scan and do not need it.

### On opencode all six roles use "character name + role"

On the other three platforms all six roles use `amazing-dev-*` IDs. **opencode is the exception**: it has no separate display-name field — what you see in the UI *is* the agent ID.

English IDs look bad in a GUI: the picker at the bottom says `amazing-dev-lead`, the Subagents panel says `amazing-dev-engineer: fix empty homepage`. Neither reads like a person.

A bare character name is not enough either — nobody knows what `乔峰` does. So the opencode adapter writes "character name + role" into `name`:

```
agent picker:    乔峰（Lead）
Subagents panel: 郭靖（Eng）: fix empty homepage
```

The six role tags: `Lead` / `PM` / `Design` / `Arch` / `Eng` / `QA`.

The price is that commands need the whole string (full-width parens, no quoting needed in bash):

```bash
opencode run --agent 乔峰（Lead） "write me a snake game"   # not --agent amazing-dev-lead
```

Three consequences:
- IDs change when you switch naming systems (`乔峰` → `Linus`), so old commands stop working — just reinstall
- `default_agent` must also hold the character name, and needs updating after a switch
- Only opencode works this way; the other three keep `amazing-dev-*`

Then just describe the work. The lead routes it:

```
"write me a snake game"        → fast mode: engineer + QA
"login is broken"              → bugfix: engineer fixes, QA regresses
"a task manager with login"    → full SOP: PRD → high-fidelity design → design review → architecture → code → test
"just review the architecture" → partial: architect only
```

**Preferring fast mode** is written into the prompt: most requests should never run the full SOP.

### UI work: wireframe → high-fidelity design → PM review

On the full SOP, when the requirement involves a user-facing interface (web pages, an admin console, mobile / H5, desktop, mini program), the PM produces `docs/prd-prototype.html` alongside `docs/prd.md` — a single-file, zero-dependency, low-fidelity wireframe that opens by double-clicking:

- At least one screen per P0 interface, switched by tabs, each labelled with its requirement ID
- Tabs switch with plain HTML/CSS (no JS needed), and every screen carries interaction notes; clickable dialogs and validation are a bonus, not a requirement
- Greyscale placeholders, no high-fidelity visuals; lives in `docs/`, never in `src/`, and engineers treat it as a reference only
- CLI, library and backend-only work skips the prototype; the PRD states "no GUI in this requirement" explicitly

Before handing over the prototype, the PM runs a **consistency self-check**: source counts and names, fact ownership (which platforms support which capability) and header CTA hierarchy must agree across `prd.md`, `prd-prototype.html` and any supporting fact sheet; conflicts the PM cannot settle go into "open questions", and the lead spot-checks them before dispatching the designer.

Two more hand-offs follow the prototype:

1. **Designer** turns the low-fidelity prototype into a high-fidelity HTML design at `docs/ui-design.html` (default scope: P0 screens + key states + one design-spec page, target ≤ 1,500 lines): full color palette, type scale, spacing, radii and shadows, component states, responsive layouts, accessibility, a single zero-dependency file whose tabs work without JS. Before delivery the designer saves two shared check scripts and runs them: `docs/ui-design-check.mjs` → `docs/ui-design-check.txt` (heading jumps, dangling references, WCAG AA contrast, no-JS tabs, zero external requests) and `docs/ui-viewport-check.mjs` → `docs/ui-viewport-check.txt` (horizontal overflow at 320 / 360 / 390 / 768 / 1024 / 1440, header CTA visibility, per-screen headings; drives local Chrome / Edge over CDP, zero npm dependencies)
2. **PM** reviews it against the PRD and prototype and writes `docs/ui-design-review.md`: `REVIEW: PASS` makes it final; `REVIEW: CHANGES` lists only verifiable blockers (P2 suggestions go in a separate "not blocking this round" table and do not count against rounds), with at most 2 repair rounds. Re-reviews append an incremental verdict to the same file and re-run the same check script. Blockers rooted in the PRD or prototype are tagged `[upstream]`: the lead first has the PM fix the upstream docs and produce one merged change list, then sends the designer to fix everything in one pass. **A design that has not passed review is not final and cannot move on to architecture or code**

The architect maps screens to components and tasks from the final design, the engineer restores visuals and interactions from it, and QA uses it as the acceptance baseline for P0 screens; when the design or prototype conflicts with the PRD, the PRD wins. A UI requirement without the prototype counts as an incomplete PRD, and one without a passed final design is stopped by the design-review gate — the lead sends it back to the owner. Pure front-end apps with two or more screens or routes (login, list, stats) still take the full SOP and get both hand-offs; only single-screen quick-mode work skips the PRD and this rule.

### Testing and context: keep QA from becoming the slowest leg

A session review found QA's two active rounds took 74 minutes, 89% of it waiting on the model — 91 minutes including the wait for the engineer's fixes — each step slows down as the context grows (300k+ steps routinely take 20–60 seconds), while QA rewrote checks the project already covered, deleted its scripts afterwards, and rebuilt everything in round 2 on top of round 1's entire history. The rules now shorten that chain:

- **Engineer runs first**: before delivery, run the project's `check` / `test` scripts and `docs/ui-viewport-check.mjs`, and record commands and results in `docs/impl-notes.md`; responsive overflow no longer waits for QA's first browser measurement
- **QA reuses before writing**: run the project's own checks once and record them; write independent verification only for uncovered risks (viewport geometry, HTTP boundaries, config mutations, key interactions). Custom scripts live in `docs/qa/`, at most 3 scripts / 15KB per round, and round 2 only diffs them instead of rebuilding the harness
- **Round 2 runs in a fresh session**: the lead hands over a ≤ 50-line summary (changed files, bug IDs to regress, `docs/qa/` script paths, acceptance items) instead of continuing the round-1 session
- **Hard budgets**: QA round 1 ≤ 60 steps / ≤ 20 min / ≤ 40 Bash calls, round 2 ≤ 30 steps / ≤ 12 min; when the budget runs out, wrap up with "remaining risks"; at most 6 screenshots per round, viewport-only on changed or suspect screens
- **Report and doc caps**: `docs/test-report.md` ≤ 200 lines and round 2 only appends ≤ 40 lines of regression notes; PRD ≤ 300 lines, `docs/system_design.md` ≤ 800 lines; lead handoff packs ≤ 120 lines with paths plus section ranges instead of full-text dumps

### Installed but not taking effect?

Get the paths right first — this is the easiest thing to get wrong:

| Platform | User level | Project level |
|---|---|---|
| CodeBuddy | `~/.codebuddy/agents/` | `.codebuddy/agents/` |
| Claude Code | `~/.claude/agents/` | `.claude/agents/` |
| opencode | `~/.config/opencode/agents/` | `.opencode/agents/` |
| Codex | `~/.codex/agents/` (TOML) + `~/.codex/amazing-dev-lead.md` | `.codex/agents/` (needs `git init`) |
| omp | `~/.omp/agent/agents/` + `~/.omp/agent/amazing-dev-lead.md` | `.omp/agents/` + `.omp/amazing-dev-lead.md` |
| WorkBuddy | `~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/` (package must sit under my-experts) | not supported |

opencode has two traps, both hit in practice:

**1. The background service caches agent definitions.** opencode loads agents into a long-running service, so editing files does nothing until you restart it. Symptom: the file says wuxia, the agent still answers as sanguo.

```bash
opencode service restart
```

**2. `~/.opencode/agents/` overrides `~/.config/opencode/agents/`.** The former is what the project-level path `.opencode/agents` looks like under your home directory, and it wins. Leftover files there silently shadow the ones you just installed:

```bash
ls ~/.opencode/agents/ 2>/dev/null    # should be empty or absent
```

Move any `amazing-dev-*.md` out of it, then `opencode service restart`.

## Layout

```
personas/          seven naming systems: names and titles only, no methodology
  plain.yml
  wuxia.yml
  legend.yml
  sanguo.yml
  shuihu.yml
  xiyou.yml
  honglou.yml
roles/             six role methodologies: platform- and name-agnostic
adapters/          six platform adapters
  <platform>/
    meta.env         target directory (user / project)
    frontmatter.txt  per-role frontmatter, split by ###
    orchestration.md lead's platform mechanism section
    collab.md        members' reporting contract
    plugin.json      workbuddy only: expert package manifest with names and roles
bin/
  install.sh       bash renderer
  install.ps1      PowerShell renderer
tests/
  ui-design-check/    regression tests for the shared static design check (node tests/ui-design-check/run.mjs)
  ui-viewport-check/  regression tests for the viewport geometry check (node tests/ui-viewport-check/run.mjs; needs local Chrome / Edge)
  install/            installer smoke tests for install.sh and install.ps1 (node tests/install/run.mjs)
```

Render rule: **lead = frontmatter + orchestration + roles/lead**, **member = frontmatter + roles/x + collab**. Placeholders like `{{lead.name}}` are substituted at render time.

## Adding a naming system

Copy `personas/plain.yml`, change `id` and the six members' `name` / `profession` / `note` / `catchphrase`, save as `personas/<id>.yml`, then `./bin/install.sh -P <id>`. No need to touch `roles/` or `adapters/`.

`catchphrase` is required — the installer checks all six members before rendering and exits with an error if any is missing.

## Why not 6 × 7 × 6 = 252 files

Because nobody would dare edit it the next day. Each layer has one job: change methodology in `roles/`, add names in a `personas/*.yml`, add a platform under `adapters/`. Combinations come from rendering, not copying.

## Docs

- [Claude Code: known cases and recommended usage](docs/claude-code-notes.en.md): the difference between `--agent` and `@agent-` dispatch, two real failures (a reply that never arrives, a run mode authorized on the user's behalf), and a four-step triage list.
- [omp: usage and known cases](docs/omp-notes.en.md): the lead injected with `--append-system-prompt`, the five named task agents, why the global `APPEND_SYSTEM.md` is not used, a first run that skipped the PRD, and a triage list.
- [WorkBuddy expert team: install and initialize](docs/workbuddy-setup.en.md): install command and package layout, a three-command self-check, when the app rescans, how to open the first conversation, switching personas, and uninstalling.
- [WorkBuddy package pitfalls](docs/workbuddy-pitfalls.en.md): triage tree for an empty Expert Center, the hard constraints between manifest fields, and the two-layer avatar scheme. Every entry ships a runnable check.
- [2026-12-12 implementation review](docs/REVIEW-2026-12-12.html): six defects fixed, every naming system scored. Single-page HTML, prints to A4.

## Disclaimer

Historical figures and fictional characters are used purely as role labels. No affiliation, authorization or endorsement by those individuals, their estates, or any rights holder is implied. `wuxia` names originate from Mr. Jin Yong's novels and are used only as workplace analogies.

## License

MIT
