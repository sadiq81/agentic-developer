---
name: iac
description: Infrastructure as code conventions - structure, state, plan/apply, environments, drift. Use for any infrastructure change.
---

# Infrastructure as code

Tool: Terraform, unless the project's `CLAUDE.md` (Project section) names another. Cloud: as named there.

- All infrastructure is in code. Console changes are drift and get reverted.
- Structure: `infra/modules/`, `infra/envs/<env>/`, with remote state per environment.
- Remote state, with locking and encryption.
- Always plan before apply, and put the plan output in the PR.
- Scan with `checkov -d infra/` in CI; a failed check blocks the merge unless the PR documents why it is accepted.
- Apply: dev automatically after merge; production only with the developer's approval.
- Tag every resource: owner, environment, system.
- Least-privilege IAM. No wildcard permissions without a written reason.
- Destroying resources or replacing anything stateful needs explicit approval.
