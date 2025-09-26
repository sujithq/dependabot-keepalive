# Contributing to Dependabot Keep-Alive

Thank you for your interest in contributing to the Dependabot Keep-Alive project! This guide will help you get started.

## How to Contribute

### Reporting Issues

- Use the [issue tracker](../../issues) to report bugs or request features
- Search existing issues before creating new ones
- Provide clear, detailed descriptions with reproduction steps for bugs
- Include relevant system information (PowerShell version, OS, GitHub CLI version)

### Suggesting Enhancements

- Use the issue tracker to suggest new features
- Explain the problem you're trying to solve
- Describe your proposed solution
- Consider the impact on existing users

### Code Contributions

1. **Fork** the repository
2. **Create** a feature branch from `main`
3. **Make** your changes following the coding standards below
4. **Test** your changes thoroughly
5. **Commit** with clear, descriptive messages
6. **Submit** a pull request

## Development Guidelines

### PowerShell Code Style

- Use approved PowerShell verbs (`Get-`, `Set-`, `New-`, etc.)
- Follow PascalCase for function names and parameters
- Use the `Exec` function pattern for external commands
- Add error handling with `-IgnoreError` where appropriate
- Include comment-based help for new functions

### Template Development

- Test templates with `-StrictTemplates` flag
- Use `Write-FileUtf8` for consistent encoding
- Document new template variables in the script's `$vars` hashtable
- Follow existing `{{VARIABLE_NAME}}` convention

### Testing

- Test against multiple organizations (with permission)
- Verify both GitHub-hosted and self-hosted runner scenarios
- Test repository filtering and exclusion logic
- Validate generated workflows in actual GitHub Actions

## Project Structure

- `Deploy-DependabotKeepAlive.ps1` - Main orchestration script
- `templates/` - YAML templates for GitHub Actions workflows
- `blog.md` - Comprehensive project documentation
- `.github/` - Repository community files

## Prerequisites for Development

- PowerShell 7+
- Git
- GitHub CLI (`gh`) with authentication
- GitHub organization access for testing (use test orgs)

## Pull Request Process

1. Update documentation for any new features
2. Ensure your changes don't break existing functionality
3. Test with both the `-StrictTemplates` and standard modes
4. Update the blog.md if architectural changes are made
5. Reference any related issues in your PR description

## Code of Conduct

This project follows the [GitHub Community Guidelines](https://docs.github.com/en/site-policy/github-terms/github-community-guidelines). Please be respectful and constructive in all interactions.

## Questions?

Feel free to open an issue for questions about contributing or reach out to the maintainers.
