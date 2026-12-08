---
name: threat-modelling
description: Lightweight STRIDE threat model for a feature or system - assets, trust boundaries, threats, mitigations. Use for new features touching data, auth or external input, and for architecture decisions.
---

# Threat modelling

1. **Assets:** what's worth protecting (data, credentials, availability).
2. **Data flow:** actors, components and data stores, with trust boundaries marked.
3. **Threats:** for each element crossing a boundary, go through STRIDE:

| | Threat | Ask |
| --- | --- | --- |
| S | Spoofing | Can someone pretend to be someone else? |
| T | Tampering | Can data be changed in transit or at rest? |
| R | Repudiation | Can someone deny what they did? Is it logged? |
| I | Information disclosure | Can data leak? |
| D | Denial of service | Can it be overloaded? |
| E | Elevation of privilege | Can someone gain more rights? |

4. **Mitigations:** one per threat, or an accepted risk with a reason.

Save it to `docs/security/threat-models/<feature>.md`. Update it when the design changes.
