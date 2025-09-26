# Support Guide

Thanks for using Dependabot Keep-Alive! This document explains how to get help and self-troubleshoot common issues.

## Self-Service Resources

- `README.md` for quick start and usage examples
- `blog.md` for deep architectural background and rationale
- `Deploy-DependabotKeepAlive.ps1 -Help` (add comment-based help to view inline docs)
- Generated workflows in target repos under `.github/workflows/`

## Asking for Help

When opening a support issue, include:

- PowerShell version (`$PSVersionTable.PSVersion`)
- GitHub CLI version (`gh --version`)
- OS and shell (Windows, macOS, Linux, WSL)
- Command used (full invocation with flags, mask secrets)
- Relevant log excerpts (use `-Verbose` if added to script)

## Common Issues

| Symptom | Likely Cause | Suggested Action |
| ------- | ------------ | ---------------- |
| Watchdog can't read org | Missing `read:org` scope | Regenerate PAT with required scopes |
| Workflows not created | Insufficient repo permissions | Ensure PAT has `repo` + `workflow` |
| No PR created | Existing branch/PR present | Delete stale branch or merge/close PR |
| Template variable error | Unset variable with `-StrictTemplates` | Provide `-Variables @{}` override |

## Escalation

If you believe you've found a security vulnerability, follow `SECURITY.md` instead of opening a public issue.

## Feature Requests

Use the Feature Request issue template and describe the problem first, not just the solution.

## SLA / Expectations

This project is community-maintained. Response times may vary. If you can contribute a failing test or PR with a proposed fix, it greatly speeds resolution.

## Community Etiquette

Be respectful, constructive, and patient. See the `CODE_OF_CONDUCT.md` for details.

Thank you for helping improve Dependabot Keep-Alive!
