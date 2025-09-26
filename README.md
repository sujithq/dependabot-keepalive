# Dependabot Keep-Alive Deployment (Templates + PowerShell)

This package deploys a reusable **Dependabot keep-alive** workflow and an **org-wide watchdog**,
then opens PRs that add a tiny caller workflow into selected repositories.

## Structure

- `Deploy-DependabotKeepAlive.ps1`
- `templates/reusable-dependabot-keepalive.yml.tmpl`
- `templates/dependabot-watchdog.yml.tmpl`
- `templates/per-repo-caller.yml.tmpl`
- `blog.md`

## Quick Start

```powershell
./Deploy-DependabotKeepAlive.ps1 `
  -TargetOrg "my-org" `
  -TeamHandle "@my-org/dependency-maintainers" `
  -RepoFilter ".*" `
  -OrgReadToken "<PAT>"
```

See `blog.md` for the full write-up.
