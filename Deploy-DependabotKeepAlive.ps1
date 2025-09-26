
<# 
Deploy Dependabot keep-alive & watchdog using content templates (production-ready).

Prereqs:
  - PowerShell 7+
  - git
  - GitHub CLI (gh) and `gh auth login`
  - PAT with scopes: read:org, repo, workflow (used for org secret ORG_READ_TOKEN)

Examples:

  # Basic, hosted runners by default
  ./Deploy-DependabotKeepAlive.ps1 `
    -TargetOrg "my-org" `
    -TeamHandle "@my-org/dependency-maintainers" `
    -RepoFilter ".*" `
    -OrgReadToken "<PAT>"

  # Self-hosted defaults for per-repo caller + strict templates
  ./Deploy-DependabotKeepAlive.ps1 `
    -TargetOrg "sujithq-org" `
    -UseSelfHostedForPerRepoSchedule `
    -RunnerLabels '["self-hosted","dependabot"]' `
    -TeamHandle "@sujithq-org/dependency-maintainers" `
    -OrgReadToken $env:GH_ORG_READ_TOKEN `
    -StrictTemplates

  # Explicit repos and excludes + override variables
  ./Deploy-DependabotKeepAlive.ps1 `
    -TargetOrg "another-org" `
    -Repos "web-portal","api-gateway","another-org/tools" `
    -ExcludeRepos "api-gateway" `
    -Variables @{ CUTOFF_DAYS = 60 } `
    -OrgReadToken "<PAT>"
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$TargetOrg,
  [string]$PlatformRepo = "keep-dependabot-alive",
  [string]$TeamHandle = "",
  [string]$RunnerLabels = '["ubuntu-latest"]',  # default runner for reusable
  [switch]$UseSelfHostedForPerRepoSchedule,     # default runner for per-repo caller
  [switch]$IncludeWatchdog = $true,
  [switch]$IncludePerRepoCaller = $true,
  [string]$RepoFilter = ".*",
  [switch]$PrivatePlatformRepo = $true,
  [string]$OrgReadToken,
  [string]$TemplateDir = "./templates",
  [hashtable]$Variables = @{},
  [switch]$StrictTemplates,
  [string[]]$Repos,
  [string[]]$ExcludeRepos
)

# --------------- helpers ---------------
function Assert-Tool($name) {
  if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
    throw "$name not found. Please install $name."
  }
}
function Exec($cmd, [switch]$IgnoreError) {
  Write-Host ">> $cmd" -ForegroundColor DarkGray
  $p = Start-Process pwsh -ArgumentList "-NoProfile","-Command",$cmd -NoNewWindow -PassThru -Wait
  if ($p.ExitCode -ne 0 -and -not $IgnoreError) { throw "Command failed: $cmd" }
}
function Ensure-GitIdent {
  if (-not (git config --get user.name))  { Exec 'git config --global user.name "dependabot-ops"' }
  if (-not (git config --get user.email)) { Exec 'git config --global user.email "noreply@users.noreply.github.com"' }
}
function Render-Template([string]$TemplatePath, [hashtable]$Vars, [switch]$Strict) {
  if (-not (Test-Path $TemplatePath)) { throw "Template not found: $TemplatePath" }
  $content = Get-Content -Raw -Path $TemplatePath

  foreach ($k in $Vars.Keys) {
    $pattern = '{{' + [regex]::Escape($k) + '}}'
    $content = [regex]::Replace($content, $pattern, [string]$Vars[$k])
  }

  if ($Strict) {
    $left = [regex]::Matches($content, '{{[^{}]+}}') | ForEach-Object { $_.Value } | Select-Object -Unique
    if ($left.Count -gt 0) {
      throw "Unresolved template tokens in '$TemplatePath': `n - " + ($left -join "`n - ")
    }
  }
  return $content
}
function Write-FileUtf8([string]$Path,[string]$Content) {
  New-Item -Force -ItemType Directory -Path (Split-Path $Path) | Out-Null
  [IO.File]::WriteAllText($Path, $Content, [Text.UTF8Encoding]::new($false))
}
function Ensure-PlatformRepo([string]$Org,[string]$Repo,[switch]$Private) {
  gh repo view "$Org/$Repo" *> $null
  if ($LASTEXITCODE -ne 0) {
    $vis = ($Private.IsPresent) ? "private" : "public"
    Exec "gh repo create $Org/$Repo --$vis --confirm"
  } else {
    Write-Host "Repo $Org/$Repo already exists."
  }
}

# --------------- checks ---------------
Assert-Tool git
Assert-Tool gh
Ensure-GitIdent

if (-not $OrgReadToken) { $OrgReadToken = $env:GH_ORG_READ_TOKEN }
if (-not $OrgReadToken -and $IncludeWatchdog) {
  Write-Warning "ORG_READ_TOKEN not provided. Watchdog will fail to read org/repo/actions APIs when posting. Provide -OrgReadToken or set GH_ORG_READ_TOKEN."
}

# built-in defaults (overridable by -Variables)
$defaultCallerRunners = $UseSelfHostedForPerRepoSchedule.IsPresent ? '["self-hosted","dependabot"]' : '["ubuntu-latest"]'
$vars = @{
  ORG                         = $TargetOrg
  TEAM_HANDLE                 = $TeamHandle
  RUNNER_LABELS_JSON          = $RunnerLabels
  DEFAULT_CALLER_RUNNERS_JSON = $defaultCallerRunners
  PLATFORM_REPO               = $PlatformRepo
  CUTOFF_DAYS                 = 75
}
foreach ($k in $Variables.Keys) { $vars[$k] = [string]$Variables[$k] }

# --------------- create/update platform repo ---------------
Ensure-PlatformRepo -Org $TargetOrg -Repo $PlatformRepo -Private:$PrivatePlatformRepo

$temp = Join-Path $env:TEMP ("depka-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $temp | Out-Null

Exec "gh repo clone $TargetOrg/$PlatformRepo `"$temp/$PlatformRepo`" -- --quiet"
Push-Location "$temp/$PlatformRepo"

# render templates
$reusablePath = Join-Path $TemplateDir "reusable-dependabot-keepalive.yml.tmpl"
$watchdogPath = Join-Path $TemplateDir "dependabot-watchdog.yml.tmpl"

$reusable = Render-Template $reusablePath $vars -Strict:$StrictTemplates
Write-FileUtf8 ".github/workflows/reusable-dependabot-keepalive.yml" $reusable

if ($IncludeWatchdog) {
  $watchdog = Render-Template $watchdogPath $vars -Strict:$StrictTemplates
  Write-FileUtf8 ".github/workflows/dependabot-watchdog.yml" $watchdog
}

Exec 'git checkout -B main'
Exec 'git add .'
Exec 'git commit -m "chore: add/update reusable keep-alive + watchdog from templates"' -IgnoreError
Exec 'git push -u origin main' -IgnoreError

Pop-Location

# --------------- set org secret ---------------
if ($IncludeWatchdog -and $OrgReadToken) {
  Exec "gh secret set ORG_READ_TOKEN -o $TargetOrg -b `"$OrgReadToken`""
}

# --------------- select target repos ---------------
# Build exclusion set (normalize org/repo to repo)
$excludeSet = @{}
if ($ExcludeRepos) {
  foreach ($ex in $ExcludeRepos) {
    if ([string]::IsNullOrWhiteSpace($ex)) { continue }
    $e = $ex.Trim()
    if ($e -match '^[^/]+/[^/]+$') {
      $orgE, $repoE = $e.Split('/',2)
      if ($orgE -ne $TargetOrg) { continue }
      $excludeSet[$repoE] = $true
    } else { $excludeSet[$e] = $true }
  }
}

$callerPath = Join-Path $TemplateDir "per-repo-caller.yml.tmpl"

if ($IncludePerRepoCaller) {
  if ($Repos -and $Repos.Count -gt 0) {
    $repos = $Repos |
      Where-Object { $_ -and $_.Trim() -ne "" } |
      ForEach-Object {
        $item = $_.Trim()
        if ($item -match '^[^/]+/[^/]+$') {
          $orgFromName, $repoFromName = $item.Split('/',2)
          if ($orgFromName -ne $TargetOrg) {
            Write-Warning "Skipping $item (different org than -TargetOrg: $TargetOrg)."
            return $null
          }
          $repoFromName
        } else { $item }
      } | Where-Object { $_ }
  } else {
    $repos = gh repo list $TargetOrg --limit 200 --json name,isArchived -q ".[] | select(.isArchived==false) | .name" |
             ForEach-Object { $_ -split "`n" } | Where-Object { $_ -match $RepoFilter }
  }

  # apply exclusions and skip platform repo
  $repos = $repos | Where-Object { $_ -ne $PlatformRepo -and -not $excludeSet.ContainsKey($_) }

  if (-not $repos -or $repos.Count -eq 0) {
    Write-Host "No matching repos to update." -ForegroundColor Yellow
  }

  foreach ($repoName in $repos) {
    $full = "$TargetOrg/$repoName"
    Write-Host "Processing $full" -ForegroundColor Cyan

    $local = Join-Path $temp $repoName
    Exec "gh repo clone $full `"$local`" -- --quiet"
    Push-Location $local

    $branch = "chore/dependabot-keepalive"
    Exec "git checkout -b $branch"

    $caller = Render-Template $callerPath $vars -Strict:$StrictTemplates
    Write-FileUtf8 ".github/workflows/dependabot-keepalive.yml" $caller

    Exec 'git add .github/workflows/dependabot-keepalive.yml'
    Exec 'git commit -m "chore: add Dependabot keep-alive (org reusable, template-based)"'
    Exec "git push -u origin $branch" -IgnoreError
    Exec "gh pr create --title `"Add Dependabot keep-alive workflow`" --body `"Quarterly keep-alive to avoid the 90-day pause. Switch runner via workflow_dispatch input.`" --label dependencies" -IgnoreError

    Pop-Location
  }
}

# --------------- kick optional dry-run watchdog ---------------
if ($IncludeWatchdog) {
  Exec "gh workflow run 'Dependabot Watchdog (org report, flexible + dry-run)' -R $TargetOrg/$PlatformRepo -f runner='[\""ubuntu-latest\""]' -f dry-run=true" -IgnoreError
}

Write-Host "`n✅ Done. Platform repo: https://github.com/$TargetOrg/$PlatformRepo" -ForegroundColor Green
