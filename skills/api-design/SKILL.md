---
name: api-design
description: Conventions for HTTP/GraphQL APIs - naming, versioning, errors, pagination, compatibility. Use when adding or changing an API.
---

# API design

- **Style:** <placeholder: REST / GraphQL / RPC>
- **Naming:** plural nouns for resources (`/orders/{id}`), verbs only for actions that aren't CRUD.
- **Errors:** one format everywhere: `<placeholder: e.g. RFC 9457 problem+json>`. The correct status codes. No stack traces in responses.
- **Pagination:** <placeholder: cursor / offset>, with a maximum page size.
- **Versioning:** <placeholder>. Never break an existing client: add fields, don't rename or remove them.
- **Auth:** <placeholder>. Check authorisation on every resource, not just at login.
- **Docs:** <placeholder: OpenAPI file location>, updated in the same PR.

A breaking change needs an ADR and a deprecation period.
