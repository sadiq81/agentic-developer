---
name: crypto-resilience
description: Crypto inventory, crypto agility and post-quantum readiness. Use when code uses encryption, signing, hashing, TLS or certificates, and for periodic reviews.
---

# Crypto resilience

## 1. Inventory
Keep `docs/security/crypto-inventory.md`:

| Where | Purpose | Algorithm / key size | Library + version | Keys stored in | Data lifetime |
| --- | --- | --- | --- | --- | --- |

## 2. Rules
- Use well-known libraries only. Never write your own crypto.
- Symmetric: AES-256-GCM (or <placeholder>). Hashing: SHA-256 or better. Passwords: <placeholder: Argon2id / bcrypt>.
- TLS 1.2 minimum, 1.3 preferred.
- Keys are never in code. They live in <placeholder: KMS / Keychain / vault>, with rotation.

## 3. Agility
- Algorithms are configurable in one place, not hardcoded throughout the code.
- Stored data records which algorithm and key version produced it.
- Plan how to re-encrypt or re-sign existing data.

## 4. Post-quantum readiness
- Flag RSA, ECDH and ECDSA used for data that must stay secret or valid for years ("harvest now, decrypt later").
- Track NIST FIPS 203 (ML-KEM), 204 (ML-DSA) and 205 (SLH-DSA), and library support for hybrid modes.
- <placeholder: target dates from the organisation's PQC plan>
