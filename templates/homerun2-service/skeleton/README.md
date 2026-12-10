# ${{ values.fullName }}

${{ values.description }}

[![Build & Test](https://github.com/${{ values.orgName }}/${{ values.fullName }}/actions/workflows/build-test.yaml/badge.svg)](https://github.com/${{ values.orgName }}/${{ values.fullName }}/actions/workflows/build-test.yaml)

{%- if values.serviceType == "pitcher" %}

## API Endpoints

| Endpoint | Method | Auth | Description |
|----------|--------|------|-------------|
| `/health` | `GET` | None | Health check (returns version, commit, date) |
| `/pitch` | `POST` | Bearer token | Submit a message to Redis Streams |

<details>
<summary><b>Pitch a message</b></summary>

```bash
curl -X POST http://localhost:8080/pitch \
  -H "Authorization: Bearer <YOUR_AUTH_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Test Notification",
    "message": "Hello from ${{ values.fullName }}",
    "severity": "info",
    "author": "test"
  }'
```

</details>

{%- endif %}
{%- if values.serviceType == "catcher" %}

## How It Works

The catcher connects to a Redis Stream (default: `${{ values.redisStream }}`) via consumer group `${{ values.consumerGroup }}` and processes incoming messages.

```
producer → Redis Stream → ${{ values.fullName }} → slog output
```

{%- endif %}

## Deployment

<details>
<summary><b>Container image (ko / ghcr.io)</b></summary>

```bash
docker pull ghcr.io/${{ values.orgName }}/${{ values.fullName }}:<tag>

docker run \
  -e REDIS_ADDR=redis -e REDIS_PORT=6379 \
  -e REDIS_STREAM=${{ values.redisStream }} \
{%- if values.serviceType == "pitcher" %}
  -e AUTH_TOKEN=mysecret \
  -p 8080:8080 \
{%- endif %}
  ghcr.io/${{ values.orgName }}/${{ values.fullName }}:<tag>
```

</details>

<details>
<summary><b>Kubernetes (KCL / kustomize OCI base)</b></summary>

The manifests are generated with KCL from `kcl/`; `tests/kcl-deploy-profile.yaml` is the profile the release renders and pushes as the kustomize base `ghcr.io/${{ values.orgName }}/${{ values.fullName }}-kustomize:<version>`.

```bash
task render-manifests-quick
```

See [docs/deployment.md](docs/deployment.md) for the profile parameters.

</details>

## Development

<details>
<summary><b>Configuration reference</b></summary>

| Variable | Description | Default |
|----------|-------------|---------|
| `REDIS_ADDR` | Redis server address | `localhost` |
| `REDIS_PORT` | Redis server port | `6379` |
| `REDIS_PASSWORD` | Redis password | (empty) |
| `REDIS_STREAM` | Redis stream name | `${{ values.redisStream }}` |
{%- if values.serviceType == "pitcher" %}
| `PORT` | HTTP server port | `8080` |
| `AUTH_TOKEN` | Bearer token for auth | (required) |
| `PITCHER_MODE` | Backend: `redis` or `file` | `redis` |
{%- endif %}
{%- if values.serviceType == "catcher" %}
| `CONSUMER_GROUP` | Consumer group name | `${{ values.consumerGroup }}` |
| `CONSUMER_NAME` | Consumer name | hostname |
{%- endif %}
| `LOG_FORMAT` | `json` or `text` | `json` |
| `LOG_LEVEL` | `debug`, `info`, `warn`, `error` | `info` |

</details>

## Testing

```bash
# Unit tests (no Redis needed)
go test ./...

# Integration tests (Dagger + Redis)
task build-test-binary

# Lint
task lint

# Build + scan image
task build-scan-image-ko
```

## Links

- [Releases](https://github.com/${{ values.orgName }}/${{ values.fullName }}/releases)
- [homerun-library](https://github.com/stuttgart-things/homerun-library)
