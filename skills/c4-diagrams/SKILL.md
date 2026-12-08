---
name: c4-diagrams
description: Describe architecture with C4 diagrams (context, containers, components) in Mermaid. Use when documenting or discussing system structure.
---

# C4 diagrams

Keep them in `docs/architecture/` as Mermaid, so they're versioned with the code.

| Level | Shows | When |
| --- | --- | --- |
| 1. Context | The system, its users and external systems | Always |
| 2. Container | Apps, services, databases, and how they talk | Always |
| 3. Component | Parts inside one container | Only where it's complex |

- Every box has a name, a technology and a one-line responsibility.
- Every arrow says what is sent and how (protocol).
- Update the diagrams in the same PR as the change they describe.

The diagrams live in `docs/architecture/` as Mermaid in Markdown.
