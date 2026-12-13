# amazing-software-team installer (Windows / PowerShell)
# Renders a persona + a platform adapter into the platform's agent directory.
[CmdletBinding()]
param(
  [string]$Platform = $(if ($env:AST_PLATFORM) { $env:AST_PLATFORM } else { 'all' }),
  [string]$Persona  = $(if ($env:AST_PERSONA)  { $env:AST_PERSONA }  else { 'plain' }),
  [string]$Scope    = $(if ($env:AST_SCOPE)    { $env:AST_SCOPE }    else { 'user' }),
  [string]$Dir      = '',
  [switch]$DryRun,
  [switch]$Uninstall,
  [switch]$List,
  [switch]$Help
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Roles = @('amazing-software-lead','amazing-software-product-manager','amazing-software-architect','amazing-software-engineer','amazing-software-qa-engineer')
$AllPlatforms = @('codebuddy','claude','opencode','omp','workbuddy')

function Write-Say([string]$msg) { Write-Host $msg }

function Show-Usage {
  @"
amazing-software-team installer

Usage: bin\install.ps1 [options]

  -Platform <name>   codebuddy | claude | opencode | omp | workbuddy | all   (default: all)
  -Persona <name>    plain | wuxia | legend | sanguo | shuihu | xiyou | honglou  (default: plain)
  -Scope <scope>     user | project                              (default: user)
  -Dir <path>        explicit target directory (overrides scope)
  -DryRun            print what would be written, write nothing
  -Uninstall         remove installed amazing-software-*.md from the target
  -List              list available personas and platforms
  -Help              this help

Environment variables (same meaning as the flags):
  AST_PLATFORM  AST_PERSONA  AST_SCOPE

Examples:
  .\bin\install.ps1 -Platform claude -Persona wuxia
  `$env:AST_PERSONA='legend'; .\bin\install.ps1 -Platform all
  .\bin\install.ps1 -Platform omp -Uninstall
"@ | Write-Host
}

if ($Help) { Show-Usage; return }

if ($List) {
  Write-Say 'personas:'
  Get-ChildItem (Join-Path $RepoRoot 'personas') -Filter *.yml | Sort-Object Name | ForEach-Object {
    $id = $_.BaseName
    $zh = (Select-String -Path $_.FullName -Pattern '^  zh: "(.*)"' | Select-Object -First 1).Matches[0].Groups[1].Value
    Write-Say ("  {0,-10} {1}" -f $id, $zh)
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

$map = @(
  @{ k='{{lead.name}}';        v=(Get-Field $PersonaFile 'lead' 'name') },
  @{ k='{{lead.profession}}';  v=(Get-Field $PersonaFile 'lead' 'profession') },
  @{ k='{{pm.name}}';          v=(Get-Field $PersonaFile 'pm' 'name') },
  @{ k='{{pm.profession}}';    v=(Get-Field $PersonaFile 'pm' 'profession') },
  @{ k='{{architect.name}}';   v=(Get-Field $PersonaFile 'architect' 'name') },
  @{ k='{{architect.profession}}'; v=(Get-Field $PersonaFile 'architect' 'profession') },
  @{ k='{{engineer.name}}';    v=(Get-Field $PersonaFile 'engineer' 'name') },
  @{ k='{{engineer.profession}}'; v=(Get-Field $PersonaFile 'engineer' 'profession') },
  @{ k='{{qa.name}}';          v=(Get-Field $PersonaFile 'qa' 'name') },
  @{ k='{{qa.profession}}';    v=(Get-Field $PersonaFile 'qa' 'profession') },
  @{ k='{{lead.catchphrase}}';     v=(Get-Field $PersonaFile 'lead' 'catchphrase') },
  @{ k='{{pm.catchphrase}}';       v=(Get-Field $PersonaFile 'pm' 'catchphrase') },
  @{ k='{{architect.catchphrase}}'; v=(Get-Field $PersonaFile 'architect' 'catchphrase') },
  @{ k='{{engineer.catchphrase}}'; v=(Get-Field $PersonaFile 'engineer' 'catchphrase') },
  @{ k='{{qa.catchphrase}}';       v=(Get-Field $PersonaFile 'qa' 'catchphrase') },
  @{ k='{{lead.name_en}}';          v=(Get-Field $PersonaFile 'lead' 'name_en') },
  @{ k='{{lead.profession_en}}';    v=(Get-Field $PersonaFile 'lead' 'profession_en') },
  @{ k='{{pm.name_en}}';            v=(Get-Field $PersonaFile 'pm' 'name_en') },
  @{ k='{{pm.profession_en}}';      v=(Get-Field $PersonaFile 'pm' 'profession_en') },
  @{ k='{{architect.name_en}}';     v=(Get-Field $PersonaFile 'architect' 'name_en') },
  @{ k='{{architect.profession_en}}'; v=(Get-Field $PersonaFile 'architect' 'profession_en') },
  @{ k='{{engineer.name_en}}';      v=(Get-Field $PersonaFile 'engineer' 'name_en') },
  @{ k='{{engineer.profession_en}}'; v=(Get-Field $PersonaFile 'engineer' 'profession_en') },
  @{ k='{{qa.name_en}}';            v=(Get-Field $PersonaFile 'qa' 'name_en') },
  @{ k='{{qa.profession_en}}';      v=(Get-Field $PersonaFile 'qa' 'profession_en') }
)

if (-not ($map | Where-Object { $_.k -eq '{{lead.name}}' }).v) {
  throw "persona $Persona is missing members.lead.name"
}

foreach ($role in 'lead','pm','architect','engineer','qa') {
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

function Resolve-Target([string]$platform) {
  if ($Dir) {
    # With more than one target, give each platform its own subdirectory.
    if ($script:targets.Count -gt 1) { return (Join-Path $Dir $platform) }
    return $Dir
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
    # "-p all -s project" run instead of simply skipping it.
    $rel = Get-MetaValue (Join-Path $RepoRoot "adapters/$p/meta.env") 'PROJECT_REL'
    return [bool]$rel
  }
  switch ($p) {
    'codebuddy' { return (Test-Path (Join-Path $env:USERPROFILE '.codebuddy')) }
    'claude'    { return (Test-Path (Join-Path $env:USERPROFILE '.claude')) }
    'opencode'  { return (Test-Path (Join-Path $env:USERPROFILE '.config/opencode')) }
    'omp'       { return (Test-Path (Join-Path $env:USERPROFILE '.omp')) }
    'workbuddy' { return (Test-Path (Join-Path $env:USERPROFILE '.workbuddy')) }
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

# WorkBuddy discovers experts through the marketplace index. The app may rebuild
# it on scan, but not necessarily when we drop a package in, so add the entry
# ourselves. Back up first; never touch an existing entry.
function Register-WorkBuddyMarketplace {
  $mf = Join-Path $env:USERPROFILE '.workbuddy\plugins\marketplaces\experts\.codebuddy-plugin\marketplace.json'
  if (-not (Test-Path $mf)) { Write-Say '  note: marketplace index not found, skip registration'; return }
  $raw = [IO.File]::ReadAllText($mf)
  if ($raw -match '"amazing-software-team"') { Write-Say '  marketplace: already registered'; return }
  Copy-Item $mf "$mf.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  $entry = @(
    '  {',
    '   "name": "amazing-software-team",',
    '   "source": "./plugins/amazing-software-team",',
    '   "description": "Multi-role software team SOP: PRD, architecture, code, tests. Lead orchestrates only.",',
    '   "version": "1.0.0"',
    '  },'
  )
  $out = New-Object System.Text.StringBuilder
  $done = $false
  foreach ($line in ($raw -split "`r?`n")) {
    [void]$out.AppendLine($line)
    if (-not $done -and $line -match '"plugins"\s*:\s*\[') {
      foreach ($e in $entry) { [void]$out.AppendLine($e) }
      $done = $true
    }
  }
  [IO.File]::WriteAllText($mf, $out.ToString(), (New-Object Text.UTF8Encoding($false)))
  Write-Say '  marketplace: registered amazing-software-team (backup kept beside the index)'
}

# Remove the entry this script added, so an uninstall leaves no ghost expert in
# the Expert Center. Only the six-line block we wrote ourselves is touched.
function Unregister-WorkBuddyMarketplace {
  $mf = Join-Path $env:USERPROFILE '.workbuddy\plugins\marketplaces\experts\.codebuddy-plugin\marketplace.json'
  if (-not (Test-Path $mf)) { return }
  $raw = [IO.File]::ReadAllText($mf)
  $nl = if ($raw -match "`r`n") { "`r`n" } else { "`n" }
  $lines = $raw -split "`r?`n"
  $idx = -1
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '"name":\s*"amazing-software-team"') { $idx = $i; break }
  }
  if ($idx -lt 0) { return }
  Copy-Item $mf "$mf.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  $keep = New-Object System.Collections.Generic.List[string]
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($i -ge ($idx - 1) -and $i -le ($idx + 4)) { continue }
    $keep.Add($lines[$i])
  }
  [IO.File]::WriteAllText($mf, (($keep -join $nl).TrimEnd() + $nl), (New-Object Text.UTF8Encoding($false)))
  Write-Say '  marketplace: removed amazing-software-team (backup kept beside the index)'
}

foreach ($p in $script:targets) {
  $outdir = Resolve-Target $p
  $fmFile = Join-Path $RepoRoot "adapters/$p/frontmatter.txt"
  if (-not (Test-Path $fmFile)) { throw "adapter missing frontmatter: $fmFile" }

  Write-Say ''
  Write-Say "[$p] persona=$Persona scope=$Scope -> $outdir"

  if ($Uninstall) {
    foreach ($role in $Roles) {
      $f = Join-Path $outdir "$role.md"
      if (Test-Path $f) {
        if ($DryRun) { Write-Say "  would remove $f" }
        else { Remove-Item $f -Force; Write-Say "  removed $f" }
      }
    }
    # WorkBuddy keeps a manifest and a marketplace entry around the agents.
    # Leaving them behind produces an expert with no agents in the UI.
    if ($p -eq 'workbuddy') {
      $pkg = Split-Path ($outdir.TrimEnd('\', '/')) -Parent
      $manifest = Join-Path $pkg '.codebuddy-plugin\plugin.json'
      if ($DryRun) {
        Write-Say "  would remove $manifest"
        Write-Say '  would unregister amazing-software-team from the marketplace index'
      } else {
        if (Test-Path $manifest) { Remove-Item $manifest -Force; Write-Say "  removed $manifest" }
        foreach ($d in @((Join-Path $pkg '.codebuddy-plugin'), (Join-Path $pkg 'agents'), $pkg)) {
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
    $fm = Get-Frontmatter $fmFile "$role.md"
    if (-not $fm) { throw "no frontmatter for $role.md in $p adapter" }

    $body = Get-Content (Join-Path $RepoRoot "roles/$role.md") -Raw -Encoding UTF8
    if ($role -eq 'amazing-software-lead') {
      $orch = Get-Content (Join-Path $RepoRoot "adapters/$p/orchestration.md") -Raw -Encoding UTF8
      $body = $orch.TrimEnd() + "`n`n" + $body.TrimEnd()
    } else {
      $collab = Get-Content (Join-Path $RepoRoot "adapters/$p/collab.md") -Raw -Encoding UTF8
      $body = $body.TrimEnd() + "`n`n" + $collab.TrimEnd()
    }

    $content = "---`n" + $fm.TrimEnd() + "`n---`n`n" + $body + "`n"
    $content = Render $content
    if ($content -match '\{\{') {
      throw "$role.md rendered with an unresolved {{...}} placeholder - check roles/ and adapters/$p"
    }
    $out = Join-Path $outdir "$role.md"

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

  # WorkBuddy loads expert packages, not a plain agents/ directory, so the
  # package root needs a manifest and the marketplace needs an index entry.
  if ($p -eq 'workbuddy') {
    $pkg = Split-Path ($outdir.TrimEnd('\', '/')) -Parent
    $manifest = Join-Path $pkg '.codebuddy-plugin\plugin.json'
    if ($DryRun) {
      Write-Say "  would write $manifest"
      Write-Say '  would register amazing-software-team in the experts marketplace index'
    } else {
      $dir = Split-Path $manifest -Parent
      if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
      $tpl = [IO.File]::ReadAllText((Join-Path $RepoRoot 'adapters/workbuddy/plugin.json'))
      $rendered = Render $tpl
      if ($rendered -match '\{\{') { throw 'plugin.json rendered with an unresolved {{...}} placeholder' }
      [IO.File]::WriteAllText($manifest, $rendered, (New-Object Text.UTF8Encoding($false)))
      Write-Say "  wrote $manifest"
      # A -Dir run is a preview/scratch install; never touch the real index.
      if (-not $Dir) { Register-WorkBuddyMarketplace }
    }
  }
}

Write-Say ''
if ($DryRun) { Write-Say 'dry run: nothing written' } else { Write-Say "done. persona=$Persona" }

# Two platforms have a second directory that silently shadows the real one.
# A leftover there makes the install look like a no-op, so warn instead of
# letting the user debug it blind. Never delete: it may not be ours.
function Test-Shadow {
  param([string]$Wrong, [string]$Real, [string]$Hint)
  if (-not (Test-Path $Wrong)) { return }
  $stale = @(Get-ChildItem $Wrong -Filter 'amazing-software-*.md' -ErrorAction SilentlyContinue)
  if ($stale.Count -eq 0) { return }
  Write-Host ''
  Write-Host "warning: $Wrong holds $($stale.Count) stale amazing-software-*.md file(s) that shadow $Real" -ForegroundColor Yellow
  Write-Host "         $Hint" -ForegroundColor Yellow
}

if (-not $DryRun -and -not $Dir -and $Scope -eq 'user') {
  if ($targets -contains 'opencode') {
    Test-Shadow (Join-Path $env:USERPROFILE '.opencode\agents') (Join-Path $env:USERPROFILE '.config\opencode\agents') 'move them away, then run: opencode service restart'
  }
  if ($targets -contains 'omp') {
    Test-Shadow (Join-Path $env:USERPROFILE '.omp\agents') (Join-Path $env:USERPROFILE '.omp\agent\agents') 'move them away - omp has no service cache, it takes effect at once'
  }
}
