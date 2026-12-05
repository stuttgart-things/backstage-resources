# stuttgart-things/backstage-resources

<div align="center">
  <p>
    <img src="https://github.com/stuttgart-things/docs/blob/main/hugo/sthings-backstage.jpg" alt="sthings" width="450" />
  </p>
  <p>
    <strong>[An Internal Developer Portal]</strong> - built on Backstage for stuttgart-things.
  </p>
</div>

## About

This repository contains the configuration resources for the stuttgart-things Backstage Internal Developer Portal. It provides catalog entities, software templates, and deployment configurations that power the developer experience.

## Repository Structure

| Directory | Description | Contents |
|-----------|-------------|----------|
| `instances/` | Deployment configurations | SOPS-encrypted Helmfile values |
| `org/` | Organization structure | Users, Groups, Teams |
| `services/` | Service catalog | Location references to external repos |
| `templates/` | Software templates | Scaffolding for new projects |

## Components

<details>
<summary><b>Organization</b> - Users & Groups</summary>

### Organization (`org/`)

Defines the organizational structure for Backstage catalog.

#### Users

| User | Member Of |
|------|-----------|
| `guest` | guests |
| `patrick-hermann-sva` | guests |
| `sina-schlatter` | guests |

#### Groups

| Group | Type | Description |
|-------|------|-------------|
| `guests` | team | Default group for all users |
| `platform-team` | team | Platform Engineering Team |

</details>

<details>
<summary><b>Service Catalog</b> - Registered Services</summary>

### Service Catalog (`services/`)

Contains catalog location references that register external services and
templates. Each portal instance loads only its own index; what all instances
share is in `services/common` (#92):

| Index | Loaded by | Contents |
|-------|-----------|----------|
| `services/common/catalog-index.yaml` | every instance (via its own index) | shared services, templates (`create-xrs-pr`, `golang-service`, `homerun2-service`, `flux-bootstrap`, `create-argocd-cluster` from the monorepo), the machinery System |
| `services/sthings-dev/catalog-index.yaml` | both labs (through their own index) | common + `render-terraform-call`, `order-from-catalog`, kcl, offerings, Claude Code plugins |
| `services/sthings-labul/catalog-index.yaml` | LabUL (`BACKSTAGE_CATALOG_INDEX: sthings-labul`) | sthings-dev + the monorepo templates only LabUL runs (`stuttgart-things/backstage/templates/catalog-info-labul.yaml`) |
| `services/sthings-labda/catalog-index.yaml` | LabDA (`BACKSTAGE_CATALOG_INDEX: sthings-labda`) | sthings-dev + the monorepo templates only LabDA runs (`stuttgart-things/backstage/templates/catalog-info-labda.yaml`) |
| `services/sthings-harvester/catalog-index.yaml` | Harvester (platform.sthings.lab) | common + `harvester-vm`, `harvester-packer-*`, Harvester offerings; the harvester repo comes from its own `.backstage` index |

Rules:

- A template goes into exactly one index: `common` if every instance offers it,
  otherwise the index of the instance that can run it. `task check-catalog-index`
  (also in CI) checks that.
- Location names in `common` start with `common-`. Do not move a Location
  under the same name into another file: the catalog reports that as a conflict.
- The instance picks its index with `BACKSTAGE_CATALOG_INDEX` (flux
  `apps/backstage`, default: `BACKSTAGE_CATALOG_ORG`); the users stay in
  `org/<org>`. Harvester and the labs are strictly separate; LabUL and LabDA
  see each other's clusters, services and VMs read-only, only their
  templates differ.

#### Services

| Service | Repository | Description |
|---------|------------|-------------|
| claim-machinery-api | [GitHub](https://github.com/stuttgart-things/claim-machinery-api) | Crossplane claim rendering API |
| sthings-backstage | [GitHub](https://github.com/stuttgart-things/sthings-backstage) | Backstage application |
| blueprints | [GitHub](https://github.com/stuttgart-things/blueprints) | Infrastructure blueprints |
| machinery (System) | [crossplane-configurations](https://github.com/stuttgart-things/crossplane-configurations), [flux](https://github.com/stuttgart-things/flux), [kcl](https://github.com/stuttgart-things/kcl) (sthings-dev only) | Crossplane packages, KCL modules and the Flux profile of the machinery clusters, with TechDocs |

</details>

<details>
<summary><b>Software Templates</b> - Project Scaffolding</summary>

### Software Templates (`templates/`)

#### Available Templates

| Template | Tags | Owner | Description |
|----------|------|-------|-------------|
| **claim-to-pull-request** | `crossplane`, `kubernetes`, `infrastructure`, `gitops`, `claims` | platform-team | Create Crossplane resource claims via GitHub Pull Requests |
| **golang-service** | `golang`, `service`, `recommended` | platform-team | Scaffold new Go services with GitHub repository and CI/CD |
| **order-from-catalog** | `machinery`, `order`, `self-service` | platform-team | Order from the machinery order service's catalog in the user's own name (developers; registered in the shared lab index, every lab portal has ordering configured) |

#### claim-to-pull-request

Creates a GitHub Pull Request with a rendered Crossplane claim manifest.

| Parameter | Required | Description |
|-----------|----------|-------------|
| `claimTemplate` | Yes | Claim Machinery template to render |
| `claimName` | Yes | Name for the claim resource |
| `repoUrl` | Yes | Target GitHub repository |
| `targetPath` | Yes | Path where manifest will be stored |

#### golang-service

Scaffolds a complete Go service with repository setup.

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `name` | Yes | - | Service name (lowercase, hyphens) |
| `description` | Yes | - | Brief description |
| `owner` | Yes | - | Owning group |
| `repoUrl` | Yes | github.com?owner=stuttgart-things | Repository location |
| `visibility` | No | public | Repository visibility |
| `goVersion` | No | 1.24 | Go version (1.22, 1.23, 1.24) |

</details>

<details>
<summary><b>Instance Configuration</b> - Deployment</summary>

### Instance Configuration (`instances/`)

SOPS-encrypted Helmfile configurations for deploying Backstage instances.

| Instance | File | Description |
|----------|------|-------------|
| dev | `dev.enc.yaml` | Development environment configuration |

</details>

## Usage

<details>
<summary><b>Task Runner</b></summary>

```bash
# List available tasks
task --list

# Interactive task selection
task do
```

| Task | Description |
|------|-------------|
| `do` | Interactive task selector using gum |
| `git:*` | Git-related tasks (imported) |
| `lint:*` | Linting tasks (imported) |

</details>

<details>
<summary><b>Secrets Management</b></summary>

```bash
# Decrypt configuration
sops --decrypt instances/dev.enc.yaml > instances/dev.yaml

# Deploy with Helmfile
helmfile apply -f instances/dev.yaml

# Encrypt after changes
sops --encrypt instances/dev.yaml > instances/dev.enc.yaml
```

| Command | Description |
|---------|-------------|
| `sops --decrypt` | Decrypt SOPS-encrypted file |
| `sops --encrypt` | Encrypt file with SOPS |
| `helmfile apply` | Deploy using Helmfile |

</details>

## License

See [LICENSE](LICENSE) for details.
