# AGENTS.md

## Project Overview

This is a **PowerShell-based deployment system** that prevents GitHub Dependabot from pausing due to the 90-day inactivity rule. The system deploys reusable GitHub Actions workflows across entire GitHub organizations using a template-driven approach.

## System Architecture

The solution consists of three interconnected components:

1. **Platform Repository** (`keep-dependabot-alive`) - Houses reusable workflows and serves as the central orchestration point
2. **Per-Repository Callers** - Lightweight workflows deployed to individual repos that invoke the reusable workflow
3. **Org-Wide Watchdog** - Monitors all repositories and alerts when they approach the 90-day Dependabot inactivity threshold

## Core Technologies

- **PowerShell 7+** - Primary deployment and orchestration language
- **GitHub Actions** - Workflow execution platform
- **GitHub CLI (`gh`)** - API interactions and repository management
- **Custom Template Engine** - Mustache-style variable injection system using `{{VARIABLE_NAME}}` syntax

## Key Files and Structure

```text
Deploy-DependabotKeepAlive.ps1    # Main deployment orchestrator (231 lines)
templates/
├── reusable-dependabot-keepalive.yml.tmpl  # Core keep-alive workflow logic
├── dependabot-watchdog.yml.tmpl            # Organization monitoring workflow
└── per-repo-caller.yml.tmpl                # Individual repo workflow caller
blog.md                           # Comprehensive problem/solution documentation
```

## Development Workflows

### Primary Deployment Pattern

```powershell
./Deploy-DependabotKeepAlive.ps1 `
  -TargetOrg "my-org" `
  -TeamHandle "@my-org/dependency-maintainers" `
  -RepoFilter ".*" `
  -OrgReadToken "<PAT>"
```

### Template Development Workflow

1. Modify templates in `/templates/` directory
2. Test with `-StrictTemplates` flag to validate variable resolution
3. Use `Write-FileUtf8` function for UTF-8 encoding consistency
4. Variables are case-sensitive and must match `$vars` hashtable keys

### Repository Selection Logic

- **Inclusion**: `-RepoFilter` (regex) or `-Repos` (explicit list)
- **Exclusion**: Platform repo auto-excluded, use `-ExcludeRepos` for others
- **Format Handling**: Normalizes "repo" and "org/repo" formats consistently

## Critical Integration Requirements

### GitHub Prerequisites

- **Authentication**: `gh auth login` required before script execution
- **PAT Scopes**: `read:org`, `repo`, `workflow` (minimum required)
- **Organization Secret**: `ORG_READ_TOKEN` automatically configured for watchdog operations

### Git Configuration

Auto-configures identity if missing:

```powershell
git config --global user.name "dependabot-ops"
git config --global user.email "noreply@users.noreply.github.com"
```

## Operational Patterns

### Workflow Timing Strategy

- **Keep-alive Execution**: Quarterly (`0 0 1 */3 *`) - every 3 months
- **Watchdog Monitoring**: Daily (`0 1 * * *`) - scans for 75+ day threshold
- **Interaction Logic**: Comments `@dependabot rebase` on open PRs; creates reminder issues when no PRs exist

### Error Handling Convention

The `Exec` function pattern used throughout:

- Throws on non-zero exit codes by default
- Use `-IgnoreError` switch for commands that can safely fail
- Always displays commands before execution for transparency

### Runner Configuration

- **Default**: GitHub-hosted runners (`["ubuntu-latest"]`)
- **Production**: Self-hosted with `-UseSelfHostedForPerRepoSchedule` and custom labels
- **Flexibility**: Runtime switching via `workflow_dispatch` inputs

## Variable System

Template variables defined in `$vars` hashtable:

```powershell
$vars = @{
  ORG                         = $TargetOrg
  TEAM_HANDLE                = $TeamHandle
  RUNNER_LABELS_JSON         = $RunnerLabels
  DEFAULT_CALLER_RUNNERS_JSON = $defaultCallerRunners
  PLATFORM_REPO              = $PlatformRepo
  CUTOFF_DAYS                = 75  # Watchdog threshold
}
```

Override defaults with `-Variables @{ CUTOFF_DAYS = 60 }`

## Debugging and Testing

- **Dry-run Mode**: Watchdog includes built-in dry-run for testing org scanning
- **Manual Triggers**: All workflows support `workflow_dispatch` for manual testing
- **Idempotent Operations**: Platform repo creation and updates are safe to re-run
- **PR Pattern**: Automatically creates PRs with `chore/dependabot-keepalive` branch and `dependencies` label

## Common Troubleshooting

### Template Resolution Issues

- Use `-StrictTemplates` to catch unresolved `{{VARIABLE}}` tokens
- Verify variable names match exactly (case-sensitive)
- Check template file paths in `$TemplateDir`

### Authentication Problems

- Ensure `gh auth status` shows active authentication
- Verify PAT has required scopes for target organization
- Check `ORG_READ_TOKEN` is accessible for watchdog operations

### Repository Access Issues

- Confirm organization membership and repository permissions
- Validate repository names and exclusion patterns
- Check that target repositories aren't archived

## Performance Considerations

- **Batch Processing**: Handles up to 200 repositories per organization
- **API Pagination**: Automatically handles GitHub API pagination for large orgs
- **Concurrent Operations**: Template rendering and PR creation are parallelizable
- **Resource Cleanup**: Uses temporary directories that are automatically cleaned up
