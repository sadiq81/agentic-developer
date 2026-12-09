---
name: swift-vapor
description: Conventions for Swift server apps on Vapor 4 - layout, controller/service/DTO pattern, ApiResponse envelope and error codes, configuration, Fluent, queues and scheduled jobs, APNs push, HTML scraping, and testing with Swift Testing and VaporTesting. Use for any Swift server code.
---

# Swift / Vapor

## Versions and tools
- Swift 6 toolchain and language mode (`swift-tools-version:6.0`), Vapor 4 with async/await. Vapor 5 is in beta (5.0.0-beta.6 in December 2026): don't use it until it's stable.
- Executable target `App`, test target `AppTests`. Commit `Package.resolved`.
- Packages, added only when the app needs them: `vapor` (+ `VaporTesting`), `fluent` + `fluent-postgres-driver`, `redis`, `queues` + `queues-redis-driver`, `jwt`, `apns` (`VaporAPNS`), `SwiftSoup`. Ask before adding others. Check the latest tag before adding a package; don't trust a version from memory.

## Layout
```
Package.swift  Package.resolved  Dockerfile  .env.example  .env.testing
Sources/App/
  entrypoint.swift      @main: boot, configure, execute, exit(1) on a startup error
  configure.swift       middleware, database, Redis, queues, migrations, commands, routes - in that order
  routes.swift          builds services, registers controllers in route groups
  Controllers/          <Domain>Controller.swift - RouteCollection, thin
  Services/             <Domain>Service.swift - business logic; <Vendor>Client.swift - external APIs
  DTOs/                 <Domain>DTOs.swift - request and response shapes; CommonDTOs.swift; ErrorCodes.swift
  Models/               Fluent models
  Migrations/           one file per change
  Middleware/           AppErrorMiddleware and friends
  Jobs/                 Vapor Queues jobs
  Commands/             AsyncCommand for one-off CLI tasks
  Parsers/              <Page>Parser.swift - only when the app scrapes HTML
Tests/AppTests/         <Domain>Tests.swift, Fixtures/
```
Every file opens with a `///` comment saying what it is for and why it works the way it does.

## Request flow
`CORSMiddleware` → `AppErrorMiddleware` → `SecurityHeadersMiddleware` → route group middleware (rate limit, auth, roles, write protection, audit log) → controller → service → `ApiResponse(data:)`.

- **Security headers** on every response, error responses included: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`. Add `Strict-Transport-Security` only when the request came in over HTTPS (`X-Forwarded-Proto: https`), so local HTTP isn't pinned. A JSON-only API sets no CSP; that belongs to the web apps.
- **Rate limit** per client IP in Redis (`INCR`, plus `EXPIRE` on the first hit of a window), returning `X-RateLimit-Limit` and `X-RateLimit-Remaining`. Behind a proxy, take the **last** `X-Forwarded-For` entry (the one the trusted proxy appended); clients can forge the first.
- **Roles:** `RolesMiddleware` after auth. A read-only role gets a `WriteProtectionMiddleware` that lets `GET`, `HEAD` and `OPTIONS` through and rejects writes.
- **Audit log** only on admin route groups, never on customer traffic. Write the row on success and on failure, then rethrow. Capture JSON bodies only (cap 1 MB), with secrets stripped.

- **Controller:** a `RouteCollection` struct that receives its services through `init`. Handlers are `@Sendable func name(req: Request) async throws -> ApiResponse<DTO>`. A handler decodes and validates input, calls one service, wraps the result. No business logic.
- **Service:** a plain `struct <Domain>Service: Sendable`, built in `routes.swift` and passed to the controllers that need it. Methods take `on req: Request` (or `on db: any Database`) for request-scoped resources. No DI library, no protocol until a test needs a fake.
- **Client:** wraps one external API (APNs, a scraped website, a payment provider). Built from config vars with `static func fromEnvironment() -> Client?`, returning `nil` when the vars are missing so development runs without it. Use `app.client` / `req.client`, never `URLSession`.
- **DTOs:** `Content` structs. Request DTOs conform to `Validatable`, checked first with `try X.validate(content: req)`. Never return a Fluent model.

## Responses and errors
- Every success is `ApiResponse(data: dto)` → `{"data": …}`. For a missing value use `ApiResponseOptional`, which encodes `"data": null` explicitly. Never return a bare DTO.
- Replace the default error middleware: `app.middleware = .init()`, then `AppErrorMiddleware`. It maps `AbortError` to `{statusCode, message, error, details}` and every other error to a 500 with a generic message, so internals never leak.
- Machine-readable codes live in `enum ErrorCode: String` in `DTOs/ErrorCodes.swift`, namespaced by domain (`AUTH_1001`, `ORDER_3001`). Clients switch on the code, not the message.
- Throw `Abort(.status, reason:)` for client errors.

## Configuration
- All config comes from environment variables via `Environment.get("NAME")`, read in `configure.swift` or a client's `fromEnvironment()`.
- Required config (database, secrets) stops start-up with a clear message when missing. Optional integrations log that they're disabled and carry on.
- `.env` (git-ignored) for development, `.env.testing` for tests (dummy values only, separate database), `.env.example` lists every key with dummy values. Production values live in the host (see `heroku`).
- Time zones and locales are explicit, never `.current` (for Danish apps: `Europe/Copenhagen`, `da_DK`).

## Data
- Deleting a user anonymises rows the law says to keep (bookkeeping records: 5 years in Denmark) instead of dropping them (`gdpr`). Store VAT on every order line.
- Fluent + Postgres when something must survive a restart. Register migrations in order in `configure.swift`. Migrations are append-only: never edit a shipped one (see `migrations`).
- Migrations run as a release step (`./App migrate --yes`), not at boot.
- Cache with Redis and a short TTL where reads are hot; the database stays the source of truth.

## Background work
- Queued work (push, email, anything slow or retryable) is an `AsyncJob` on Vapor Queues with the Redis driver, registered in `configure.swift`, run by a separate worker process: `./App queues`.
- Timed work is an `AsyncScheduledJob` registered with `app.queues.schedule(…)`. The worker starts the scheduler in-process only when `DYNO` starts with `worker`, so the web process never fires a job twice. Locally: `swift run App queues --scheduled`.
- Jobs are safe to run twice and to stop halfway. A job that can't succeed (dead token) logs and returns rather than retrying forever.
- Worker liveness: a minutely scheduled job writes a timestamp to Redis (TTL 10 minutes). The health or diagnostics endpoint reports the worker as ok under 2 minutes, warn at 2–5, fail over 5 or when the key is missing. A sleeping or crashed worker is otherwise invisible.
- When an external system (billing, accounting, SMS) is down or unconfigured, fail open: complete the customer's action, record the outgoing work locally as pending, and let a job retry it.

## Real time (WebSockets)
- One upgrade route (`GET /ws`). Browsers can't set headers on a WebSocket, so the JWT comes as `?token=`. Never log that URL.
- Keep connections in an `actor` holding room name → clients. Check on join that the user may see the room (owns the order, has the staff role).
- WebSockets push changes; the REST API stays the source of truth, and clients refetch after reconnecting.

## Push notifications (APNs)
- Token auth with a `.p8` key. Config vars: `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_BUNDLE_ID` (the topic), `APNS_PRIVATE_KEY` (the `.p8` contents, verbatim), `APNS_ENVIRONMENT` (default `production`).
- `production` is right for TestFlight and App Store builds. `sandbox` is only for builds run from Xcode with development signing.
- Use `VaporAPNS` (`app.apns.containers.use(…)`). It reuses its signing token; a client that mints a new token per push gets `429 TooManyProviderTokenUpdates`. Check the send method signatures in the resolved version.
- Send from a job, not inside the request. On `410 Unregistered` or `BadDeviceToken`, mark the device inactive.
- Payloads carry what the lock screen shows plus ids. The app fetches the rest.

## Scraping HTML
- Fetch with `req.client`; keep upstream cookies per user session, never in a global.
- Parse with SwiftSoup in a `Parsers/` type: HTML string in, models out, no networking. Select by stable ids and classes, not position. When the page changes shape, throw a parser error rather than return half-filled models.
- Fixtures are real pages with names, CPR numbers and message text replaced (`gdpr`).

## Build, run, test
- Build: `swift build`
- Run: `swift run App serve --port $PORT` (web), `swift run App queues --scheduled` (worker)
- Migrate: `swift run App migrate --yes`
- Test: `swift test`, one suite with `swift test --filter <Suite>`
- Release build (as the Dockerfile does): `swift build -c release`

## Per-worktree resources
- Own port per worktree (`worktree-workflow`), passed with `--port`. Own test database and Redis DB index when worktrees run tests in parallel.

## Testing
- Swift Testing (`@Test`, `#expect`) with `VaporTesting`. One shared `withTestApp` helper wraps `withApp(configure: configure)`, migrates the test database once per run and caps how many apps run at once.
- Request tests: `try await app.testing().test(.GET, "path", afterResponse: { res async in … })`, decoding `ApiResponse<DTO>`.
- Helpers a test file needs are `private` in that file.
- Parsers: one test per fixture, checking every field the API returns. Fixtures via `resources: [.copy("Fixtures")]` and `Bundle.module`.
- No test calls a real upstream site, APNs or payment provider.

## Container
Multi-stage `Dockerfile`: build in `swift:<version>-jammy` with `swift build -c release`, run in `swift:<version>-jammy-slim` with only `libcurl4 libxml2 ca-certificates` added, copy the `App` binary, start `./App serve --hostname 0.0.0.0 --port ${PORT}`. A worker gets its own self-contained `Dockerfile.worker` with `CMD ["./App", "queues"]`. See `containers`.

## Gotchas
- An error thrown out of `main()` traps the process with no readable log. Catch in `entrypoint.swift`, log it as critical, shut down and `exit(1)`.
- Containers can report the host's core count. On a small dyno, set `NIOSingletons.groupLoopCountSuggestion = 2` before anything uses NIO, or Redis and Postgres open a pool per event loop and run out of connections. Size `maxConnectionsPerEventLoop` and the Redis pool to the plan's connection limit.
- `Optional` properties are omitted when encoding nil. Write `encode(to:)` when a client needs `null`.
- Money: round to two decimals before returning (`(x * 100).rounded() / 100`).
- Production runs Linux. Run `swift build` and `swift test` in the `swift` Docker image before deploying, because Foundation differs from macOS.
- Don't log request bodies, cookies, tokens or personal data (`observability`, `gdpr`). Log only a token prefix.
- Register a graceful-shutdown lifecycle handler, so a restart (SIGTERM) finishes in-flight requests and closes database and Redis connections.
- Set the NIO loop cap only when `DYNO` is set, so local runs and tests keep every core. It must run before anything touches NIO.
- Don't gate security on `app.environment == .production`; a misconfigured host silently runs as development. Decide HTTPS-only behaviour (HSTS, the `Secure` cookie flag) from `X-Forwarded-Proto`.
- Sign in with Apple and Google: the accepted audiences (bundle ids, web Services ID) are a runtime config var, a comma-separated list per environment. Renaming an app id without updating it gives a 401 audience mismatch, though the provider issued the token fine.
