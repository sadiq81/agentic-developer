---
name: crypto-resilience
description: Crypto inventory, crypto agility and post-quantum readiness. Use when code uses encryption, signing, hashing, TLS or certificates, and for periodic reviews.
---

# Crypto resilience

## 1. Inventory
Keep `docs/security/crypto-inventory.md` (the implementer updates it with the change; the `security-compliance` agent, which writes nothing, proposes rows in its report):

| Where | Purpose | Algorithm / key size | Library + version | Keys stored in | Data lifetime |
| --- | --- | --- | --- | --- | --- |

## 2. Rules
- Use well-known libraries only. Never write your own crypto.
- Symmetric: AES-256-GCM (or ChaCha20-Poly1305). Hashing: SHA-256 or better. Passwords: Argon2id (bcrypt only where Argon2id isn't available).
- TLS 1.3 by default. Allow TLS 1.2 only where a client or platform can't do 1.3, and then only with ECDHE key exchange and AEAD ciphers (AES-GCM, ChaCha20-Poly1305). Never anything older.
- Apple clients: set `tlsMinimumSupportedProtocolVersion = .TLSv13` on the `URLSessionConfiguration` for servers we control. Servers and hosting: configure TLS 1.3 as the default, and check the platform's TLS policy where it terminates TLS for us (Heroku's router, a load balancer, a CDN).
- Keys are never in code. They live in the Keychain or Secure Enclave on Apple devices, and the secret store named in the project's `CLAUDE.md` on servers, with rotation.

## 3. Agility
- Algorithms are configurable in one place, not hardcoded throughout the code.
- Stored data records which algorithm and key version produced it.
- Plan how to re-encrypt or re-sign existing data.

## 4. Post-quantum readiness
- Flag RSA, ECDH and ECDSA used for data that must stay secret or valid for years ("harvest now, decrypt later").
- Track NIST FIPS 203 (ML-KEM), 204 (ML-DSA) and 205 (SLH-DSA), and library support for hybrid modes.
- Target dates come from the organisation's post-quantum plan, recorded in the project's `CLAUDE.md`. Without one: prefer hybrid ML-KEM key exchange in TLS where the platform offers it, and keep the inventory current.
