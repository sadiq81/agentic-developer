---
name: sbom-supply-chain
description: Dependency and supply-chain hygiene - lockfiles, pinning, SBOM, vulnerability scanning, licence checks. Use when adding or updating dependencies and before releases.
---

# Supply chain

- Every new dependency is justified: could a few lines of our own code do instead? Is it maintained, and is its licence OK?
- Lockfiles are committed. Pin exact versions for anything that ships.
- Vulnerability scan in CI: <placeholder: npm audit / pip-audit / OSV-Scanner / Dependabot>.
- SBOM generated on release: <placeholder: CycloneDX / SPDX tool>, stored with the release.
- Allowed licences: <placeholder: MIT, Apache-2.0, BSD, ...>. Others need approval.
- CI actions and images are pinned by commit or digest, not by tag.
- Third-party skills, plugins and MCP servers: see `skill-vetting`.
