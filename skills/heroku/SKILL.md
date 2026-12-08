---
name: heroku
description: Deploy and run apps on Heroku - EU region, container stack with heroku.yml, release-phase migrations, config vars and secrets, dyno types, add-ons, domains, rollback. Use when creating, deploying, configuring or debugging a Heroku app.
---

# Heroku

Every command below that creates, deploys, scales, sets config or changes add-ons, domains or releases changes state: it needs the developer's approval (`CLAUDE.md`). Reading (`heroku logs`, `ps`, `releases`, `config`, `domains`) does not.

## New app
```bash
heroku create <app> --region eu          # region can't be changed later
heroku stack:set container -a <app>      # build from heroku.yml + Dockerfile
```
- Always `--region eu`. Personal data stays in the EU (`gdpr`). Moving region later means forking the app.
- Container stack for Swift/Vapor: the Docker image is the same one you build and test locally. No buildpack.

## heroku.yml
```yaml
build:
  docker:
    web: Dockerfile
    worker: Dockerfile.worker          # only if the app has background jobs
run:
  web: ./App serve --env production --hostname 0.0.0.0 --port $PORT
  worker: ./App queues --env production
release:
  image: web
  command:
    - ./App migrate --yes --env production
```
- `release.image` is required, or the release fails with "Couldn't find the release image".
- Bind `0.0.0.0` and `$PORT`. Heroku picks the port.
- Pass `--env production` everywhere, so the app doesn't run with development behaviour.
- The release phase runs before new dynos start. If it fails, the release is rejected and the old dynos keep serving.
- Each Dockerfile is self-contained: the build can't pull another image from Heroku's registry.

## Deploy
- Deploy only from `main` (what's released, see `branching`), and only after CI passes for that commit.
- App at the repo root: `git push heroku main`. App in a subfolder of a monorepo: `git subtree push --prefix <path> heroku main`. Either way Heroku builds from what's committed on local `main`, so push to `origin` first.
- CI deploy (preferred once set up): a job that waits for the CI run on the same SHA, then pushes to the Heroku git remote with `HEROKU_API_KEY` from the CI secret store.
- Swift builds take several minutes. Wait for the build log rather than pushing again.
- Several apps in one monorepo: one git remote per app (`heroku`, `heroku-billing`, …), and a table in the repo's deployment doc mapping app → folder → remote → hostname.

### Frontends (container push)
Web frontends whose build bakes in public config (API URL, publishable keys) are built locally and pushed:
```bash
heroku container:push web -a <app> --arg API_URL=https://api.example.com,STRIPE_KEY=pk_live_xxx
heroku container:release web -a <app>
```
- Pass all build args in **one** comma-separated `--arg`. Repeating `--arg` keeps only the last.
- Build args are baked into the image: changing one needs a rebuild and push. Runtime config vars only restart.
- On macOS, `container:push` can fail with a Keychain "error storing credentials". Remove `"credsStore"` from `~/.docker/config.json`, log in with `heroku auth:token | docker login --username=_ --password-stdin registry.heroku.com`, push, then restore the file.

## Verify
```bash
heroku releases -a <app> | head -3       # newest release succeeded?
heroku ps -a <app>                       # dynos up?
curl -s https://<host>/health
heroku logs --tail -a <app>
```
Every app has a `GET /health` that returns 200 while the process runs, and reports its dependencies in the body, including whether the worker is alive (a heartbeat, see `swift-vapor`). Frontends: expect 200 on `/`.

## Config vars and secrets
- All runtime config is config vars (`heroku config:set KEY=value -a <app>`). Nothing secret in the repo, the image or `heroku.yml` (`secrets-management`).
- Keep each app's values in a git-ignored local file (`config/heroku/<app>.env`), with a committed `<app>.env.example` that lists the keys. Apply the file to Heroku with a script rather than by hand, so the two don't drift.
- Multi-line values (an APNs `.p8` key) go in verbatim: `heroku config:set APNS_PRIVATE_KEY="$(cat AuthKey_XXXX.p8)" -a <app>`. Never paste a key into chat.
- Setting a config var restarts the dynos.
- Heroku sets `DYNO` (`web.1`, `worker.1`) and `PORT`. Use `DYNO` to tell web from worker, and to detect that you're on Heroku.

## Dynos
- **Eco** sleeps after 30 minutes without web traffic, and its worker sleeps too. Fine for a stateless site that can cold-start.
- **Basic** never sleeps. Use it for any app with a worker, a scheduler or push notifications, or the jobs silently stop overnight.
- Eco and Basic can't be mixed in one app: `heroku ps:scale web=1:Basic worker=1:Basic -a <app>`.
- Timed jobs run in-process on the worker (see `swift-vapor`), not on a separate scheduler dyno.

## Add-ons
- `heroku-postgresql:essential-0` and `heroku-redis:mini` are enough for a small app. Both cap connections at 20 across all dynos, the release phase and one-off `heroku run` processes. Size the app's pools so web + worker leave room for the rest.
- Heroku Postgres and Redis use self-signed TLS certificates: require TLS but skip certificate verification for those URLs.
- Schedule daily backups: `heroku pg:backups:schedule DATABASE_URL --at '02:00 Europe/Copenhagen' -a <app>`. Capture a manual one before any migration that changes data: `heroku pg:backups:capture -a <app>` (`backup-restore`).

## Domains and TLS
```bash
heroku domains:add <sub.domain> -a <app>
heroku certs:auto:enable -a <app>
heroku domains -a <app>                  # CNAME target for DNS
```
- The developer adds the CNAME. With Cloudflare it must be DNS only (grey cloud): the proxy breaks Heroku's certificate issuance.
- After DNS resolves, `heroku certs:auto:refresh -a <app>` clears a cached failure.

## Rollback
- `heroku releases -a <app>`, then `heroku rollback v<N> -a <app>`.
- Rollback does not revert the database. Migrations stay applied, so keep them backward compatible (expand/contract, `migrations`).

## Gotchas
- Git doesn't push empty folders. A `COPY Tests/ Tests/` with no committed tests breaks the Docker build.
- Containers see the host's core count, not the dyno's share. Cap NIO's event loops on Heroku (see `swift-vapor`).
- Requests that take over 30 seconds are cut off by the router. Move slow work to a job.
- The dyno filesystem is wiped on every restart and at least once a day. Store nothing on disk.
- `$PORT` in a Procfile or `heroku.yml` written from a shell must be escaped (`\$PORT`).
