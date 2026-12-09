---
name: minimumskrav-29
description: Check systems against the Danish state's 29 technical minimum requirements for IT security (sikkerdigital.dk). Use for systems run by or for state authorities.
---

# The 29 technical minimum requirements

**Edition:** "De tekniske minimumskrav for statslige myndigheder 2024, opdateret september 2025", from https://sikkerdigital.dk/myndighed/tekniske-tiltag/tekniske-minimumskrav. Its guidance, "Vejledning til de tekniske minimumskrav – september 2025", sets the scope of each requirement. Keep both PDFs, the Excel overview and the change log in the project's `docs/security/minimumskrav/`, cite requirements by number, and check the page for a newer edition before each review. The requirements are revised, and this summary is not the source.

## How they apply

- Mandatory for every state authority. A system can't be exempted on risk grounds; risk assessments can only add measures.
- A supplier who builds or runs a system for an authority must meet the requirements for what it delivers. The authority stays responsible for checking.
- Many requirements fall to the operator (often Statens It, which publishes a split of responsibilities with its customers). Software-as-a-Service the authority only buys access to is outside 16, 26 and 29.
- Styrelsen for Samfundssikkerhed follows up twice a year with a self-assessment survey. A requirement only counts when it is met in full, and gaps need an action plan. sikkerpånettet.dk scans domain, mail and network settings.

## The requirements

Owner says who usually has to meet it: **app** (what we build and run), **ops** (the operator's infrastructure), **org** (the authority's IT and processes). Confirm per system.

| # | Requirement (shortened) | Category | Owner | What fulfils it |
| --- | --- | --- | --- | --- |
| 1 | Firewall on clients | Clients/PCs | org | Only traffic the authority has identified as needed is allowed |
| 2 | Always On VPN from external networks | Clients/PCs | org | All internet traffic goes via the authority |
| 3 | Full disk encryption on physical clients | Clients/PCs | org | Built-in OS encryption is enough |
| 4 | Endpoint protection on clients | Clients/PCs | org | Installed, updates automatically |
| 5 | Client OS and apps kept patched | Clients/PCs | org | Supported versions; non-critical within 30 days, critical sooner |
| 6 | No admin rights for ordinary accounts | Clients/PCs | org | Separate, time-limited admin accounts with documented approval |
| 7 | Newest operating system on clients | Clients/PCs | org | Major release or update under 24 months old |
| 8 | Only approved mail relays with authentication | Mail | ops | Relays accept only authenticated users or allow-listed systems |
| 9 | Mail encrypted with at least TLS 1.2 | Mail | ops | Opportunistic TLS, forced TLS to state authorities, appendix 1 parameters |
| 10 | Respect the sender's DMARC policy on receipt | Mail | ops | Inbound gateways enforce DMARC |
| 11 | Multi-factor authentication for access over the internet | Authentication | org / app | Only logins with the authority's staff accounts; see below |
| 12 | No leaked or weak passwords | Passwords | org / app | Only the authority's own accounts; see below |
| 13 | Six-digit PIN or biometrics on mobile devices | Mobile devices | org | |
| 14 | MDM on all mobile devices | Mobile devices | org | |
| 15 | Mobile OS and apps kept patched | Mobile devices | org | |
| 16 | Logging on internet-facing services and central internal systems | Logging | app / ops | See below |
| 17 | Internet-facing services under .dk domains | Domain security | ops | |
| 18 | DNSSEC on all the authority's domains | Domain security | ops | |
| 19 | Inbound mail gateways in DNSSEC-signed domains | Domain security | ops | |
| 20 | DANE for all inbound mail gateways | Domain security | ops | |
| 21 | Validate DNSSEC-signed answers | Domain security | ops | |
| 22 | Secure DNS service, or other protection against known malicious domains | Domain security | ops | |
| 23 | DMARC reject on all domains | Domain security | ops | DMARC `p=reject`, SPF and DKIM on every domain, including ones that send no mail |
| 24 | WiFi encrypted with at least WPA2 | Network | org | |
| 25 | Guest network separate from the internal network | Network | org | |
| 26 | Software on internet-facing services kept patched | Internet-facing services | app / ops | See below |
| 27 | Internet-facing services only over encrypted connections | Internet-facing services | app / ops | See below |
| 28 | Scan the authority's internet-facing IP addresses for services | Internet-facing services | ops | At least quarterly, all TCP ports; addresses of cloud and hosting providers are outside it |
| 29 | Software on specific internal infrastructure kept patched | Internal IT systems | ops | Within 90 days, per appendix 1 |

## What it means for the code we write

- **11, MFA:** Applies to systems reachable from the internet where people log in with the authority's own staff accounts (e.g. AD, including SaaS with single sign-on to it). It doesn't apply where citizens, businesses or other authorities log in, though MFA is recommended everywhere it's supported. Username plus two or more factor types. Device or biometric identification must confirm the user's identity. One-time codes are generated on the device; never send them by SMS or mail. Accepted examples: TOTP apps or tokens, push approval in an app, physical code cards, security keys (FIDO), fingerprint or face.
- **12, passwords:** Covers the authority's own accounts (staff, consultants, admins, service accounts), not separate logins to external systems. Check against a list of leaked and weak passwords whenever a password is set or changed (or at least monthly). Force a change at next login when one is found. Comparing hashes against a downloaded list (e.g. Have I Been Pwned) keeps passwords in-house; add local weak passwords such as the authority's name plus digits. Prefer delegating staff login to the authority's identity provider, so this is met there.
- **16, logging** (appendix 1, table 3): For internet-facing web services and APIs, log time, the sender's external IP, method, URI, status code, user agent and bytes. For authentication, log time, event type, account name, the requester's IP (and hostname if received) and the result. All logs use one time source and one time zone (UTC recommended), and are kept for at least 12 months unless law says otherwise. Logs may be offline, but must be retrievable. Logging must not be designed to monitor user behaviour. For a system a supplier runs, it covers the supplier's infrastructure for that system (e.g. the web servers and the firewall in front). No central collection is required.
- **26, patching:** Every dependency on an internet-facing system must be under active support. Non-critical updates within 30 days, critical ones as fast as possible. It covers all software a vulnerability could be exploited in from the internet, including back-end systems reachable through the service (the log4j case), but not disabled features. For software we write, a security fix counts as released when the authority has finished testing it, and from then it has 30 days to install it. A system reachable only via VPN counts as internal. This covers our libraries too (`sbom-supply-chain`, the `maintenance` agent).
- **27, encryption in transit:** HTTP redirects to HTTPS. The requirement's floor is TLS 1.2; the kit's default is TLS 1.3, with 1.2 kept only where a client or platform needs it (`crypto-resilience`). Use parameters rated "God" or "Tilstrækkelig" in appendix 1:
  - key exchange ECDHE (DHE acceptable); certificates ECDSA or RSA with at least 2048-bit keys (3072 or more is "God")
  - ciphers AES-256-GCM, ChaCha20-Poly1305 or AES-128-GCM (CBC only acceptable)
  - curves x25519, secp256r1, secp384r1 or x448
  - no TLS compression, no insecure or client-initiated renegotiation, 0-RTT off in TLS 1.3, OCSP stapling on

  On a platform such as Heroku or an Azure front door, check its TLS policy against this list.

## Review

Build the matrix for a system in `docs/security/minimumskrav-matrix.md` (the `security-compliance` agent drafts it in its report, since it writes nothing; the `docs-writer` saves it): the table above plus columns for **Applies to this system?**, **Status**, **Evidence** and the confirmed owner. Many requirements concern operations rather than application code: mark those "ops" or "org", and confirm them with the operator instead of guessing.
