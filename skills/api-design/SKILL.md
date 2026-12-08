---
name: api-design
description: Conventions for HTTP/GraphQL APIs - naming, versioning, errors, pagination, compatibility. Use when adding or changing an API.
---

# API design

- **Style:** REST with JSON, unless the project says otherwise
- **Naming:** plural nouns for resources (`/orders/{id}`), verbs only for actions that aren't CRUD.
- **Errors:** one format everywhere: `{"data": …}` for success and `{statusCode, message, error, details}` with namespaced error codes for failures (see `swift-vapor`). Public APIs for third parties use RFC 9457 `application/problem+json` instead. The correct status codes. No stack traces in responses.
- **Pagination:** cursor-based (`?cursor=…&limit=…`, returning `nextCursor`), with a maximum page size.
- **Versioning:** a major version in the path (`/v1/…`), raised only for breaking changes. Never break an existing client: add fields, don't rename or remove them.
- **Auth:** OAuth 2 / OpenID Connect with short-lived bearer tokens and refresh tokens. Check authorisation on every resource, not just at login.
- **Docs:** `docs/api/openapi.yaml`, updated in the same PR.

A breaking change needs an ADR and a deprecation period.
