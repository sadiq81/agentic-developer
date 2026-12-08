---
name: secrets-management
description: Where secrets live, how they're injected, rotated and scanned for. Use when adding credentials, keys or tokens, or touching CI/CD and config.
---

# Secrets management

- Secrets live only in <placeholder: vault / cloud secret manager / CI secrets / Keychain>.
- Inject them at runtime through environment variables or a secret mount. Never commit them, not even in `.env.example` (use dummy values there).
- `.gitignore` covers: `.env`, `*.p8`, `*.pem`, `*.key`, <placeholder>.
- Secret scanning runs in a pre-commit hook and in CI: <placeholder: gitleaks / trufflehog>.
- Each environment has its own secrets. Never reuse production secrets.
- Rotation: <placeholder: schedule>, and immediately if a secret is exposed.
- A leaked secret: revoke it first, then clean the history. Cleaning alone isn't enough.
- Never ask for, or paste, secrets in chat.
