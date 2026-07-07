# kong-db-less-ai

Kong API Gateway running in **DB-less (declarative)** mode via Docker Compose, with interactive helper scripts to generate and hot-reload the service configuration.

## Contents

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Runs Kong 3.9.3 in DB-less mode (host network, hardened) |
| `kong.yml` | Declarative config — services & routes |
| `deploy-kong.sh` | Interactive generator for `kong.yml`, then `docker compose up` |
| `update-kong.sh` | Add/remove services and hot-reload via the Admin API (no restart) |
| `install-deps.sh` | Installs `python3` + `pyyaml` (dependencies of `update-kong.sh`) |

## Quick start

```bash
# One-time: install script dependencies (python3 + pyyaml)
./install-deps.sh

# Generate config and deploy
./deploy-kong.sh

# Later: add/remove services and hot-reload without restarting the container
./update-kong.sh
```

## Ports

| Endpoint | Listen | Exposure |
|----------|--------|----------|
| Proxy (HTTP)  | `0.0.0.0:80`  | Public |
| Proxy (HTTPS) | `0.0.0.0:443` (http2) | Public |
| Admin API     | `127.0.0.1:8001` | Localhost only |
| Admin API (SSL) | `127.0.0.1:8444` | Localhost only |
| Admin GUI     | `127.0.0.1:8002` | Localhost only |

> **Security:** the Admin API has no built-in authentication, so it is bound to
> `127.0.0.1` only. Never expose it publicly. Access it from the host, or tunnel
> over SSH (`ssh -L 8001:127.0.0.1:8001 user@host`).

## Operational notes

- **Hot reload:** `update-kong.sh` POSTs the config to the Admin API — no container restart needed.
- **Healthcheck:** the container reports health via `kong health`.
- **Logs:** rotated by Docker (`json-file`, max 10 MB × 3 files).
- **Telemetry:** anonymous reports are disabled (`KONG_ANONYMOUS_REPORTS: off`).

## Requirements

- Docker + Docker Compose
- `python3` with `pyyaml` (run `./install-deps.sh`, or install manually) — used by `update-kong.sh` for editing/validation
