# kong-db-less-ai

Kong API Gateway running in **DB-less (declarative)** mode via Docker Compose, with interactive helper scripts to generate and hot-reload the service configuration.

## Contents

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Runs Kong 3.9.2 in DB-less mode (host network) |
| `kong.yml` | Declarative config — services & routes |
| `deploy-kong.sh` | Interactive generator for `kong.yml`, then `docker compose up` |
| `update-kong.sh` | Add/remove services and hot-reload via the Admin API (no restart) |

## Quick start

```bash
# Generate config and deploy
./deploy-kong.sh

# Later: add/remove services and hot-reload without restarting the container
./update-kong.sh
```

## Ports

| Endpoint | Port |
|----------|------|
| Proxy (HTTP)  | 8000 |
| Proxy (HTTPS) | 8443 |
| Admin API     | 8001 |
| Admin GUI     | 8002 |

## Requirements

- Docker + Docker Compose
- `python3` with `pyyaml` (used by `update-kong.sh` for editing/validation)
