---
name: secrets-management
description: Where secrets live, how they're injected, rotated and scanned for. Use when adding credentials, keys or tokens, or touching CI/CD and config.
---

# Secrets management

- Secrets live only in the secret store named in the project's `CLAUDE.md` (Project section) (e.g. Heroku config vars, Azure variable groups or Key Vault, CI secrets), and the Keychain on devices.
- Inject them at runtime through environment variables or a secret mount. Never commit them, not even in `.env.example` (use dummy values there).
- `.gitignore` covers: `.env`, `*.p8`, `*.pem`, `*.key`, `*.p12`, `*.mobileprovision`, `.env.*` (except `.env.example`), `fastlane/.env`.
- Secret scanning runs in a pre-commit hook and in CI: gitleaks.
- Each environment has its own secrets. Never reuse production secrets.
- Rotation: at least yearly and when someone with access leaves, and immediately if a secret is exposed.
- A leaked secret: revoke it first, then clean the history. Cleaning alone isn't enough.
- Never ask for, or paste, secrets in chat.
