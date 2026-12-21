# WorkBuddy expert team: install and initialize

English · [中文](workbuddy-setup.md)

This page covers getting it installed and getting it open. When it installs but never appears, or appears but does nothing, read [WorkBuddy package pitfalls](workbuddy-pitfalls.en.md) instead.

WorkBuddy is not like the other platforms: dropping a few `.md` files into `agents/` is not enough. It wants an **expert package** — manifest, settings, avatars, six agent files, plus one entry in a marketplace index. Miss any of those and the Expert Center stays empty.

## Prerequisites

| Item | Requirement |
|---|---|
| WorkBuddy | Desktop app, with a working Expert Center |
| Install scope | **User level only.** Expert packages have no project-level location; `-s project` errors out. That is the app's rule, not ours |
| Shell | bash on macOS / Linux; on Windows either Git Bash or PowerShell |

## 1. Install

```bash
./bin/install.sh -p workbuddy
```

```powershell
.\bin\install.ps1 -Platform workbuddy
```

The default naming system is **`wuxia`**. Pick another with `-P legend`, `-P plain`, and so on — the README lists all seven.

It prints where it wrote (paths are expanded by your shell; `~` below stands for your home directory):

```
[workbuddy] persona=wuxia scope=user -> ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/agents
  wrote .../agents/amazing-dev-lead.md
  wrote .../agents/amazing-dev-product-manager.md
  ...
  wrote .../.codebuddy-plugin/plugin.json
  wrote .../settings.json
  wrote .../avatars/ (7 icons + 1 persona override(s))
  wrote .../README.md
  marketplace: already registered      # first install says "created my-experts index with amazing-dev-team"
```

### What actually got written

```
~/.workbuddy/plugins/marketplaces/my-experts/
├── .codebuddy-plugin/marketplace.json          ← the index; needs an amazing-dev-team entry
└── plugins/amazing-dev-team/
    ├── .codebuddy-plugin/plugin.json           ← manifest: six agents, team info, display names, prompts
    ├── settings.json                           ← {"agent": "amazing-dev-lead"}
    ├── agents/                                 ← the lead plus five members, fully rendered
    ├── avatars/                                ← team image + six role icons, lead overridable per persona
    └── README.md                               ← shipped into the package, shown on the detail page
```

Two things worth knowing up front:

- **The location must be `my-experts`, never `experts`.** The latter holds official experts; our package lacks that identity, so it is silently ignored there.
- **The index must contain an entry.** The app walks `plugins[]` in `marketplace.json` and **does not scan directories**. A package on disk with no index entry is not installed.

## 2. Self-check before opening the app

Three steps, all in a terminal, none of them depend on the UI:

```bash
# 1. the package should hold exactly these five items (-A matters: .codebuddy-plugin is hidden)
ls -A ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/

# 2. the index should list amazing-dev-team
python -c "import json,os;print([p['name'] for p in json.load(open(os.path.expanduser('~/.workbuddy/plugins/marketplaces/my-experts/.codebuddy-plugin/marketplace.json'),encoding='utf-8'))['plugins']])"

# 3. the three IDs must match exactly
python -c "
import json,os
b=os.path.expanduser('~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team')
pj=json.load(open(os.path.join(b,'.codebuddy-plugin/plugin.json'),encoding='utf-8'))
st=json.load(open(os.path.join(b,'settings.json'),encoding='utf-8'))
print(pj['agentName'],'/',pj['teamInfo']['leadAgent'],'/',st['agent'])"
```

Expected:

```
.codebuddy-plugin
README.md
agents
avatars
settings.json
['amazing-dev-team']
amazing-dev-lead / amazing-dev-lead / amazing-dev-lead
```

If any of the three is not `amazing-dev-lead`, expect strange UI behaviour (members not attaching, an empty card). That is section 3 of the pitfalls doc.

## 3. Initialize: let the app see it

**Right after installing, the Expert Center may still be empty: the list waits for the next scan.** A restart triggers one immediately and is the fastest route; without a restart the app rescans periodically anyway (measured at 5–10 minute intervals on this machine). You do not need to quit the app to install — write the files, then wait for a scan or restart.

Once it has scanned, confirm the result:

```bash
grep '\[CustomExpertRepo\].*done' ~/.workbuddy/logs/daemon.log | tail -1
# expected: scanCustomExperts: done experts=1 hits=1 misses=0
```

`experts` is the number of index entries, `hits` parsed successfully, `misses` failed. Anything other than `hits=1` means stop looking at the UI and walk the decision tree in the pitfalls doc.

Then open it:

1. **Experts** in the left sidebar
2. Under the **Engineering** category, find **Amazing Dev Team**
3. The card should show the lead's character name and the five members
4. **Enter from the card.** An already-running conversation will not switch personas; start a new one.

### How to start the first conversation

The card ships ready-made example requests (`defaultInitPrompt` and `quickPrompts` in `plugin.json`, e.g. "Build me a small task manager with login"); edit one into your own request. **Switch the workspace to your project directory before sending**, or the output lands in the default space.

Three habits decide whether the first run goes well:

| Do this | Why |
|---|---|
| State the request; do not ask "what can you do" | The lead has no introduction mode — your first sentence is treated as the assignment |
| Give scope and constraints once (language, targets, tests or not) | The workflow is chosen from that sentence; a wrong call poisons everything after it |
| Say "run continuously" for long work, or wait to be asked | Standard SOP asks about run mode in round one — do not be vague on your side too |

### What happens in round one

- **Standard SOP** (multi-module / cross-platform / front-end plus back-end): the lead classifies the workflow, asks for the run mode and completion level (`L1 runs` / `L2 deliverable` / `L3 shippable`), then dispatches PM (for UI work: the designer produces the high-fidelity design, PM reviews it to `REVIEW: PASS`), architect, engineer and QA in order.
- **Quick mode** (single page, small tool): no mandatory mode question; engineer plus QA directly.
- Every member writes to disk: `docs/prd.md`, `docs/system_design.md`, `docs/impl-notes.md`, `docs/test-report.md` (QA's custom verification scripts live in `docs/qa/` and are reused on round 2); UI work also gets `docs/prd-prototype.html`, `docs/ui-design.html`, `docs/ui-design-check.txt` backed by the shared `docs/ui-design-check.mjs`, `docs/ui-viewport-check.txt` backed by the shared `docs/ui-viewport-check.mjs`, and `docs/ui-design-review.md`; orchestration state lives in `docs/team/<project>/tasks.md`.

**Judge by the files, not by what it says.** "Done" with an empty `docs/` is not done.

### Knobs that save context

The longer the context, the slower every model round-trip gets (300k+ steps routinely take 20–60 seconds). Most of a session's fixed startup cost is MCP servers, tool definitions and skills, so for plain front-end or static-site work:

- Switch off connectors and skills unrelated to the task; a fresh session starts tens of thousands of tokens lighter
- Delegate broad reading to subagents (they start at roughly 30k tokens) and keep only summaries in the main session
- Mechanical verification (batch screenshots, running checks) can use a faster model or lower reasoning effort
- The roles already carry the limits: handoff packs ≤ 120 lines, QA round 2 in a fresh session, verification scripts kept in `docs/qa/` and reused, report ≤ 200 lines

### A ten-minute smoke test

Before pointing it at a real project, verify the chain with one sentence:

> Produce an architecture design for this project. Write it to disk only, no code changes.

That is the "partial workflow" path: architect only, producing `docs/system_design.md`. If that file appears, the package, the dispatch and the on-disk artifacts all work.

## 4. Switch naming system

```bash
./bin/install.sh -p workbuddy -P legend
```

Reinstalling overwrites same-named files; avatars are overlaid by filename. The team image and the six role icons are naming-agnostic; the lead becomes the persona portrait in systems that have characters (`avatars/legend/amazing-dev-lead.png` and friends). `plain` has no characters and keeps the icon.

Wait for the next scan (or restart), then **open a new conversation** for it to apply. An existing conversation already has the old prompt in context; rewriting the file does not change it.

## 5. Upgrade

```bash
cd /path/to/amazing-dev-agent-team
git pull
./bin/install.sh -p workbuddy
```

Then wait for the next scan (or restart) and open a new conversation. The package's `version` field is for the app; the installer does no version comparison, it just overwrites same-named files. **Upgrading is reinstalling.**

## 6. Uninstall

```bash
./bin/install.sh -p workbuddy -u
```

It removes the six agents, `plugin.json`, `settings.json`, `README.md`, `avatars/*.png`, then `rmdir`s the directories it emptied, **and drops the `amazing-dev-team` entry from the marketplace index** (after backing the index up beside it as `marketplace.json.bak.<timestamp>`).

Two notes:

- It deletes only what it generated. Files you added by hand keep the directory non-empty, so `rmdir` skips it and nothing of yours is lost.
- It never touches your project code or anything under `docs/`.

## 7. Still invisible?

Do not guess — read this one log line first:

```bash
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -3
```

| Log | Meaning | Go to |
|---|---|---|
| no such line at all | the app never scanned | restart WorkBuddy |
| `experts=0 hits=0` | no index entry | [pitfalls · index](workbuddy-pitfalls.en.md#2-the-index-file-is-not-in-the-market-root) |
| `experts=1 hits=0 misses=1` | manifest failed to parse | [pitfalls · manifest fields](workbuddy-pitfalls.en.md#3-inconsistent-manifest-fields-cause-a-silent-skip) |
| `experts=1 hits=1` but no UI | scanned fine, UI not refreshed | [pitfalls · hits=1](workbuddy-pitfalls.en.md#4-hits1-and-still-invisible) |
