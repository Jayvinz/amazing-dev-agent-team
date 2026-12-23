# amazing-dev-team installer (Windows / PowerShell)
# Renders a persona + a platform adapter into the platform's agent directory.
[CmdletBinding()]
param(
  [string]$Platform = $(if ($env:AST_PLATFORM) { $env:AST_PLATFORM } else { 'all' }),
  [string]$Persona  = $(if ($env:AST_PERSONA)  { $env:AST_PERSONA }  else { '' }),
  [string]$Scope    = $(if ($env:AST_SCOPE)    { $env:AST_SCOPE }    else { 'user' }),
  [string]$Dir      = '',
  [switch]$DryRun,
  [switch]$Uninstall,
  [switch]$List,
  [switch]$Help
)

$ErrorActionPreference = 'Stop'
# The shipped default: used when neither -Persona nor AST_PERSONA says otherwise,
# and the only entry --list marks as "(default)".
$DefaultPersona = 'wuxia'
if (-not $Persona) { $Persona = $DefaultPersona }
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Roles = @('amazing-dev-lead','amazing-dev-product-manager','amazing-dev-designer','amazing-dev-architect','amazing-dev-engineer','amazing-dev-qa-engineer')
$AllPlatforms = @('codebuddy','claude','opencode','codex','workbuddy','omp')

function Write-Say([string]$msg) { Write-Host $msg }

function Show-Usage {
  @"
amazing-dev-team installer

Usage: bin\install.ps1 [options]

  -Platform <name>   codebuddy | claude | opencode | codex | workbuddy | omp | all   (default: all)
  -Persona <name>    plain | wuxia | legend | sanguo | shuihu | xiyou | honglou  (default: wuxia)
  -Scope <scope>     user | project                              (default: user)
  -Dir <path>        explicit target directory (overrides scope)
  -DryRun            print what would be written, write nothing
  -Uninstall         remove installed amazing-dev-*.md from the target
  -List              list available personas and platforms
  -Help              this help

Environment variables (same meaning as the flags):
  AST_PLATFORM  AST_PERSONA  AST_SCOPE

Examples:
  .\bin\install.ps1 -Platform claude -Persona wuxia
  `$env:AST_PERSONA='legend'; .\bin\install.ps1 -Platform all
  .\bin\install.ps1 -Platform codebuddy -Uninstall
"@ | Write-Host
}

if ($Help) { Show-Usage; return }

if ($List) {
  Write-Say 'personas:'
  Get-ChildItem (Join-Path $RepoRoot 'personas') -Filter *.yml | Sort-Object Name | ForEach-Object {
    $id = $_.BaseName
    $zh = (Select-String -Path $_.FullName -Pattern '^  zh: "(.*)"' | Select-Object -First 1).Matches[0].Groups[1].Value
    $mark = if ($id -eq $DefaultPersona) { '  (default)' } else { '' }
    Write-Say ("  {0,-10} {1}{2}" -f $id, $zh, $mark)
  }
  Write-Say ''
  Write-Say 'platforms:'
  $AllPlatforms | ForEach-Object { Write-Say "  $_" }
  return
}

$PersonaFile = Join-Path $RepoRoot "personas/$Persona.yml"
if (-not (Test-Path $PersonaFile)) { throw "unknown persona: $Persona (see -List)" }

function Get-Field([string]$file, [string]$role, [string]$field) {
  $cur = ''
  foreach ($line in Get-Content $file -Encoding UTF8) {
    if ($line -match '^  ([a-z]+):\s*$') { $cur = $Matches[1]; continue }
    if ($line -match '^    ([a-z_]+):\s*(.*)$') {
      if ($cur -ne $role) { continue }
      if ($Matches[1] -ne $field) { continue }
      return $Matches[2].Trim().Trim('"')
    }
  }
  return ''
}

$RoleKeys = @('lead','pm','designer','architect','engineer','qa')
$map = @()
foreach ($r in $RoleKeys) {
  foreach ($f in 'name','profession','name_en','profession_en','catchphrase') {
    $map += @{ k = '{{' + $r + '.' + $f + '}}'; v = (Get-Field $PersonaFile $r $f) }
  }
}

# WorkBuddy resolves the assistant identity along two paths that disagree:
#   conversation header (snapshot):  name = profession ?? displayName   -> one label
#   member / sub-agent rows (live):  name and profession render separately -> two labels
# So a persona name kept only in displayName never reaches the header, while folding it
# into profession makes the member rows echo it. Both surfaces cannot be clean at once;
# LEAD_TITLE_WITH_NAME picks which one wins (1 = header shows the name, 0 = role only).
# The label is adapter-owned because persona professions are in-world titles (丐帮帮主),
# which would replace the role instead of sitting next to it.
function Set-LeadTitle([string]$platform) {
  $name   = ($script:map | Where-Object { $_.k -eq '{{lead.name}}' }).v
  $nameEn = ($script:map | Where-Object { $_.k -eq '{{lead.name_en}}' }).v
  $meta   = Join-Path $RepoRoot "adapters/$platform/meta.env"
  $base   = ''
  $baseEn = ''
  $withName = '1'
  if (Test-Path $meta) {
    $base     = Get-MetaValue $meta 'LEAD_TITLE_ZH'
    $baseEn   = Get-MetaValue $meta 'LEAD_TITLE_EN'
    $w        = Get-MetaValue $meta 'LEAD_TITLE_WITH_NAME'
    if ($w) { $withName = $w }
  }
  if (-not $base)   { $base   = ($script:map | Where-Object { $_.k -eq '{{lead.profession}}' }).v }
  if (-not $baseEn) { $baseEn = ($script:map | Where-Object { $_.k -eq '{{lead.profession_en}}' }).v }
  if (-not $base)   { $base   = '' }
  if (-not $baseEn) { $baseEn = '' }

  $title   = $base
  $titleEn = $baseEn
  if ($withName -ne '0') {
    if ($name   -and -not $base.StartsWith($name))     { $title   = "$name · $base" }
    if ($nameEn -and -not $baseEn.StartsWith($nameEn)) { $titleEn = "$nameEn · $baseEn" }
  }

  $script:map = @($script:map | Where-Object { $_.k -ne '{{lead.title}}' -and $_.k -ne '{{lead.title_en}}' })
  $script:map += @{ k='{{lead.title}}';    v=$title }
  $script:map += @{ k='{{lead.title_en}}'; v=$titleEn }
}

if (-not ($map | Where-Object { $_.k -eq '{{lead.name}}' }).v) {
  throw "persona $Persona is missing members.lead.name"
}

foreach ($role in $RoleKeys) {
  $key = '{{' + $role + '.catchphrase}}'
  $val = ($map | Where-Object { $_.k -eq $key }).v
  if (-not $val) { throw "persona $Persona is missing members.$role.catchphrase" }
}

function Render([string]$text) {
  foreach ($m in $map) { $text = $text.Replace($m.k, $m.v) }
  return $text
}

function Get-Frontmatter([string]$file, [string]$want) {
  $out = New-Object System.Collections.Generic.List[string]
  $cur = ''
  foreach ($line in Get-Content $file -Encoding UTF8) {
    if ($line -match '^### (.*\S)\s*$') { $cur = $Matches[1]; continue }
    if ($cur -eq $want) { $out.Add($line) }
  }
  return ($out -join "`n")
}

function Get-MetaValue([string]$file, [string]$key) {
  $hit = Select-String -Path $file -Pattern "^$key=(.*)$" | Select-Object -First 1
  if ($hit) { return $hit.Matches[0].Groups[1].Value.Trim() }
  return ''
}

function Get-LeadDir([string]$outdir) {
  # Platforms with LEAD_ROOT (codex, omp) keep the lead one level above their
  # agents directory in the platform's normal layout. With an explicit -Dir the
  # user owns the directory: everything stays inside it, so a preview never
  # writes outside the target and two previews cannot overwrite each other.
  if ($Dir) { return $outdir }
  return (Split-Path -Parent $outdir)
}

function Resolve-Target([string]$platform) {
  if ($Dir) {
    # With more than one target, give each platform its own subdirectory.
    $base = if ($script:targets.Count -gt 1) { Join-Path $Dir $platform } else { $Dir }
    # WorkBuddy packages keep agents in a subdirectory, so the preview must too
    # - otherwise the rendered package fails validation for a missing agents/.
    if ($platform -eq 'workbuddy') { return (Join-Path $base 'agents') }
    return $base
  }
  $meta = Join-Path $RepoRoot "adapters/$platform/meta.env"
  $key = if ($Scope -eq 'project') { 'PROJECT_REL' } else { 'USER_REL' }
  $rel = Get-MetaValue $meta $key
  if (-not $rel) {
    if ($key -eq 'PROJECT_REL') {
      throw "$platform has no project-level target - use the default user scope"
    }
    throw "adapter $platform meta.env missing $key"
  }
  $base = if ($Scope -eq 'project') { (Get-Location).Path } else { $env:USERPROFILE }
  return (Join-Path $base $rel)
}

function Test-PlatformAvailable([string]$p) {
  if ($Dir) { return $true }
  if ($Scope -eq 'project') {
    # A platform without PROJECT_REL (WorkBuddy) has no project-level target.
    # Reporting it available would make Resolve-Target throw and abort the whole
    # "-p all -s project" run instead of simply skipping it. Even with a
    # PROJECT_REL, "all" only targets platforms whose directory already exists
    # in the project, so it never scatters platform folders into an empty repo.
    $rel = Get-MetaValue (Join-Path $RepoRoot "adapters/$p/meta.env") 'PROJECT_REL'
    if (-not $rel) { return $false }
    return (Test-Path -PathType Container (Join-Path (Get-Location).Path $rel))
  }
  switch ($p) {
    'codebuddy' { return (Test-Path (Join-Path $env:USERPROFILE '.codebuddy')) }
    'claude'    { return (Test-Path (Join-Path $env:USERPROFILE '.claude')) }
    'opencode'  { return (Test-Path (Join-Path $env:USERPROFILE '.config/opencode')) }
    'codex'     { return (Test-Path (Join-Path $env:USERPROFILE '.codex')) }
    'workbuddy' { return (Test-Path (Join-Path $env:USERPROFILE '.workbuddy')) }
    'omp'       { return (Test-Path (Join-Path $env:USERPROFILE '.omp')) }
    default     { return $false }
  }
}

$script:targets = @()
if ($Platform -eq 'all') {
  foreach ($p in $AllPlatforms) {
    if (Test-PlatformAvailable $p) { $script:targets += $p } else { Write-Say "skip: $p (config dir not found)" }
  }
} else {
  if ($AllPlatforms -notcontains $Platform) { throw "unknown platform: $Platform (see -List)" }
  $script:targets = @($Platform)
}

if ($script:targets.Count -eq 0) { throw 'no target platform available' }

# Custom experts live in marketplaces\my-experts and are scanned through a
# dedicated channel, not through known_marketplaces.json: the app's
# CustomExpertRepo reads that directory's marketplace.json plugins[] directly.
# marketplaces\experts is the other market - builtin/official experts - so a
# custom package dropped there is ignored. Creating the index when missing
# matters: without it the app reports experts=0 and the Expert Center is empty.
function Register-WorkBuddyMarketplace {
  $mf = Join-Path $env:USERPROFILE '.workbuddy\plugins\marketplaces\my-experts\.codebuddy-plugin\marketplace.json'
  $desc = 'A multi-role software delivery team: PRD, architecture, code, tests. Lead orchestrates only.'

  if (-not (Test-Path $mf)) {
    # Not $dir: PowerShell is case-insensitive, so that would clobber the -Dir
    # parameter and send every later platform into this marketplace folder.
    $mfDir = Split-Path $mf -Parent
    if (-not (Test-Path $mfDir)) { New-Item -ItemType Directory -Path $mfDir -Force | Out-Null }
    $initial = @(
      '{',
      '  "name": "my-experts",',
      '  "description": "my-experts marketplace (auto-generated)",',
      '  "plugins": [',
      '    {',
      '      "name": "amazing-dev-team",',
      '      "source": "./plugins/amazing-dev-team",',
      "      `"description`": `"$desc`"",
      '    }',
      '  ]',
      '}'
    ) -join "`r`n"
    [IO.File]::WriteAllText($mf, $initial + "`r`n", (New-Object Text.UTF8Encoding($false)))
    Write-Say '  marketplace: created my-experts index with amazing-dev-team'
    return
  }

  $raw = [IO.File]::ReadAllText($mf)
  if ($raw -match '"amazing-dev-team"') { Write-Say '  marketplace: already registered'; return }

  $entryJson = '{"name": "amazing-dev-team", "source": "./plugins/amazing-dev-team", "description": "' + $desc + '"}'
  $entryLines = @(
    '    {',
    '      "name": "amazing-dev-team",',
    '      "source": "./plugins/amazing-dev-team",',
    "      `"description`": `"$desc`"",
    '    }'
  )

  # A single-line array such as `"plugins": []` must be spliced between its
  # brackets; appending a block after the line would put the entry outside the
  # array and leave invalid JSON behind.
  $inline = [regex]::Match($raw, '"plugins"\s*:\s*\[([^\]\r\n]*)\]')
  if ($inline.Success) {
    $inner = $inline.Groups[1].Value.Trim()
    if ($inner -eq '') { $newInner = $entryJson }
    elseif ($inner.EndsWith(',')) { $newInner = $inner + ' ' + $entryJson }
    else { $newInner = $inner + ', ' + $entryJson }
    $g = $inline.Groups[1]
    $result = $raw.Substring(0, $g.Index) + $newInner + $raw.Substring($g.Index + $g.Length)
  } else {
    # Multi-line array: append an entry before the closing bracket, with a
    # trailing comma only when the array already holds something.
    $isEmpty = $true
    try {
      $parsed = $raw | ConvertFrom-Json
      if ($parsed.plugins -and @($parsed.plugins).Count -gt 0) { $isEmpty = $false }
    } catch { $isEmpty = $false }
    $nl = if ($raw -match "`r`n") { "`r`n" } else { "`n" }
    $out = New-Object System.Collections.Generic.List[string]
    $done = $false
    foreach ($line in ($raw -split "`r?`n")) {
      if (-not $done -and $line -match '"plugins"\s*:\s*\[') {
        $out.Add($line)
        for ($i = 0; $i -lt $entryLines.Count; $i++) {
          $e = $entryLines[$i]
          if ($i -eq ($entryLines.Count - 1) -and -not $isEmpty) { $e = $e + ',' }
          $out.Add($e)
        }
        $done = $true
      } else {
        $out.Add($line)
      }
    }
    if (-not $done) {
      Write-Say '  warning: could not find the plugins array in marketplace.json - register the package manually'
      return
    }
    $result = ($out -join $nl).TrimEnd() + $nl
  }

  try { $null = $result | ConvertFrom-Json }
  catch {
    Write-Say '  warning: marketplace.json would become invalid JSON - left unchanged'
    return
  }
  Copy-Item $mf "$mf.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  [IO.File]::WriteAllText($mf, $result, (New-Object Text.UTF8Encoding($false)))
  Write-Say '  marketplace: registered amazing-dev-team (backup kept beside the index)'
}

# Remove the entry this script added, so an uninstall leaves no ghost expert in
# the Expert Center. Only the block we wrote ourselves is touched.
function Unregister-WorkBuddyMarketplace {
  $mf = Join-Path $env:USERPROFILE '.workbuddy\plugins\marketplaces\my-experts\.codebuddy-plugin\marketplace.json'
  if (-not (Test-Path $mf)) { return }
  $raw = [IO.File]::ReadAllText($mf)
  if ($raw -notmatch '"amazing-dev-team"') { return }
  $nl = if ($raw -match "`r`n") { "`r`n" } else { "`n" }
  $lines = $raw -split "`r?`n"
  $idx = -1
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '"name"\s*:\s*"amazing-dev-team"') { $idx = $i; break }
  }

  # Locate the object by its braces instead of assuming a fixed line count: an
  # index written as one object per line (or compacted) must survive intact.
  # Also drop the comma left behind when the removed entry was the last one.
  $result = $null
  if ($idx -ge 0) {
    $candidate = $null
    # Inline plugins array on one line (e.g. after a register, or a minified
    # index): cut just the object out of the line.
    if ($lines[$idx] -match '"plugins"\s*:\s*\[' -and $lines[$idx] -match '\]') {
      $line = $lines[$idx]
      $newLine = [regex]::Replace($line, ',\s*\{[^{}]*"name"\s*:\s*"amazing-dev-team"[^{}]*\}', '')
      if ($newLine -eq $line) {
        $newLine = [regex]::Replace($line, '\{[^{}]*"name"\s*:\s*"amazing-dev-team"[^{}]*\}\s*,?\s*', '')
      }
      $lines[$idx] = $newLine
      $candidate = (($lines -join $nl).TrimEnd() + $nl)
    } else {
      if ($lines[$idx] -match '\{' -and $lines[$idx] -match '\}') {
        $start = $idx; $end = $idx
      } else {
        $start = $idx
        while ($start -gt 0 -and $lines[$start] -notmatch '\{') { $start-- }
        $end = $idx
        while ($end -lt ($lines.Count - 1) -and $lines[$end] -notmatch '\}') { $end++ }
      }
      $keep = New-Object System.Collections.Generic.List[string]
      for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($i -ge $start -and $i -le $end) { continue }
        $keep.Add($lines[$i])
      }
      for ($i = 1; $i -lt $keep.Count; $i++) {
        if ($keep[$i] -match '^\s*\]\s*,?\s*$') {
          $j = $i - 1
          while ($j -ge 0 -and $keep[$j] -match '^\s*$') { $j-- }
          if ($j -ge 0 -and $keep[$j] -match ',\s*$') {
            $keep[$j] = [regex]::Replace($keep[$j], ',\s*$', '')
          }
          break
        }
      }
      $candidate = ($keep -join $nl).TrimEnd() + $nl
    }
    if ($candidate -and $candidate -notmatch ',\s*[}\]]') {
      try {
        $null = $candidate | ConvertFrom-Json
        if ($candidate -notmatch '"amazing-dev-team"') { $result = $candidate }
      } catch { $result = $null }
    }
  }

  if ($null -eq $result) {
    # Unusual layout (e.g. the whole index on one line): JSON-aware rewrite.
    $parsed = $null
    try { $parsed = $raw | ConvertFrom-Json } catch { $parsed = $null }
    if ($null -eq $parsed -or $null -eq $parsed.plugins) {
      Write-Say '  warning: could not safely remove amazing-dev-team from marketplace.json - remove it manually'
      return
    }
    $before = @($parsed.plugins).Count
    $kept = @($parsed.plugins | Where-Object { -not $_ -or $_.name -ne 'amazing-dev-team' })
    if ($kept.Count -eq $before) {
      Write-Say '  warning: could not safely remove amazing-dev-team from marketplace.json - remove it manually'
      return
    }
    $parsed.plugins = $kept
    $result = ($parsed | ConvertTo-Json -Depth 20) + $nl
  }

  Copy-Item $mf "$mf.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  [IO.File]::WriteAllText($mf, $result, (New-Object Text.UTF8Encoding($false)))
  Write-Say '  marketplace: removed amazing-dev-team (backup kept beside the index)'
}

foreach ($p in $script:targets) {
  $outdir = Resolve-Target $p
  $fmFile = Join-Path $RepoRoot "adapters/$p/frontmatter.txt"
  if (-not (Test-Path $fmFile)) { throw "adapter missing frontmatter: $fmFile" }
  Set-LeadTitle $p

  $metaFile = Join-Path $RepoRoot "adapters/$p/meta.env"
  function Get-Meta([string]$key, [string]$default) {
    $v = $null
    if (Test-Path $metaFile) {
      $line = Get-Content $metaFile -Encoding UTF8 | Where-Object { $_ -match "^$key=" } | Select-Object -First 1
      if ($line) { $v = ($line -split '=', 2)[1] }
    }
    if ([string]::IsNullOrWhiteSpace($v)) { return $default } else { return $v }
  }
  $ext      = Get-Meta 'EXT' 'md'
  $leadExt  = Get-Meta 'LEAD_EXT' $ext
  $fmt      = Get-Meta 'FORMAT' 'yaml'
  $leadFmt  = Get-Meta 'LEAD_FORMAT' $fmt
  $footerF  = Get-Meta 'FOOTER' ''
  $footerEx = Get-Meta 'FOOTER_EXT' $ext
  $leadRoot = Get-Meta 'LEAD_ROOT' ''

  Write-Say ''
  Write-Say "[$p] persona=$Persona scope=$Scope -> $outdir"

  if ($Uninstall) {
    foreach ($role in $Roles) {
      $uExt = $ext; $uDir = $outdir
      if ($role -eq 'amazing-dev-lead' -and $leadRoot) {
        $uExt = $leadExt; $uDir = Get-LeadDir $outdir
      }
      $f = Join-Path $uDir "$role.$uExt"
      if (Test-Path $f) {
        if ($DryRun) { Write-Say "  would remove $f" }
        else { Remove-Item $f -Force; Write-Say "  removed $f" }
      }
    }
    # WorkBuddy keeps a manifest and a marketplace entry around the agents.
    # Leaving them behind produces an expert with no agents in the UI.
    if ($p -eq 'workbuddy') {
      $trimmed = $outdir.TrimEnd('\', '/')
    $pkg = if ($trimmed -match '\\agents$') { Split-Path $trimmed -Parent } else { $trimmed }
      $manifest = Join-Path $pkg '.codebuddy-plugin\plugin.json'
      if ($DryRun) {
        Write-Say "  would remove the manifest, settings.json, avatars, README and $pkg"
        Write-Say '  would unregister amazing-dev-team from the marketplace index'
      } else {
        # Remove only what this script generated, so anything the user added to
        # the package survives.
        foreach ($f in @($manifest, (Join-Path $pkg 'settings.json'), (Join-Path $pkg 'README.md'))) {
          if (Test-Path $f) { Remove-Item $f -Force; Write-Say "  removed $f" }
        }
        $av = Join-Path $pkg 'avatars'
        if (Test-Path $av) {
          Get-ChildItem $av -Filter '*.png' -ErrorAction SilentlyContinue |
            ForEach-Object { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
          Write-Say "  removed $av"
        }
        foreach ($d in @((Join-Path $pkg '.codebuddy-plugin'), $av, (Join-Path $pkg 'agents'), $pkg)) {
          if ((Test-Path $d) -and -not (Get-ChildItem $d -Force -ErrorAction SilentlyContinue)) {
            Remove-Item $d -Force -ErrorAction SilentlyContinue
          }
        }
        if (-not $Dir) { Unregister-WorkBuddyMarketplace }
      }
    }
    continue
  }

  $pending = @()

  foreach ($role in $Roles) {
    $roleExt = $ext; $roleDir = $outdir; $roleFmt = $fmt
    if ($role -eq 'amazing-dev-lead' -and $leadRoot) {
      # omp keeps the lead one level up as a plain-Markdown prompt file,
      # injected with --append-system-prompt rather than registered as an agent.
      $roleExt = $leadExt; $roleDir = Get-LeadDir $outdir; $roleFmt = $leadFmt
    }
    $fm = Get-Frontmatter $fmFile "$role.$roleExt"
    if (-not $fm) { throw "no frontmatter for $role.$roleExt in $p adapter" }

    $body = Get-Content (Join-Path $RepoRoot "roles/$role.md") -Raw -Encoding UTF8
    if ($role -eq 'amazing-dev-lead') {
      $orch = Get-Content (Join-Path $RepoRoot "adapters/$p/orchestration.md") -Raw -Encoding UTF8
      $body = $orch.TrimEnd() + "`n`n" + $body.TrimEnd()
    } else {
      $collab = Get-Content (Join-Path $RepoRoot "adapters/$p/collab.md") -Raw -Encoding UTF8
      $body = $body.TrimEnd() + "`n`n" + $collab.TrimEnd()
    }

    if ($roleFmt -eq 'raw') {
      $content = $fm.TrimEnd() + "`n`n" + $body + "`n"
      if ($footerF -and $roleExt -eq $footerEx) {
        $footPath = Join-Path $RepoRoot "adapters/$p/$footerF"
        if (Test-Path $footPath) {
          $content = $content + "`n" + (Get-Content $footPath -Raw -Encoding UTF8).TrimEnd() + "`n"
        }
      }
    } else {
      $content = "---`n" + $fm.TrimEnd() + "`n---`n`n" + $body + "`n"
    }
    $content = Render $content
    if ($content -match '\{\{') {
      throw "$role.$roleExt rendered with an unresolved {{...}} placeholder - check roles/ and adapters/$p"
    }
    $out = Join-Path $roleDir "$role.$roleExt"

    if ($DryRun) {
      $lines = ($content -split "`n").Count
      Write-Say "  would write $out ($lines lines)"
    } else {
      $pending += [pscustomobject]@{ Path = $out; Content = $content }
    }
  }

  # Two phases: render everything first, then write, so a failure halfway
  # never leaves a mixed set (new lead + stale QA) on disk.
  if (-not $DryRun -and $pending.Count -gt 0) {
    if (-not (Test-Path $outdir)) {
      New-Item -ItemType Directory -Path $outdir -Force | Out-Null
    }
    foreach ($item in $pending) {
      [IO.File]::WriteAllText($item.Path, $item.Content, (New-Object Text.UTF8Encoding($false)))
      Write-Say "  wrote $($item.Path)"
    }
  }

  # WorkBuddy only scans marketplaces registered in known_marketplaces.json, and a
  # team package needs more than agents: manifest, settings.json, avatars, README.
  if ($p -eq 'workbuddy') {
    $trimmed = $outdir.TrimEnd('\', '/')
    $pkg = if ($trimmed -match '\\agents$') { Split-Path $trimmed -Parent } else { $trimmed }
    # Defined before the dry-run branch: it previews the avatar overlay, and
    # leaving the assignment in the write branch only made -DryRun throw.
    $adapter = Join-Path $RepoRoot 'adapters/workbuddy'
    $manifest = Join-Path $pkg '.codebuddy-plugin\plugin.json'
    if ($DryRun) {
      Write-Say "  would write $manifest"
      Write-Say "  would write $pkg\settings.json, $pkg\avatars\*.png, $pkg\README.md"
      if (Test-Path (Join-Path $adapter ('avatars\' + $Persona))) {
        Write-Say "  would overlay persona avatars from avatars\$Persona\"
      }
      Write-Say '  would register amazing-dev-team in the my-experts marketplace index'
    } else {
      # Not $dir: see Register-WorkBuddyMarketplace - it would clobber -Dir.
      $manifestDir = Split-Path $manifest -Parent
      if (-not (Test-Path $manifestDir)) { New-Item -ItemType Directory -Path $manifestDir -Force | Out-Null }
      $tpl = [IO.File]::ReadAllText((Join-Path $RepoRoot 'adapters/workbuddy/plugin.json'))
      $rendered = Render $tpl
      if ($rendered -match '\{\{') { throw 'plugin.json rendered with an unresolved {{...}} placeholder' }
      [IO.File]::WriteAllText($manifest, $rendered, (New-Object Text.UTF8Encoding($false)))
      Write-Say "  wrote $manifest"

      Copy-Item (Join-Path $adapter 'settings.json') (Join-Path $pkg 'settings.json') -Force
      Write-Say "  wrote $pkg\settings.json"
      $avatars = Join-Path $pkg 'avatars'
      if (-not (Test-Path $avatars)) { New-Item -ItemType Directory -Path $avatars -Force | Out-Null }
      Copy-Item (Join-Path $adapter 'avatars\*.png') $avatars -Force
      # The role icons are persona-agnostic: an alias changes the text in
      # the app, not the picture. A persona subdirectory ships only the files it
      # genuinely overrides (today: the lead portrait), and anything it does not
      # ship falls back to the icon — so partial packs stay valid.
      $overrides = 0
      $personaAvatars = Join-Path $adapter ('avatars\' + $Persona)
      if (Test-Path $personaAvatars) {
        Get-ChildItem -Path $personaAvatars -Filter '*.png' | ForEach-Object {
          Copy-Item $_.FullName $avatars -Force
          $overrides++
        }
      }
      $iconCount = @(Get-ChildItem -Path (Join-Path $adapter 'avatars') -Filter '*.png' -File).Count
      Write-Say "  wrote $avatars ($iconCount icons + $overrides persona override(s))"
      Copy-Item (Join-Path $adapter 'README.md') (Join-Path $pkg 'README.md') -Force
      Write-Say "  wrote $pkg\README.md"

      # A -Dir run is a preview/scratch install; never touch the real index.
      if (-not $Dir) { Register-WorkBuddyMarketplace }
    }
  }
}

Write-Say ''
if ($DryRun) { Write-Say 'dry run: nothing written' } else { Write-Say "done. persona=$Persona" }

# omp has no primary-agent concept: the lead is a prompt file injected at
# launch. Print the command so "installed but not in character" cannot happen.
if (-not $DryRun -and -not $Uninstall -and $script:targets -contains 'omp') {
  $ompDir = Resolve-Target 'omp'
  $ompLead = Join-Path (Get-LeadDir $ompDir) 'amazing-dev-lead.md'
  Write-Host ''
  Write-Host 'omp: start the team lead with'
  Write-Host "  omp --append-system-prompt `"$ompLead`""
}

# Two platforms have a second directory that silently shadows the real one.
# A leftover there makes the install look like a no-op, so warn instead of
# letting the user debug it blind. Never delete: it may not be ours.
function Test-Shadow {
  param([string]$Wrong, [string]$Real, [string]$Hint)
  if (-not (Test-Path $Wrong)) { return }
  $stale = @(Get-ChildItem $Wrong -Filter 'amazing-dev-*.md' -ErrorAction SilentlyContinue)
  if ($stale.Count -eq 0) { return }
  Write-Host ''
  Write-Host "warning: $Wrong holds $($stale.Count) stale amazing-dev-*.md file(s) that shadow $Real" -ForegroundColor Yellow
  Write-Host "         $Hint" -ForegroundColor Yellow
}

if (-not $DryRun -and -not $Dir -and $Scope -eq 'user') {
  if ($targets -contains 'opencode') {
    Test-Shadow (Join-Path $env:USERPROFILE '.opencode\agents') (Join-Path $env:USERPROFILE '.config\opencode\agents') 'move them away, then run: opencode service restart'
  }
}
