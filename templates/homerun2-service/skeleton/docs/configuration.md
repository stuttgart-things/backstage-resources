# Configuration

${{ values.fullName }} is configured with environment variables, read once at startup.

| Variable | Description | Default |
|----------|-------------|---------|
| `REDIS_ADDR` | Redis server address | `localhost` |
| `REDIS_PORT` | Redis server port | `6379` |
| `REDIS_PASSWORD` | Redis password | (empty) |
| `REDIS_STREAM` | Redis stream name | `${{ values.redisStream }}` |
{%- if values.serviceType == "pitcher" %}
| `PORT` | HTTP server port | `8080` |
| `AUTH_TOKEN` | Bearer token for `POST /pitch` | (required) |
| `PITCHER_MODE` | Backend: `redis` or `file` | `redis` |
| `PITCHER_FILE` | File the `file` backend appends to (JSON lines) | `pitched.log` |
| `LOG_HEALTH_CHECKS` | Log requests to `/health` too | `false` |
{%- endif %}
{%- if values.serviceType == "catcher" %}
| `CONSUMER_GROUP` | Consumer group name | `${{ values.consumerGroup }}` |
| `CONSUMER_NAME` | Consumer name in the group | hostname |
{%- endif %}
| `LOG_FORMAT` | `json` or `text` | `json` |
| `LOG_LEVEL` | `debug`, `info`, `warn`, `error` | `info` |

On Kubernetes these come from the KCL profile (`config.*`), see
[Deployment](deployment.md).

## Run locally

```bash
{%- if values.serviceType == "pitcher" %}
# File backend, no Redis needed
task run-local
{%- endif %}
{%- if values.serviceType == "catcher" %}
# Redis via Dagger in one terminal, the catcher in another
task run-redis-as-service
task run-local
{%- endif %}
```
