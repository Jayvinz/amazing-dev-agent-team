#!/usr/bin/env bash
# amazing-dev-team installer
# Renders a persona + a platform adapter into the platform's agent directory.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROLES="amazing-dev-lead amazing-dev-product-manager amazing-dev-designer amazing-dev-architect amazing-dev-engineer amazing-dev-qa-engineer"
ALL_PLATFORMS="codebuddy claude opencode codex workbuddy omp"

PLATFORM="${AST_PLATFORM:-all}"
# The shipped default; --list marks this one, not whatever the env happens to say.
DEFAULT_PERSONA=wuxia
PERSONA="${AST_PERSONA:-$DEFAULT_PERSONA}"
SCOPE="user"
DRY_RUN=0
UNINSTALL=0
CUSTOM_DIR=""

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '%s\n' "$*"; }

# Staging dir for the two-phase write; removed on any exit so a failed run
# never leaves stray files behind. Uses rm -f + rmdir rather than rm -rf so
# sandboxed shells that block recursive deletes can still run the installer.
staged=""
cleanup_staged() {
  [ -n "$staged" ] && [ -d "$staged" ] || return 0
  # The staged files are whatever the adapter emits (.md or .toml), all flat
  # and created by this script, so clear the whole directory before rmdir.
  rm -f "$staged"/* 2>/dev/null || true
  rmdir "$staged" 2>/dev/null || true
}
trap cleanup_staged EXIT

usage() {
  cat <<'EOF'
amazing-dev-team installer

Usage: bin/install.sh [options]

  -p, --platform <name>   codebuddy | claude | opencode | codex | workbuddy | omp | all   (default: all)
  -P, --persona <name>    plain | wuxia | legend | sanguo | shuihu | xiyou | honglou  (default: wuxia)
  -s, --scope <scope>     user | project                              (default: user)
  -d, --dir <path>        explicit target directory (overrides scope)
  -n, --dry-run           print what would be written, write nothing
  -u, --uninstall         remove installed amazing-dev-*.md from the target
  -l, --list              list available personas and platforms
  -h, --help              this help

Environment variables (same meaning as the flags):
  AST_PLATFORM  AST_PERSONA  AST_SCOPE

Examples:
  bin/install.sh -p claude -P wuxia
  AST_PERSONA=legend bin/install.sh -p all
  bin/install.sh -p opencode -s project -P shuihu
  bin/install.sh -p codebuddy -u
EOF
}

need_value() {
  [ "$#" -ge 2 ] && [ -n "$2" ] || die "missing value for $1"
}

while [ $# -gt 0 ]; do
  case "$1" in
    -p|--platform) need_value "$@"; PLATFORM="$2"; shift 2 ;;
    -P|--persona)  need_value "$@"; PERSONA="$2";  shift 2 ;;
    -s|--scope)    need_value "$@"; SCOPE="$2";    shift 2 ;;
    -d|--dir)      need_value "$@"; CUSTOM_DIR="$2"; shift 2 ;;
    -n|--dry-run)  DRY_RUN=1; shift ;;
    -u|--uninstall) UNINSTALL=1; shift ;;
    -l|--list)     LIST=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

if [ "${LIST:-0}" = "1" ]; then
  say "personas:"
  for f in "$REPO_ROOT"/personas/*.yml; do
    id="$(basename "$f" .yml)"
    zh="$(awk -F'"' '/^  zh:/{print $2; exit}' "$f")"
    mark=""
    [ "$id" = "$DEFAULT_PERSONA" ] && mark="  (default)"
    say "  $(printf '%-10s' "$id") $zh$mark"
  done
  say ""
  say "platforms:"
  for p in $ALL_PLATFORMS; do
    say "  $p"
  done
  exit 0
fi

PERSONA_FILE="$REPO_ROOT/personas/$PERSONA.yml"
[ -f "$PERSONA_FILE" ] || die "unknown persona: $PERSONA (see --list)"

ROLE_KEYS="lead pm designer architect engineer qa"

# Read every persona field in one awk pass as key<TAB>value lines. A single
# pass (instead of one fork per field) keeps an install fast on Windows and
# keeps render() and the ps1 installer in lockstep.
PLACEHOLDERS="$(awk '
  /^  [a-z]+:[ \t]*$/ { cur=substr($0,3); sub(/:.*/,"",cur); next }
  /^    [a-z_]+:/ {
    line=$0; sub(/^    /,"",line)
    k=line; sub(/:.*/,"",k)
    if (k != "name" && k != "profession" && k != "name_en" && k != "profession_en" && k != "catchphrase") next
    v=line; sub(/^[^:]*:[ \t]*/,"",v)
    gsub(/^"|"$/,"",v)
    print cur "." k "\t" v
  }
' "$PERSONA_FILE")"

LEAD_NAME=""; LEAD_PROF=""; LEAD_NAME_EN=""; LEAD_PROF_EN=""
while IFS=$'\t' read -r _k _v; do
  case "$_k" in
    lead.name) LEAD_NAME="$_v" ;;
    lead.profession) LEAD_PROF="$_v" ;;
    lead.name_en) LEAD_NAME_EN="$_v" ;;
    lead.profession_en) LEAD_PROF_EN="$_v" ;;
  esac
  case "$_k" in
    *.catchphrase)
      # Every persona must supply a catchphrase; an empty one would break the quote block.
      [ -n "$_v" ] || die "persona $PERSONA is missing members.${_k%.catchphrase}.catchphrase"
      ;;
  esac
done <<< "$PLACEHOLDERS"

[ -n "$LEAD_NAME" ] || die "persona $PERSONA is missing members.lead.name"
for _r in $ROLE_KEYS; do
  case "$PLACEHOLDERS" in
    *"$_r.catchphrase"$'\t'*) ;;
    *) die "persona $PERSONA is missing members.$_r.catchphrase" ;;
  esac
done

# Replace {{role.field}} placeholders in one awk pass. lead.title / lead.title_en
# are computed per platform by compute_lead_title and appended on each call.
# index()-based replacement keeps every value literal (no regex escapes).
render() {
  printf '%s' "$1" | AST_PLACEHOLDERS="$PLACEHOLDERS"$'\n'"lead.title"$'\t'"$LEAD_TITLE"$'\n'"lead.title_en"$'\t'"$LEAD_TITLE_EN" awk '
    BEGIN {
      n = split(ENVIRON["AST_PLACEHOLDERS"], lines, "\n")
      for (i = 1; i <= n; i++) {
        t = index(lines[i], "\t")
        if (t > 0) { k[++m] = substr(lines[i], 1, t - 1); v[m] = substr(lines[i], t + 1) }
      }
    }
    {
      line = $0
      for (i = 1; i <= m; i++) {
        needle = "{{" k[i] "}}"
        while ((p = index(line, needle)) > 0)
          line = substr(line, 1, p - 1) v[i] substr(line, p + length(needle))
      }
      print line
    }
  '
}

# WorkBuddy resolves the assistant identity along two paths, and they disagree:
#
#   conversation header (snapshot):  name = profession ?? displayName   ← 只有一个标签
#   member / sub-agent rows (live):  name 与 profession 各自独立渲染     ← 两个标签
#
# 所以主理人的花名只在 displayName 里时，头部只剩「交付总监（Lead）」；而一旦把花名并进
# profession，成员行的两个标签里那个 name 也还是花名，读起来会重复一次。两个界面无法同时
# 干净，只能选一个。默认选「头部看得到人」（LEAD_TITLE_WITH_NAME=1）；
# 更在意成员行干净就把 meta.env 里那行改成 0，头部退回只显示职位。
#
# 岗位标签必须是 adapter 自己的（LEAD_TITLE_*），不能用 persona 的 profession：后者是
# 世界内身份（丐帮帮主），拼上去会把「交付总监」整个挤掉。
# 花名已经是职位本身时（plain 的「交付总监」）不重复拼接。
compute_lead_title() {
  local meta="$REPO_ROOT/adapters/$1/meta.env" base base_en with_name
  base="$(grep '^LEAD_TITLE_ZH=' "$meta" 2>/dev/null | cut -d= -f2- || true)"
  base_en="$(grep '^LEAD_TITLE_EN=' "$meta" 2>/dev/null | cut -d= -f2- || true)"
  with_name="$(grep '^LEAD_TITLE_WITH_NAME=' "$meta" 2>/dev/null | cut -d= -f2- || true)"
  [ -n "$base" ] || base="$LEAD_PROF"
  [ -n "$base_en" ] || base_en="$LEAD_PROF_EN"
  [ -n "$with_name" ] || with_name=1
  LEAD_TITLE="$base"
  LEAD_TITLE_EN="$base_en"
  if [ "$with_name" != "0" ]; then
    case "$base" in "$LEAD_NAME"*) ;; *) LEAD_TITLE="$LEAD_NAME · $base" ;; esac
    case "$base_en" in "$LEAD_NAME_EN"*) ;; *) LEAD_TITLE_EN="$LEAD_NAME_EN · $base_en" ;; esac
  fi
}

# Pull one agent's frontmatter block out of frontmatter.txt.
frontmatter_for() {
  local file="$1" want="$2"
  awk -v want="$want" '
    /^### / { cur=substr($0,5); sub(/[ \t]+$/,"",cur); next }
    cur==want { print }
  ' "$file"
}

# Custom experts live in marketplaces/my-experts and are scanned through a
# dedicated channel, not through known_marketplaces.json: the app's
# CustomExpertRepo reads that directory's marketplace.json plugins[] directly
# (`[CustomExpertRepo] scanCustomExperts: done experts=N hits=N` in
# ~/.workbuddy/logs/daemon.log). marketplaces/experts is the *other* market —
# builtin/official experts — so a custom package dropped there is ignored.
# If the index is missing the app reports experts=0 and the Expert Center looks
# empty, which is why this function creates it on a clean machine.
# Parse a JSON file with whatever interpreter is available. Returns 0 when the
# file parses, or when no validator is installed (callers still do structural
# checks of their own). Keeps a malformed marketplace index from ever replacing
# the working one.
json_valid() {
  local f="$1"
  if command -v node >/dev/null 2>&1; then
    node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$f" >/dev/null 2>&1
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json,sys; json.load(open(sys.argv[1],encoding="utf-8"))' "$f" >/dev/null 2>&1
  elif command -v python >/dev/null 2>&1; then
    python -c 'import json,sys; json.load(open(sys.argv[1],encoding="utf-8"))' "$f" >/dev/null 2>&1
  else
    return 0
  fi
}

register_workbuddy_marketplace() {
  local dir="$HOME/.workbuddy/plugins/marketplaces/my-experts"
  local mf="$dir/.codebuddy-plugin/marketplace.json"
  local desc="A multi-role software delivery team: PRD, architecture, code, tests. Lead orchestrates only."

  if [ ! -f "$mf" ]; then
    mkdir -p "$dir/.codebuddy-plugin"
    cat > "$mf" <<'JSON'
{
  "name": "my-experts",
  "description": "my-experts marketplace (auto-generated)",
  "plugins": [
    {
      "name": "amazing-dev-team",
      "source": "./plugins/amazing-dev-team",
      "description": "A multi-role software delivery team: PRD, architecture, code, tests. Lead orchestrates only."
    }
  ]
}
JSON
    say "  marketplace: created my-experts index with amazing-dev-team"
    return 0
  fi

  if grep -q '"amazing-dev-team"' "$mf"; then
    say "  marketplace: already registered"
    return 0
  fi

  local tmp="$mf.tmp" comma=""
  if grep -Eq '"plugins"[[:space:]]*:[[:space:]]*\[[^]]*\]' "$mf"; then
    # The plugins array sits on one line (e.g. `"plugins": []`): splice the
    # entry between the brackets. Appending after the line would place it
    # outside the array and drop the separating comma, breaking the whole index.
    if ! awk -v desc="$desc" '
      !done && match($0, /"plugins"[[:space:]]*:[[:space:]]*\[/) {
        pre = substr($0, 1, RSTART + RLENGTH - 1)
        rest = substr($0, RSTART + RLENGTH)
        closepos = index(rest, "]")
        if (closepos > 0) {
          inner = substr(rest, 1, closepos - 1)
          after = substr(rest, closepos)
          gsub(/^[[:space:]]+/, "", inner)
          gsub(/[[:space:]]+$/, "", inner)
          entry = "{\"name\": \"amazing-dev-team\", \"source\": \"./plugins/amazing-dev-team\", \"description\": \"" desc "\"}"
          if (inner == "") out = pre entry after
          else if (inner ~ /,$/) out = pre " " inner " " entry after
          else out = pre " " inner ", " entry after
          print out
          done = 1
          next
        }
      }
      { print }
      END { if (!done) exit 3 }
    ' "$mf" > "$tmp"; then
      rm -f "$tmp"
      say "  warning: could not find the plugins array in marketplace.json — register the package manually"
      return 0
    fi
  else
    # Multi-line array: append an entry before the closing bracket, with a
    # trailing comma only when the array already holds something.
    if awk '/"plugins"[[:space:]]*:[[:space:]]*\[/{inarr=1; next}
            inarr && /^[[:space:]]*\][[:space:]]*,?[[:space:]]*$/{inarr=0; next}
            inarr && !/^[[:space:]]*$/{found=1}
            END{exit found?0:1}' "$mf"; then
      comma=","
    fi
    if ! awk -v comma="$comma" -v desc="$desc" '
      BEGIN { done = 0 }
      { print }
      !done && /"plugins"[[:space:]]*:[[:space:]]*\[/ {
        print "    {"
        print "      \"name\": \"amazing-dev-team\","
        print "      \"source\": \"./plugins/amazing-dev-team\","
        print "      \"description\": \"" desc "\""
        print "    }" comma
        done = 1
      }
      END { if (!done) exit 3 }
    ' "$mf" > "$tmp"; then
      rm -f "$tmp"
      say "  warning: could not find the plugins array in marketplace.json — register the package manually"
      return 0
    fi
  fi

  if ! json_valid "$tmp"; then
    rm -f "$tmp"
    say "  warning: marketplace.json would become invalid JSON — left unchanged"
    return 0
  fi
  cp "$mf" "$mf.bak.$(date +%Y%m%d%H%M%S)"
  mv "$tmp" "$mf"
  say "  marketplace: registered amazing-dev-team (backup kept beside the index)"
}

# Remove the entry this script added, so an uninstall leaves no ghost expert
# in the Expert Center. Only the block we wrote ourselves is touched.
unregister_workbuddy_marketplace() {
  local mf="$HOME/.workbuddy/plugins/marketplaces/my-experts/.codebuddy-plugin/marketplace.json"
  [ -f "$mf" ] || return 0
  grep -q '"amazing-dev-team"' "$mf" || return 0

  # Locate the object by its braces instead of assuming a fixed line count:
  # an index written as one object per line (or compacted) must survive intact.
  # Also drop the comma left behind when the removed entry was the last one.
  local tmp="$mf.tmp"
  awk '
    { lines[NR] = $0
      if (!found && $0 ~ /"name"[[:space:]]*:[[:space:]]*"amazing-dev-team"/) found = NR }
    END {
      if (!found) exit 4
      # Inline plugins array on one line (e.g. `"plugins": []` after a register,
      # or a minified index): cut just the object out of the line.
      if (lines[found] ~ /"plugins"[[:space:]]*:[[:space:]]*\[/ && lines[found] ~ /\]/) {
        line = lines[found]
        new = line
        gsub(/,[[:space:]]*\{[^{}]*"name"[[:space:]]*:[[:space:]]*"amazing-dev-team"[^{}]*\}/, "", new)
        if (new == line)
          gsub(/\{[^{}]*"name"[[:space:]]*:[[:space:]]*"amazing-dev-team"[^{}]*\}[[:space:]]*,?[[:space:]]*/, "", new)
        lines[found] = new
        for (i = 1; i <= NR; i++) print lines[i]
        exit
      }
      if (lines[found] ~ /\{/ && lines[found] ~ /\}/) {
        start = found; end = found
      } else {
        start = found
        while (start > 1 && lines[start] !~ /\{/) start--
        end = found
        while (end < NR && lines[end] !~ /\}/) end++
      }
      outn = 0
      for (i = 1; i <= NR; i++) {
        if (i >= start && i <= end) continue
        outn++; out[outn] = lines[i]
      }
      for (i = 2; i <= outn; i++) {
        if (out[i] ~ /^[[:space:]]*\][[:space:]]*,?[[:space:]]*$/) {
          j = i - 1
          while (j >= 1 && out[j] ~ /^[[:space:]]*$/) j--
          if (j >= 1 && out[j] ~ /,[[:space:]]*$/) sub(/,[[:space:]]*$/, "", out[j])
          break
        }
      }
      for (i = 1; i <= outn; i++) print out[i]
    }
  ' "$mf" > "$tmp" 2>/dev/null || true

  if [ -f "$tmp" ] && json_valid "$tmp" && ! grep -q '"amazing-dev-team"' "$tmp"; then
    cp "$mf" "$mf.bak.$(date +%Y%m%d%H%M%S)"
    mv "$tmp" "$mf"
    say "  marketplace: removed amazing-dev-team (backup kept beside the index)"
    return 0
  fi
  rm -f "$tmp"

  # Unusual layout (e.g. the whole index on one line): fall back to a
  # JSON-aware rewrite when an interpreter is available.
  local bak="$mf.bak.$(date +%Y%m%d%H%M%S)" ok=0 py=""
  cp "$mf" "$bak"
  if command -v node >/dev/null 2>&1; then
    node -e '
      const fs = require("fs");
      const p = process.argv[1];
      const j = JSON.parse(fs.readFileSync(p, "utf8"));
      if (!Array.isArray(j.plugins)) process.exit(1);
      const before = j.plugins.length;
      j.plugins = j.plugins.filter((x) => !x || x.name !== "amazing-dev-team");
      if (j.plugins.length === before) process.exit(1);
      fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
    ' "$mf" >/dev/null 2>&1 && ok=1
  else
    if command -v python3 >/dev/null 2>&1; then py="python3"
    elif command -v python >/dev/null 2>&1; then py="python"
    fi
    if [ -n "$py" ]; then
      "$py" -c '
import json, sys
p = sys.argv[1]
with open(p, encoding="utf-8") as fh:
    j = json.load(fh)
plugins = j.get("plugins")
if not isinstance(plugins, list):
    sys.exit(1)
kept = [x for x in plugins if not (isinstance(x, dict) and x.get("name") == "amazing-dev-team")]
if len(kept) == len(plugins):
    sys.exit(1)
j["plugins"] = kept
with open(p, "w", encoding="utf-8") as fh:
    json.dump(j, fh, ensure_ascii=False, indent=2)
    fh.write("\n")
' "$mf" >/dev/null 2>&1 && ok=1
    fi
  fi
  if [ "$ok" = "1" ]; then
    say "  marketplace: removed amazing-dev-team (backup kept beside the index)"
  else
    rm -f "$bak"
    say "  warning: could not safely remove amazing-dev-team from marketplace.json — remove it manually"
  fi
}

# Where the lead's prompt file lives. Platforms with LEAD_ROOT (codex, omp) read
# it one level above their agents directory in the platform's normal layout, so
# that is where we write it. With an explicit -d the user owns the directory:
# everything stays inside it, so a preview never writes outside the target and
# two previews cannot overwrite each other's lead file.
lead_path_dir() {
  local outdir="$1"
  if [ -n "$CUSTOM_DIR" ]; then
    printf '%s' "$outdir"
  else
    printf '%s' "$(dirname "$outdir")"
  fi
}

resolve_dir() {
  local platform="$1" meta="$REPO_ROOT/adapters/$1/meta.env"
  if [ -n "$CUSTOM_DIR" ]; then
    # With more than one target, give each platform its own subdirectory —
    # otherwise six adapters would overwrite each other in the same place.
    local base
    if [ "$(printf '%s' "$targets" | wc -w | tr -d ' ')" -gt 1 ]; then
      base="$CUSTOM_DIR/$platform"
    else
      base="$CUSTOM_DIR"
    fi
    # WorkBuddy packages keep agents in a subdirectory, so the preview must too
    # — otherwise the rendered package fails validation for a missing agents/.
    if [ "$platform" = "workbuddy" ]; then
      printf '%s/agents' "${base%/}"
    else
      printf '%s' "$base"
    fi
    return
  fi
  local relline base
  if [ "$SCOPE" = "project" ]; then
    relline="$(grep '^PROJECT_REL=' "$meta" | cut -d= -f2-)"
    # An empty PROJECT_REL means the platform has no project-level target
    # (WorkBuddy). Without this guard the path collapses to the current
    # directory and the files get scattered into the project root.
    [ -n "$relline" ] || die "$platform has no project-level target — use the default user scope"
    base="$PWD"
  else
    relline="$(grep '^USER_REL=' "$meta" | cut -d= -f2-)"
    base="$HOME"
  fi
  printf '%s/%s' "$base" "$relline"
}

# Auto-skip platforms whose user config root is absent, so "all" is safe.
# In project scope we additionally require the platform's project directory to
# exist already: "all" must never scatter .opencode/ into a repo that
# has nothing to do with them. Naming the platform explicitly still creates it.
platform_available() {
  local p="$1"
  [ -n "$CUSTOM_DIR" ] && return 0
  if [ "$SCOPE" = "project" ]; then
    local rel
    rel="$(grep '^PROJECT_REL=' "$REPO_ROOT/adapters/$p/meta.env" | cut -d= -f2-)"
    [ -n "$rel" ] || return 1
    [ -d "$PWD/$rel" ]
    return
  fi
  case "$p" in
    codebuddy) [ -d "$HOME/.codebuddy" ] ;;
    claude)    [ -d "$HOME/.claude" ] ;;
    opencode)  [ -d "$HOME/.config/opencode" ] ;;
    codex)     [ -d "$HOME/.codex" ] ;;
    workbuddy) [ -d "$HOME/.workbuddy" ] ;;
    omp)       [ -d "$HOME/.omp" ] ;;
    *)         return 1 ;;
  esac
}

targets=""
if [ "$PLATFORM" = "all" ]; then
  for p in $ALL_PLATFORMS; do
    if platform_available "$p"; then targets="$targets $p"
    else
      # Distinguish "this platform never supports project scope" from
      # "the directory just isn't there yet".
      if [ "$SCOPE" = "project" ] &&
         [ -z "$(grep '^PROJECT_REL=' "$REPO_ROOT/adapters/$p/meta.env" | cut -d= -f2-)" ]; then
        say "skip: $p (no project-level target — user scope only)"
      else
        say "skip: $p (target dir not found — name it with -p $p to create it)"
      fi
    fi
  done
else
  case " $ALL_PLATFORMS " in
    *" $PLATFORM "*) targets="$PLATFORM" ;;
    *) die "unknown platform: $PLATFORM (see --list)" ;;
  esac
fi

[ -n "$targets" ] || die "no target platform available"

for p in $targets; do
  outdir="$(resolve_dir "$p")"
  fm_file="$REPO_ROOT/adapters/$p/frontmatter.txt"
  [ -f "$fm_file" ] || die "adapter missing frontmatter: $fm_file"
  compute_lead_title "$p"

  say ""
  say "[$p] persona=$PERSONA scope=$SCOPE -> $outdir"

  if [ "$UNINSTALL" = "1" ]; then
    # Extensions and the lead's location come from meta.env: codex writes TOML
    # subagents plus a plain .md one level up, so a hardcoded ".md in outdir"
    # would leave a half-uninstalled install behind.
    u_meta="$REPO_ROOT/adapters/$p/meta.env"
    u_get() { local k="$1" d="$2" v; v="$(grep "^$k=" "$u_meta" 2>/dev/null | cut -d= -f2-)"; printf '%s' "${v:-$d}"; }
    u_ext="$(u_get EXT md)"; u_lead_ext="$(u_get LEAD_EXT "$u_ext")"; u_lead_root="$(u_get LEAD_ROOT "")"
    for role in $ROLES; do
      u_file="$outdir/$role.$u_ext"
      if [ "$role" = "amazing-dev-lead" ] && [ -n "$u_lead_root" ]; then
        u_file="$(lead_path_dir "$outdir")/$role.$u_lead_ext"
      fi
      if [ -f "$u_file" ]; then
        if [ "$DRY_RUN" = "1" ]; then say "  would remove $u_file"
        else rm -f "$u_file"; say "  removed $u_file"; fi
      fi
    done
    # WorkBuddy keeps a manifest and a marketplace entry around the agents.
    # Leaving them behind produces an expert with no agents in the UI.
    if [ "$p" = "workbuddy" ]; then
      case "$outdir" in
        */agents) pkg="$(dirname "${outdir%/}")" ;;
        *) pkg="${outdir%/}" ;;
      esac
      if [ "$DRY_RUN" = "1" ]; then
        say "  would remove the manifest, settings.json, avatars, README and $pkg"
        say "  would unregister amazing-dev-team from the marketplace index"
      else
        # Remove only what this script generated, so anything the user added to
        # the package survives.
        for f in ".codebuddy-plugin/plugin.json" "settings.json" "README.md"; do
          [ -f "$pkg/$f" ] && rm -f "$pkg/$f" && say "  removed $pkg/$f"
        done
        for f in "$pkg/avatars/"*.png; do
          [ -f "$f" ] && rm -f "$f"
        done
        [ -d "$pkg/avatars" ] && say "  removed $pkg/avatars/"
        rmdir "$pkg/.codebuddy-plugin" "$pkg/avatars" "$pkg/agents" "$pkg" 2>/dev/null || true
        [ -z "$CUSTOM_DIR" ] && unregister_workbuddy_marketplace
      fi
    fi
    continue
  fi

  # Two phases: render everything first, then write. A failure halfway through
  # must not leave a mixed set (new lead + stale QA) on disk.
  # Per-adapter output shape. Defaults keep every older adapter on the
  # YAML-frontmatter + .md path; codex overrides them to emit TOML subagent
  # definitions, with the lead written as a plain .md one level up (it is
  # injected into the main session via model_instructions_file, not spawned).
  meta_file="$REPO_ROOT/adapters/$p/meta.env"
  meta_get() { local k="$1" d="$2" v; v="$(grep "^$k=" "$meta_file" 2>/dev/null | cut -d= -f2-)"; printf '%s' "${v:-$d}"; }
  ext="$(meta_get EXT md)"
  lead_ext="$(meta_get LEAD_EXT "$ext")"
  fmt="$(meta_get FORMAT yaml)"
  lead_fmt="$(meta_get LEAD_FORMAT "$fmt")"
  footer_file="$(meta_get FOOTER "")"
  footer_ext="$(meta_get FOOTER_EXT "$ext")"
  lead_root="$(meta_get LEAD_ROOT "")"

  staged=""
  [ "$DRY_RUN" = "1" ] || staged="$(mktemp -d)"
  for role in $ROLES; do
    role_ext="$ext"; role_dir="$outdir"; role_fmt="$fmt"
    if [ "$role" = "amazing-dev-lead" ] && [ -n "$lead_root" ]; then
      # omp puts the lead's prompt file one level up (it is injected with
      # --append-system-prompt), and that file must be plain Markdown rather
      # than a YAML-frontmatter agent definition.
      role_ext="$lead_ext"; role_dir="$(lead_path_dir "$outdir")"; role_fmt="$lead_fmt"
    fi
    fm="$(frontmatter_for "$fm_file" "$role.$role_ext")"
    [ -n "$fm" ] || die "no frontmatter for $role.$role_ext in $p adapter"

    body="$(cat "$REPO_ROOT/roles/$role.md")"
    if [ "$role" = "amazing-dev-lead" ]; then
      body="$(cat "$REPO_ROOT/adapters/$p/orchestration.md")"$'\n\n'"$body"
    else
      body="$body"$'\n\n'"$(cat "$REPO_ROOT/adapters/$p/collab.md")"
    fi

    if [ "$role_fmt" = "raw" ]; then
      content="$fm"$'\n\n'"$body"$'\n'
      if [ -n "$footer_file" ] && [ "$role_ext" = "$footer_ext" ] &&
         [ -f "$REPO_ROOT/adapters/$p/$footer_file" ]; then
        content="$content"$'\n'"$(cat "$REPO_ROOT/adapters/$p/$footer_file")"$'\n'
      fi
    else
      content="---"$'\n'"$fm"$'\n'"---"$'\n\n'"$body"$'\n'
    fi
    content="$(render "$content")"
    # Guard against placeholders the renderer does not know about: a typo in
    # roles/ or adapters/ would otherwise ship a literal {{...}} to the model.
    case "$content" in
      *'{{'*) die "$role.$role_ext rendered with an unresolved {{...}} placeholder — check roles/ and adapters/$p (nothing written)" ;;
    esac

    if [ "$DRY_RUN" = "1" ]; then
      say "  would write $role_dir/$role.$role_ext ($(printf '%s\n' "$content" | wc -l | tr -d ' ') lines)"
    else
      printf '%s\n' "$content" > "$staged/$role.$role_ext"
    fi
  done

  if [ "$DRY_RUN" != "1" ]; then
    mkdir -p "$outdir"
    for role in $ROLES; do
      role_ext="$ext"; role_dir="$outdir"
      if [ "$role" = "amazing-dev-lead" ] && [ -n "$lead_root" ]; then
        role_ext="$lead_ext"; role_dir="$(lead_path_dir "$outdir")"
      fi
      mv "$staged/$role.$role_ext" "$role_dir/$role.$role_ext"
      say "  wrote $role_dir/$role.$role_ext"
    done
    cleanup_staged
    staged=""
  fi

  # Custom experts are scanned from marketplaces/my-experts, and a
  # team package needs more than agents: manifest, settings.json, avatars, README.
  if [ "$p" = "workbuddy" ]; then
    case "$outdir" in
        */agents) pkg="$(dirname "${outdir%/}")" ;;
        *) pkg="${outdir%/}" ;;
      esac
    if [ "$DRY_RUN" = "1" ]; then
      say "  would write $pkg/.codebuddy-plugin/plugin.json"
      say "  would write $pkg/settings.json, $pkg/avatars/*.png, $pkg/README.md"
      [ -d "$REPO_ROOT/adapters/workbuddy/avatars/$PERSONA" ] &&
        say "  would overlay persona avatars from avatars/$PERSONA/"
      say "  would register amazing-dev-team in the my-experts marketplace index"
    else
      mkdir -p "$pkg/.codebuddy-plugin" "$pkg/avatars"
      rendered_manifest="$(render "$(cat "$REPO_ROOT/adapters/workbuddy/plugin.json")")"
      # Same guard as the agents: a typo in the template would ship a literal
      # {{...}} into JSON and the app would fail to parse the package.
      case "$rendered_manifest" in
        *'{{'*) die "plugin.json rendered with an unresolved {{...}} placeholder — check adapters/workbuddy/plugin.json" ;;
      esac
      printf '%s\n' "$rendered_manifest" > "$pkg/.codebuddy-plugin/plugin.json"
      say "  wrote $pkg/.codebuddy-plugin/plugin.json"
      cp "$REPO_ROOT/adapters/workbuddy/settings.json" "$pkg/settings.json"
      say "  wrote $pkg/settings.json"
      cp "$REPO_ROOT/adapters/workbuddy/avatars/"*.png "$pkg/avatars/"
      # The role icons are persona-agnostic: an alias changes the text in
      # the app, not the picture. A persona subdirectory ships only the files it
      # genuinely overrides (today: the lead portrait), and anything it does not
      # ship silently falls back to the icon — so partial packs stay valid.
      overrides=0
      persona_avatars="$REPO_ROOT/adapters/workbuddy/avatars/$PERSONA"
      if [ -d "$persona_avatars" ]; then
        for f in "$persona_avatars"/*.png; do
          [ -e "$f" ] || continue
          cp "$f" "$pkg/avatars/"
          overrides=$((overrides + 1))
        done
      fi
      icon_count="$(find "$REPO_ROOT/adapters/workbuddy/avatars" -maxdepth 1 -name '*.png' | wc -l | tr -d ' ')"
      say "  wrote $pkg/avatars/ ($icon_count icons + $overrides persona override(s))"
      cp "$REPO_ROOT/adapters/workbuddy/README.md" "$pkg/README.md"
      say "  wrote $pkg/README.md"
      # A -d run is a preview/scratch install; never touch the real index.
      [ -n "$CUSTOM_DIR" ] || register_workbuddy_marketplace
    fi
  fi
done

say ""
if [ "$DRY_RUN" = "1" ]; then say "dry run: nothing written"; else say "done. persona=$PERSONA"; fi

# omp has no primary-agent concept: the lead is a prompt file injected at
# launch. Print the command so "installed but not in character" cannot happen.
if [ "$DRY_RUN" != "1" ] && [ "$UNINSTALL" != "1" ]; then
  for p in $targets; do
    if [ "$p" = "omp" ]; then
      omp_dir="$(resolve_dir omp)"
      omp_lead="$(lead_path_dir "$omp_dir")"
      # Git Bash hands out /c/Users/... paths, which mean nothing to omp when
      # the command is pasted into PowerShell. omp expands ~ itself, so a
      # home-relative path is the one form that works in both shells.
      if [ "${omp_lead#"$HOME"/}" != "$omp_lead" ]; then
        omp_lead="~/${omp_lead#"$HOME"/}"
      fi
      printf '\nomp: start the team lead with\n  omp --append-system-prompt %s/amazing-dev-lead.md\n' "$omp_lead"
    fi
  done
fi

# Two platforms have a second directory that silently shadows the real one.
# A leftover there makes the install look like a no-op, so warn instead of
# letting the user debug it blind. Never delete: it may not be ours.
warn_shadow() {
  local wrong="$1" real="$2" hint="$3"
  [ -d "$wrong" ] || return 0
  local stale
  stale="$(ls "$wrong"/amazing-dev-*.md 2>/dev/null | wc -l | tr -d ' ')"
  [ "$stale" = "0" ] && return 0
  printf '\nwarning: %s holds %s stale amazing-dev-*.md file(s) that shadow %s\n' \
    "$wrong" "$stale" "$real" >&2
  printf '         %s\n' "$hint" >&2
}

if [ "$DRY_RUN" != "1" ] && [ -z "$CUSTOM_DIR" ]; then
  for p in $targets; do
    case "$p" in
      opencode) [ "$SCOPE" = "user" ] && warn_shadow "$HOME/.opencode/agents" "$HOME/.config/opencode/agents" "move them away, then run: opencode service restart" || true ;;
    esac
  done
fi
