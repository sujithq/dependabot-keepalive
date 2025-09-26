# Copilot Instructions for Dependabot Keep-Alive

This project is a **PowerShell-based deployment system** that prevents GitHub Dependabot from pausing due to the 90-day inactivity rule. It deploys reusable GitHub Actions workflows across an entire organization.

## Architecture Overview

The system has three main components that work together:

1. **Platform Repository** (`keep-dependabot-alive`) - Contains the reusable workflows
2. **Per-Repository Callers** - Lightweight workflows that call the reusable workflow  
3. **Org-Wide Watchdog** - Monitors and reports repositories nearing the 90-day limit

### Template-Driven Workflow Generation

All GitHub Actions workflows are generated from templates in `/templates/` using a custom PowerShell templating system:

- `reusable-dependabot-keepalive.yml.tmpl` → Reusable workflow for actual keep-alive logic
- `dependabot-watchdog.yml.tmpl` → Org-wide monitoring workflow  
- `per-repo-caller.yml.tmpl` → Minimal caller workflow added to each repository

Variables are injected using `{{VARIABLE_NAME}}` syntax and processed by the `Render-Template` function.

## Key Workflows and Commands

### Primary Deployment Command
```powershell
./Deploy-DependabotKeepAlive.ps1 `
  -TargetOrg "my-org" `
  -TeamHandle "@my-org/dependency-maintainers" `
  -RepoFilter ".*" `
  -OrgReadToken "<PAT>"
```

### Self-Hosted Runner Configuration
For production environments, use `-UseSelfHostedForPerRepoSchedule` with specific runner labels:
```powershell
-UseSelfHostedForPerRepoSchedule `
-RunnerLabels '["self-hosted","dependabot"]'
```

## Project-Specific Conventions

### Template Variable System
- Variables are defined in the PowerShell script's `$vars` hashtable
- Default values can be overridden with `-Variables @{ CUTOFF_DAYS = 60 }`
- Use `-StrictTemplates` to enforce all template variables are resolved

### Repository Selection Logic
- **Inclusion**: `-RepoFilter` uses regex patterns, `-Repos` for explicit list
- **Exclusion**: Platform repo is automatically excluded, use `-ExcludeRepos` for others
- **Normalization**: Handles both "repo" and "org/repo" formats consistently

### Error Handling Pattern
The `Exec` function is used throughout for command execution:
- Throws on non-zero exit codes by default
- Use `-IgnoreError` switch for commands that can safely fail
- Always displays commands before execution for transparency

## Critical Integration Points

### GitHub API Requirements
- **PAT Scopes**: `read:org`, `repo`, `workflow` (minimum required)
- **Org Secret**: `ORG_READ_TOKEN` is automatically set at org level for watchdog
- **CLI Authentication**: Requires `gh auth login` before script execution

### Git Configuration
The script auto-configures git identity if missing:
```powershell
git config --global user.name "dependabot-ops"
git config --global user.email "noreply@users.noreply.github.com"
```

### Workflow Timing Strategy
- **Keep-alive**: Quarterly cron (`0 0 1 */3 *`) - runs every 3 months
- **Watchdog**: Daily cron (`0 1 * * *`) - scans for repos approaching 75+ day threshold
- **Interaction Logic**: Comments `@dependabot rebase` on open PRs, creates reminder issues if no PRs exist

## Development Patterns

### Template Development
When modifying templates:
1. Test with `-StrictTemplates` to catch unresolved variables
2. Use `Write-FileUtf8` function for consistent UTF-8 encoding
3. Variables are case-sensitive in templates

### PR Creation Pattern
The script automatically creates PRs with:
- Branch name: `chore/dependabot-keepalive`
- Standard title and body text
- `dependencies` label applied

### Debugging and Testing
- Use `workflow_dispatch` triggers on generated workflows for manual testing
- Watchdog has built-in dry-run mode for testing org scanning
- Platform repo creation is idempotent - safe to re-run

## File Structure Context

- `Deploy-DependabotKeepAlive.ps1` - Main orchestration script (231 lines)
- `templates/*.tmpl` - Mustache-style templates for GitHub Actions workflows
- `blog.md` - Comprehensive documentation of the problem and solution approach
- Generated workflows are placed in `.github/workflows/` of target repositories