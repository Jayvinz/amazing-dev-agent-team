# WorkBuddy expert packages: field notes

[中文版](workbuddy-pitfalls.md) · English

> 2026-12-13. This document is about one thing only: **the package is obviously correct, so why doesn't WorkBuddy's Expert Center show it?**
> Every entry is written as symptom → root cause → check → fix, and every check is a command you can actually run, not a guess.

> The happy path — install, self-check, restart, first conversation — lives in [WorkBuddy expert team: install and initialize](workbuddy-setup.en.md). This page is only for what is still wrong after that.

WorkBuddy and CodeBuddy share a kernel (`TeamCreate` / `Agent` / `SendMessage` / `TaskList`), but WorkBuddy is pickier than the other five platforms when it comes to installing a package: **the others only look at files, WorkBuddy looks at a market structure with an index.** On the other five, a bad install at worst means one agent is missing. On WorkBuddy, a bad install means the entire Expert Center is blank.

---

## 0. Start with this decision tree

When the Expert Center does not show the team, work through this in order instead of changing things and hoping:

```bash
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -3
```

| Log line | Meaning | Go to |
|---|---|---|
| `done experts=0 hits=0` | No entry in the index, or the index file does not exist | §2 |
| `experts=1 hits=0 misses=1` | There is an entry, but the directory or manifest failed to parse | §3 |
| `experts=1 hits=1` | The package was found and parsed successfully | §4 |
| The line is absent entirely | The app has not scanned yet | Restart WorkBuddy |

The three numbers: `experts` is the number of entries in the index, `hits` the number that parsed successfully, `misses` the number that failed. **Read that line before touching anything** — it saves most of the detours.

---

## 1. The package must go under `my-experts`, not `experts`

**Symptom**: the package is structurally complete and the official validator says `✅ valid`, yet the Expert Center is still empty.

**Root cause**: there are two similarly named markets under `~/.workbuddy/plugins/marketplaces/` with completely different roles:

| Directory | Who uses it | What goes there |
|---|---|---|
| `experts` | built-in / official experts (`source=builtin`, with a `marketExpertId`) | experts the app downloaded itself |
| `my-experts` | user-defined experts (`CustomExpertRepo`) | packages we wrote ourselves |

The custom expert repo **does not** go through the `known_marketplaces.json` registry; it reads `my-experts/.codebuddy-plugin/marketplace.json`, enumerating its `plugins[]` one by one. Therefore:

- put it in `experts/` → it is treated as an official market package, we do not have those identity fields, and it is **silently ignored**;
- put it in `my-experts/` but with no entry in the index → `scanCustomExperts` reads an empty array and returns immediately, so it is **never scanned**;
- both correct → `hits=1`.

**Check**: in the app source, the first statement of `CustomExpertRepo.scanCustomExperts()` reads `plugins` from `marketplace.json`, and `!Array.isArray(o) || o.length === 0` returns `[]` immediately. **It does not walk directories.** A package present on disk with no index entry is equivalent to not being installed.

**Fix**: the location is fixed:

```
~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team/
```

### Trap: do not trust `known_marketplaces.json`

`~/.workbuddy/plugins/known_marketplaces.json` contains only `experts` (`type: directory`) and **no `my-experts`**. It is very tempting to conclude "then let's put it in experts" — I did exactly that once and made things worse: before, at least `hits=1`; after the move, it was not even scanned.

`my-experts` being absent from the registry is **normal**; it uses a different channel. **Do not hand-edit `known_marketplaces.json`.**

---

## 2. The index file is not in the market root

**Symptom**: you hand-write an entry into `~/.workbuddy/plugins/marketplaces/my-experts/marketplace.json`, restart, still empty.

**Root cause**: the path is one level deeper than you think:

```
~/.workbuddy/plugins/marketplaces/my-experts/.codebuddy-plugin/marketplace.json
                                        ^^^^^^^^^^^^^^^^^
```

It mirrors the in-package `.codebuddy-plugin/plugin.json`.

**Entry format** (`source` is relative to the market root, not to `.codebuddy-plugin/`):

```json
{
  "name": "my-experts",
  "description": "my-experts marketplace (auto-generated)",
  "plugins": [
    {
      "name": "amazing-dev-team",
      "source": "./plugins/amazing-dev-team",
      "description": "A multi-role software delivery team: PRD, architecture, code, tests. Lead orchestrates only.",
      "version": "1.0.0"
    }
  ]
}
```

**Fix**: the installer creates the index in this format when it is missing (`register_workbuddy_marketplace`). This step is not optional — without `marketplace.json` the app reports `experts=0`, the UI is blank, and **nothing errors out**; only one line lands in the log.

### Trap: inserting into an empty array leaves a trailing comma

When inserting the first entry into `"plugins": []`, a stray `,` at the end makes the JSON invalid and the whole market unreadable. The app has `repairJsonTrailingCommas` as a fallback, but do not rely on it — check whether the array is empty before deciding whether to add a comma.

---

## 3. Inconsistent manifest fields cause a silent skip

**Symptom**: `hits=0 misses=1`, a single warn line in the log, no feedback in the UI.

**Root cause**: `plugin.json` uses the v2.0 structure and the fields constrain each other. Four places must all point at the same agent ID:

```
plugin.json  path inside agents[]              → agents/amazing-dev-lead.md
plugin.json  agentName / teamInfo.leadAgent    → amazing-dev-lead
settings.json  agent                           → amazing-dev-lead
lead MD frontmatter  name                      → amazing-dev-lead
```

If any one of them disagrees, the package is not loaded.

### Rules where the validator fails loudly

| Rule | Detail |
|---|---|
| the team's `profession` **must equal** `displayName` | both are the team name; roles only appear on `members[]` |
| `members[]` must contain `role: "lead"` | the lead has to be listed among the members too |
| `teamInfo.memberAgents` must **not** contain the lead | including it is an error, not a warning |
| `settings.json` `agent` must equal `plugin.json` `agentName` | the team type requires `settings.json` |
| every path in `agents[]` must actually exist | an empty array or a wrong path is an error |

### Rules that fail silently and cost you hours

- `tags` must have exactly 3 entries and `quickPrompts` exactly 3; `defaultInitPrompt` must match the first `quickPrompts` entry;
- `categoryId` uses the numbered form such as `02-Engineering`; a typo does not error, the package just loses its category;
- **member avatars are not a hard requirement.** `validate_expert.py` only checks the top-level `avatar` (warns when a value is present but the file is missing); `members[].avatar` is not validated at all, and the app falls back to a default image. So "avatars not configured" never causes a blank Expert Center — do not investigate in that direction.
- **the chat header shows `profession`, not `displayName`.** The app's identity snapshot rule is
  `name = profession ?? displayName` (for non-team-member identities), so if the character name only lives in `displayName`, the conversation header shows nothing but "交付总监（Lead）". To show the character name you must fold it into `members[0].profession`, as in `乔峰 · 交付总监（Lead）`. See the trap below.

**Fix**: use the official validator instead of eyeballing the fields:

```bash
# the validator wants a Windows path, and do not feed the /c/... expansion of ~ to python
cd ~/.workbuddy/plugins/cache/workbuddy-builtin/skill-expert-manager
V=$(ls -d */ | tail -1)          # take the newest version; avoid globs, they expand into multiple script args
python "$V/scripts/validate_expert.py" \
  "$(cygpath -w ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team)"
```

It also checks "is this under `my-experts/plugins`", which corroborates the log: validator complains about the path and the log says `experts=0` — same problem.

For isolation testing point `WORKBUDDY_CONFIG_DIR` at a temporary directory; do not keep experimenting against your real config.

### Trap: the character name is configured, the header still shows only the role

**Symptom**: the expert card lists the member as "乔峰", but the moment you open a chat the header label says "交付总监（Lead）".

**Root cause**: this is how the app computes the identity snapshot (`buildExpertAssistantDisplaySnapshot` in `app.asar`):

```js
_e = (identityVariant === 'team-member' || expertSource === 'enterprise')
       ? (name ?? profession)
       : (profession ?? name)          // ← ordinary experts (including the lead) take this branch
```

In other words: **on the lead's side `profession` wins over `displayName`**; only spawned team members (`identityVariant === 'team-member'`) use the character name first. The official "software development team" behaves the same way — its header has always said "交付总监". It is not refusing to show a name; it has no name to show.

**Check** (no guessing, read the persisted snapshot):

```bash
python -c "
import json,glob,os
for f in sorted(glob.glob(os.path.expanduser('~/.workbuddy/assistant-display/*.json')),
                key=os.path.getmtime)[-3:]:
    d=json.load(open(f,encoding='utf-8'))['snapshots'][-1]['assistantDisplay']
    print(os.path.basename(f)[:8], '|', d.get('name'), '|', d.get('profession'), '|', d.get('expertId'))
"
```

If `name` and `profession` are identical, you are on the `profession ?? name` branch.

**Fix**: fold the character name into `members[0].profession` (`乔峰 · 交付总监（Lead）`).
Do not touch `displayName` — it drives the expert card and the member list, and changing it there does nothing.
Also note that in the `plain` naming system the character name *is* the role ("交付总监"), so folding would produce "交付总监 · 交付总监（Lead）". The installer therefore has a prefix check: **if `profession` already starts with the character name, do not fold**.

Only **new sessions** pick this up: old sessions already have a persisted snapshot, and `canUpgradeAssistantDisplaySnapshot` requires the same `expertId` plus a new snapshot with `resolution=resolved`; provisional old values stick around forever.

#### But this costs something (you must know)

The same identity has **two resolution paths** in the app, with opposite precedence:

| Path | Used by | `name` value |
|---|---|---|
| `buildExpertAssistantDisplaySnapshot` (persisted snapshot) | conversation header, single label | `profession ?? displayName` |
| `toConversationAssistantDisplay` (live) | member task rows, sub-agent conversations, two labels | `name` and `profession` rendered independently |

Therefore:

- character name only in `displayName` → member row reads nicely as "交付总监（Lead） 乔峰", but the header shows only the role;
- character name folded into `profession` → header reads nicely as "乔峰 · 交付总监（Lead）", but the member row becomes "乔峰 · 交付总监（Lead） 乔峰", repeating once.

**You cannot make both surfaces clean at the same time.** This is not a packaging bug; it is two paths contradicting each other. The repo defaults to the former (`LEAD_TITLE_WITH_NAME=1`, the header shows a person); if you care more about clean member rows, set it to `0` in `adapters/workbuddy/meta.env` and reinstall — the header goes back to showing only the role.

---

## 4. `hits=1` and still invisible

The log says `experts=1 hits=1 misses=0`, so the package was found and parsed. The problem is not the package; in order of likelihood:

1. **Scan timing.** Scanning happens **at startup**, plus on events such as session end — it is **not a file watcher**. Install without restarting and not even a new log line appears. Check whether the timestamp on that line is after you installed.
2. **Where you are looking.** Custom and official experts live in different lists; if the UI has "All / Mine" tabs, a custom package is under "Mine".
3. In rare cases it is UI caching; one restart fixes it.

---

## 5. Avatars: N+1 is a recommendation, not a validation

The spec suggests N+1 images for a Team (the team plus each member), 512×512, ≤500KB each. But as §3 says, a missing member avatar errors nothing.

Seven naming systems × seven images = 49 images, which is unmaintainable, so this project uses two layers:

- `avatars/*.png`: seven **role-designed, naming-system-agnostic** icons (team hub / orchestration tree / PRD document / design nib / layered architecture / gear / magnifier);
- `avatars/<persona>/amazing-dev-lead.png`: overrides only the lead — one portrait per persona for the six systems that have characters; `plain` has no characters and keeps the icon.

The installer copies the icons first, then overwrites by filename, **falling back to the icon for anything missing**. So adding the remaining five member portraits later needs no code change: drop `<agent-id>.png` into the right persona directory.

Avatars do not participate in `{{...}}` rendering; all seven systems share a single `plugin.json`.

---

## 6. The Windows scripting layer

Unrelated to expert packages, but they trip you up every single time:

| Symptom | Cause | Fix |
|---|---|---|
| `cmd.exe` fails to parse an `if(...)` block | the `.cmd` was stored as LF by git | `*.cmd -text` in `.gitattributes` (keep CRLF) |
| PowerShell 5.1 mangles Chinese text | the `.ps1` lost its UTF-8 BOM | `*.ps1 text eol=crlf` plus write the file with a BOM |
| gitattributes added but no effect | **the last matching rule wins**; a generic `* text=auto` after the specific rule overrides it | generic rules first, specific rules after |
| Chinese replaced inside a script turns to mojibake | double transcode through GBK under bash | use `\u` escapes or handle bytes with python |
| `git push` fails with a schannel handshake error | the default TLS backend on Windows | `git -c http.sslBackend=openssl push` |

Also, `git push -q -c k=v` is wrong — `-c` is a git option and must come before the subcommand: `git -c k=v push`.

---

## 7. Two hard constraints in platform semantics

- **"The lead does not write code" can only be enforced by the prompt.** opencode can deny write/edit via `permissions`; WorkBuddy / CodeBuddy / Claude have no equivalent, so it can only be spelled out in the lead's MD and trusted to the model. That is a capability gap, not implementation laziness.
- **There is no project scope.** WorkBuddy expert packages can only be installed at user level, and `-s project` must error rather than quietly land in the project root — otherwise files get scattered into the repo.

---

## Appendix: one complete self-check

Run it in one go, doing all path handling in python — under Git Bash `~` expands to `/c/...`, and feeding that to python reports "file not found":

```bash
python - <<'PY'
import json, io, os
base = os.path.expanduser('~/.workbuddy/plugins')
pkg  = os.path.join(base, 'marketplaces/my-experts/plugins/amazing-dev-team')
idx  = os.path.join(base, 'marketplaces/my-experts/.codebuddy-plugin/marketplace.json')

print('1. package files :', sorted(os.listdir(pkg)))
print('2. index         :', [x['name'] for x in json.load(io.open(idx, encoding='utf-8'))['plugins']])

pj = json.load(io.open(os.path.join(pkg, '.codebuddy-plugin/plugin.json'), encoding='utf-8'))
st = json.load(io.open(os.path.join(pkg, 'settings.json'), encoding='utf-8'))
print('3. the three IDs :', pj['agentName'], '/', pj['teamInfo']['leadAgent'], '/', st['agent'])
print('4. avatars       :', sorted(os.listdir(os.path.join(pkg, 'avatars'))))
PY
```

Healthy output (the only correct shape):

```
1. package files : ['.codebuddy-plugin', 'README.md', 'agents', 'avatars', 'settings.json']
2. index         : ['amazing-dev-team']
3. the three IDs : amazing-dev-lead / amazing-dev-lead / amazing-dev-lead
4. avatars       : ['amazing-dev-architect.png', ..., 'team.png']
```

The three IDs must be **exactly identical**; any difference is the §3 problem.

Then run the official validator and confirm on the app side:

```bash
cd ~/.workbuddy/plugins/cache/workbuddy-builtin/skill-expert-manager
V=$(ls -d */ | tail -1)
python "$V/scripts/validate_expert.py" \
  "$(cygpath -w ~/.workbuddy/plugins/marketplaces/my-experts/plugins/amazing-dev-team)"
# expect: ✅ Expert package is valid!

# check this line after restarting WorkBuddy
grep '\[CustomExpertRepo\]' ~/.workbuddy/logs/daemon.log | tail -2
# expect: scanCustomExperts: done experts=1 hits=1 misses=0
```
