# Security Policy

## Supported Versions

This project is currently in active development. Security updates will be provided for the latest release.

| Version | Supported          |
| ------- | ------------------ |
| Latest  | :white_check_mark: |

## Reporting a Vulnerability

We take security seriously. If you discover a security vulnerability in the Dependabot Keep-Alive project, please report it responsibly:

### Private Reporting

Please **do not** create public GitHub issues for security vulnerabilities. Instead:

1. **GitHub Security Advisories**: Use GitHub's private vulnerability reporting feature:
   - Go to the [Security tab](https://github.com/sujithq/dependabot-keepalive/security/advisories)
   - Click "Report a vulnerability"
   - Provide detailed information about the vulnerability

2. **Email**: Send details to the repository owner at the email associated with their GitHub account

### What to Include

When reporting a vulnerability, please include:

- **Description** of the vulnerability
- **Steps to reproduce** the issue
- **Potential impact** and affected components
- **Suggested fix** (if you have one)
- **Your contact information** for follow-up

### Response Process

1. **Acknowledgment**: We'll acknowledge receipt within 48 hours
2. **Assessment**: We'll assess the vulnerability and determine severity
3. **Fix Development**: We'll work on a fix for confirmed vulnerabilities
4. **Coordinated Disclosure**: We'll coordinate the disclosure timeline with you
5. **Public Disclosure**: After the fix is released, we'll publish a security advisory

### Security Considerations

This project handles:

- **GitHub Personal Access Tokens** - Ensure tokens have minimal required scopes
- **Organization Secrets** - ORG_READ_TOKEN is stored as an organization secret
- **Repository Access** - Scripts can create/modify repositories and workflows

### Best Practices

When using this tool:

- Use tokens with minimal required scopes (`read:org`, `repo`, `workflow`)
- Test in dedicated test organizations before production deployment
- Review generated workflows before merging pull requests
- Regularly rotate Personal Access Tokens
- Monitor organization audit logs for unexpected activity

## Security Updates

Security fixes will be released as patch versions and announced via:

- GitHub Security Advisories
- Repository releases
- Issue tracker (for non-sensitive issues)

Thank you for helping keep the Dependabot Keep-Alive project secure!
