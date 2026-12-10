# Deployment

## Container Image

Built with [ko](https://ko.build/) using a distroless base image (`cgr.dev/chainguard/static:latest`):

```bash
# Build locally
ko build .

# Build via Taskfile
task build-scan-image-ko
```

## Kubernetes Manifests (KCL)

The manifests are generated with KCL from `kcl/`:

| File               | Resource |
|--------------------|----------|
| `schema.k`         | Config schema with defaults and checks |
| `labels.k`         | Command-line options (`config.*`), config instance, common labels |
| `serviceaccount.k` | ServiceAccount |
| `configmap.k`      | ConfigMap with the non-secret settings (`envFrom`) |
| `secret.k`         | Secrets (Redis password{% if values.serviceType == "pitcher" %}, auth token{% endif %}), only when set |
| `deploy.k`         | Deployment |
{%- if values.serviceType == "pitcher" %}
| `service.k`        | Service |
| `httproute.k`      | HTTPRoute (Gateway API), `config.httpRouteEnabled` |
{%- else %}
| `service.k`, `httproute.k` | None: a catcher serves no HTTP port |
{%- endif %}
| `main.k`           | Entry point, emits `manifests` |

No Namespace is emitted: the consuming Application creates it
(`CreateNamespace=true`), as for the other homerun2 services.

### Render

```bash
# Dagger KCL module, with tests/kcl-deploy-profile.yaml
task render-manifests-quick

# Another profile or output path
task render-manifests-quick PROFILE=tests/my-cluster.yaml DESTINATION=/tmp/my-cluster.yaml

# kcl CLI, options one by one
kcl run kcl -D config.image=ghcr.io/${{ values.orgName }}/${{ values.fullName }}:v0.1.0 -D config.namespace=homerun2
```

### Profile parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `config.image` | `ghcr.io/${{ values.orgName }}/${{ values.fullName }}:main` | Container image |
| `config.namespace` | `homerun2` | Target namespace |
| `config.replicas` | `1` | Replica count |
| `config.redisAddr` | `redis-stack.homerun2.svc.cluster.local` | `REDIS_ADDR` |
| `config.redisPort` | `6379` | `REDIS_PORT` |
| `config.redisStream` | `${{ values.redisStream }}` | `REDIS_STREAM` |
| `config.redisPassword` | (empty) | `REDIS_PASSWORD`, Secret `<name>-redis` when set |
{%- if values.serviceType == "pitcher" %}
| `config.authToken` | (empty) | `AUTH_TOKEN`, Secret `<name>-token` (key `auth-token`); when empty that Secret must exist |
| `config.pitcherMode` | `redis` | `PITCHER_MODE`: `redis` or `file` |
| `config.containerPort` | `8080` | `PORT` |
| `config.servicePort` | `80` | Service port |
| `config.httpRouteEnabled` | `false` | Render an HTTPRoute |
| `config.httpRouteParentRefName` | (empty) | Gateway name (required with the HTTPRoute) |
| `config.httpRouteParentRefNamespace` | (empty) | Gateway namespace |
| `config.httpRouteHostname` | (empty) | HTTPRoute hostname |
{%- endif %}
{%- if values.serviceType == "catcher" %}
| `config.consumerGroup` | `${{ values.consumerGroup }}` | `CONSUMER_GROUP`; `CONSUMER_NAME` is the pod name |
{%- endif %}
| `config.logFormat` | `json` | `LOG_FORMAT` |
| `config.logLevel` | `info` | `LOG_LEVEL` |
| `config.extraEnvVars` | `{}` | Further environment variables (ConfigMap) |
| `config.labels` | `{}` | Extra labels on all resources |

## Kustomize OCI base

Every release renders `kcl/` with `tests/kcl-deploy-profile.yaml`, sets
`config.image` to the released version and pushes the result as a kustomize
base:

```bash
oras pull ghcr.io/${{ values.orgName }}/${{ values.fullName }}-kustomize:<version>
kubectl apply -k .
```

By hand: `task push-kustomize-base` (needs `GITHUB_USER` and `GITHUB_TOKEN`).

## Flux App Deployment

The [homerun2 Flux app](https://github.com/stuttgart-things/flux/tree/main/apps/homerun2) deploys Redis Stack and the homerun2 services into a shared namespace with Kustomize Components. To deploy this service with the stack, add a Component for it there.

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
