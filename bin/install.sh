#!/usr/bin/env bash
# amazing-software-team installer
# Renders a persona + a platform adapter into the platform's agent directory.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROLES="amazing-software-lead amazing-software-product-manager amazing-software-architect amazing-software-engineer amazing-software-qa-engineer"
ALL_PLATFORMS="codebuddy claude opencode omp"

PLATFORM="${AST_PLATFORM:-all}"
PERSONA="${AST_PERSONA:-plain}"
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
  rm -f "$staged"/*.md 2>/dev/null || true
  rmdir "$staged" 2>/dev/null || true
}
trap cleanup_staged EXIT

usage() {
  cat <<'EOF'
amazing-software-team installer

Usage: bin/install.sh [options]

  -p, --platform <name>   codebuddy | claude | opencode | omp | all   (default: all)
  -P, --persona <name>    plain | wuxia | legend | sanguo | shuihu | xiyou | honglou  (default: plain)
  -s, --scope <scope>     user | project                              (default: user)
  -d, --dir <path>        explicit target directory (overrides scope)
  -n, --dry-run           print what would be written, write nothing
  -u, --uninstall         remove installed amazing-software-*.md from the target
  -l, --list              list available personas and platforms
  -h, --help              this help

Environment variables (same meaning as the flags):
  AST_PLATFORM  AST_PERSONA  AST_SCOPE

Examples:
  bin/install.sh -p claude -P wuxia
  AST_PERSONA=legend bin/install.sh -p all
  bin/install.sh -p opencode -s project -P shuihu
  bin/install.sh -p omp -u
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -p|--platform) PLATFORM="${2:-}"; shift 2 ;;
    -P|--persona)  PERSONA="${2:-}";  shift 2 ;;
    -s|--scope)    SCOPE="${2:-}";    shift 2 ;;
    -d|--dir)      CUSTOM_DIR="${2:-}"; shift 2 ;;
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
    say "  $(printf '%-10s' "$id") $zh"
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

# Extract a field for a role from the persona file.
field() {
  awk -v R="$1" -v F="$2" '
    /^  [a-z]+:[ \t]*$/ { cur=substr($0,3); sub(/:.*/,"",cur); next }
    /^    [a-z_]+:/ {
      if (cur != R) next
      line=$0; sub(/^    /,"",line)
      k=line; sub(/:.*/,"",k)
      if (k != F) next
      v=line; sub(/^[^:]*:[ \t]*/,"",v)
      gsub(/^"|"$/,"",v)
      print v; exit
    }
  ' "$PERSONA_FILE"
}

LEAD_NAME="$(field lead name)";           LEAD_PROF="$(field lead profession)"
PM_NAME="$(field pm name)";               PM_PROF="$(field pm profession)"
ARCH_NAME="$(field architect name)";      ARCH_PROF="$(field architect profession)"
ENG_NAME="$(field engineer name)";        ENG_PROF="$(field engineer profession)"
QA_NAME="$(field qa name)";               QA_PROF="$(field qa profession)"

LEAD_PHRASE="$(field lead catchphrase)";  PM_PHRASE="$(field pm catchphrase)"
ARCH_PHRASE="$(field architect catchphrase)"
ENG_PHRASE="$(field engineer catchphrase)"; QA_PHRASE="$(field qa catchphrase)"

[ -n "$LEAD_NAME" ] || die "persona $PERSONA is missing members.lead.name"

# Every persona must supply a catchphrase; an empty one would break the quote block.
for _pair in "lead:$LEAD_PHRASE" "pm:$PM_PHRASE" "architect:$ARCH_PHRASE" \
             "engineer:$ENG_PHRASE" "qa:$QA_PHRASE"; do
  [ -n "${_pair#*:}" ] || die "persona $PERSONA is missing members.${_pair%%:*}.catchphrase"
done

# Replace {{role.field}} placeholders.
render() {
  local s="$1"
  s="${s//\{\{lead.name\}\}/$LEAD_NAME}"
  s="${s//\{\{lead.profession\}\}/$LEAD_PROF}"
  s="${s//\{\{pm.name\}\}/$PM_NAME}"
  s="${s//\{\{pm.profession\}\}/$PM_PROF}"
  s="${s//\{\{architect.name\}\}/$ARCH_NAME}"
  s="${s//\{\{architect.profession\}\}/$ARCH_PROF}"
  s="${s//\{\{engineer.name\}\}/$ENG_NAME}"
  s="${s//\{\{engineer.profession\}\}/$ENG_PROF}"
  s="${s//\{\{qa.name\}\}/$QA_NAME}"
  s="${s//\{\{qa.profession\}\}/$QA_PROF}"
  s="${s//\{\{lead.catchphrase\}\}/$LEAD_PHRASE}"
  s="${s//\{\{pm.catchphrase\}\}/$PM_PHRASE}"
  s="${s//\{\{architect.catchphrase\}\}/$ARCH_PHRASE}"
  s="${s//\{\{engineer.catchphrase\}\}/$ENG_PHRASE}"
  s="${s//\{\{qa.catchphrase\}\}/$QA_PHRASE}"
  printf '%s' "$s"
}

# Pull one agent's frontmatter block out of frontmatter.txt.
frontmatter_for() {
  local file="$1" want="$2"
  awk -v want="$want" '
    /^### / { cur=substr($0,5); sub(/[ \t]+$/,"",cur); next }
    cur==want { print }
  ' "$file"
}

resolve_dir() {
  local platform="$1" meta="$REPO_ROOT/adapters/$1/meta.env"
  if [ -n "$CUSTOM_DIR" ]; then
    # With more than one target, give each platform its own subdirectory —
    # otherwise four adapters would overwrite each other in the same place.
    if [ "$(printf '%s' "$targets" | wc -w | tr -d ' ')" -gt 1 ]; then
      printf '%s/%s' "$CUSTOM_DIR" "$platform"
    else
      printf '%s' "$CUSTOM_DIR"
    fi
    return
  fi
  local relline base
  if [ "$SCOPE" = "project" ]; then
    relline="$(grep '^PROJECT_REL=' "$meta" | cut -d= -f2-)"
    base="$PWD"
  else
    relline="$(grep '^USER_REL=' "$meta" | cut -d= -f2-)"
    base="$HOME"
  fi
  printf '%s/%s' "$base" "$relline"
}

# Auto-skip platforms whose user config root is absent, so "all" is safe.
# In project scope we additionally require the platform's project directory to
# exist already: "all" must never scatter .opencode/ or .omp/ into a repo that
# has nothing to do with them. Naming the platform explicitly still creates it.
platform_available() {
  local p="$1"
  [ -n "$CUSTOM_DIR" ] && return 0
  if [ "$SCOPE" = "project" ]; then
    local rel
    rel="$(grep '^PROJECT_REL=' "$REPO_ROOT/adapters/$p/meta.env" | cut -d= -f2-)"
    [ -d "$PWD/$rel" ]
    return
  fi
  case "$p" in
    codebuddy) [ -d "$HOME/.codebuddy" ] ;;
    claude)    [ -d "$HOME/.claude" ] ;;
    opencode)  [ -d "$HOME/.config/opencode" ] ;;
    omp)       [ -d "$HOME/.omp" ] ;;
    *)         return 1 ;;
  esac
}

targets=""
if [ "$PLATFORM" = "all" ]; then
  for p in $ALL_PLATFORMS; do
    if platform_available "$p"; then targets="$targets $p"
    else say "skip: $p (target dir not found — name it with -p $p to create it)"; fi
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

  say ""
  say "[$p] persona=$PERSONA scope=$SCOPE -> $outdir"

  if [ "$UNINSTALL" = "1" ]; then
    for role in $ROLES; do
      f="$outdir/$role.md"
      if [ -f "$f" ]; then
        if [ "$DRY_RUN" = "1" ]; then say "  would remove $f"
        else rm -f "$f"; say "  removed $f"; fi
      fi
    done
    continue
  fi

  # Two phases: render everything first, then write. A failure halfway through
  # must not leave a mixed set (new lead + stale QA) on disk.
  staged=""
  [ "$DRY_RUN" = "1" ] || staged="$(mktemp -d)"
  for role in $ROLES; do
    fm="$(frontmatter_for "$fm_file" "$role.md")"
    [ -n "$fm" ] || die "no frontmatter for $role.md in $p adapter"

    body="$(cat "$REPO_ROOT/roles/$role.md")"
    if [ "$role" = "amazing-software-lead" ]; then
      body="$(cat "$REPO_ROOT/adapters/$p/orchestration.md")"$'\n\n'"$body"
    else
      body="$body"$'\n\n'"$(cat "$REPO_ROOT/adapters/$p/collab.md")"
    fi

    content="---"$'\n'"$fm"$'\n'"---"$'\n\n'"$body"$'\n'
    content="$(render "$content")"
    # Guard against placeholders the renderer does not know about: a typo in
    # roles/ or adapters/ would otherwise ship a literal {{...}} to the model.
    case "$content" in
      *'{{'*) die "$role.md rendered with an unresolved {{...}} placeholder — check roles/ and adapters/$p (nothing written)" ;;
    esac

    if [ "$DRY_RUN" = "1" ]; then
      say "  would write $outdir/$role.md ($(printf '%s\n' "$content" | wc -l | tr -d ' ') lines)"
    else
      printf '%s\n' "$content" > "$staged/$role.md"
    fi
  done

  if [ "$DRY_RUN" != "1" ]; then
    mkdir -p "$outdir"
    for role in $ROLES; do
      mv "$staged/$role.md" "$outdir/$role.md"
      say "  wrote $outdir/$role.md"
    done
    cleanup_staged
    staged=""
  fi
done

say ""
if [ "$DRY_RUN" = "1" ]; then say "dry run: nothing written"; else say "done. persona=$PERSONA"; fi

# Two platforms have a second directory that silently shadows the real one.
# A leftover there makes the install look like a no-op, so warn instead of
# letting the user debug it blind. Never delete: it may not be ours.
warn_shadow() {
  local wrong="$1" real="$2" hint="$3"
  [ -d "$wrong" ] || return 0
  local stale
  stale="$(ls "$wrong"/amazing-software-*.md 2>/dev/null | wc -l | tr -d ' ')"
  [ "$stale" = "0" ] && return 0
  printf '\nwarning: %s holds %s stale amazing-software-*.md file(s) that shadow %s\n' \
    "$wrong" "$stale" "$real" >&2
  printf '         %s\n' "$hint" >&2
}

if [ "$DRY_RUN" != "1" ] && [ -z "$CUSTOM_DIR" ]; then
  for p in $targets; do
    case "$p" in
      opencode) [ "$SCOPE" = "user" ] && warn_shadow "$HOME/.opencode/agents" "$HOME/.config/opencode/agents" "move them away, then run: opencode service restart" || true ;;
      omp)      [ "$SCOPE" = "user" ] && warn_shadow "$HOME/.omp/agents" "$HOME/.omp/agent/agents" "move them away — omp has no service cache, it takes effect at once" || true ;;
    esac
  done
fi
