---
name: iac
description: Infrastructure as code conventions - structure, state, plan/apply, environments, drift. Use for any infrastructure change.
---

# Infrastructure as code

Tool: <placeholder: Terraform / OpenTofu / Bicep / Pulumi>. Cloud: <placeholder>.

- All infrastructure is in code. Console changes are drift and get reverted.
- Structure: <placeholder: modules/, envs/dev, envs/prod>.
- Remote state, with locking and encryption.
- Always plan before apply, and put the plan output in the PR.
- Apply: dev automatically after merge; production only with the developer's approval.
- Tag every resource: owner, environment, system.
- Least-privilege IAM. No wildcard permissions without a written reason.
- Destroying resources or replacing anything stateful needs explicit approval.
