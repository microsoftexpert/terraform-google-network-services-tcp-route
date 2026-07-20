# ☁️ Google Cloud Service Mesh **TcpRoute** Terraform Module

> Provisions L4 (TCP) routing rules for Cloud Service Mesh / Traffic Director, targeting
> `hashicorp/google ~> 7.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC)
![Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- Creates exactly one `google_network_services_tcp_route` resource — L4 routing rules matched by
 destination CIDR address and port, not path/header matching. This is a simpler match shape than
 its `http_route`/`grpc_route` siblings in the same batch.
- Rule order is semantically load-bearing: "the action taken will be the first rule to match" —
 `rules` is modeled as a plain ordered list, not a keyed map.
- Same-batch sibling of `terraform-google-network-services-mesh` (this module's `meshes` variable
 consumes that module's `id` output) and global-only, unlike its regional-capable sibling
 `terraform-google-network-services-tls-route`.

> 💡 **Why it matters:** Raw TCP workloads (databases, custom protocols) that sit behind a Cloud
> Service Mesh need routing by address/port, not by URL or gRPC method — this module fills that
> specific gap in the Traffic Director route family.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 MESH["terraform-google-network-services-mesh<br/>(same batch)"]:::keystone
 GW["google_network_services_gateway<br/>(confirmed GA, no module yet)"]:::gap
 BACKEND["terraform-google-backend-service"]:::keystone
 THIS["terraform-google-network-services-tcp-route<br/>(this module)"]:::thismodule

 MESH -->|"meshes = [id]"| THIS
 GW -.->|"gateways = [id] (companion gap)"| THIS
 BACKEND -->|"id consumed by destinations[].service_name"| THIS

 classDef thismodule fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef gap fill:#E8EAED,color:#202124,stroke:#EA4335,stroke-width:1px,stroke-dasharray: 3 3;
```

Validated via the Mermaid Chart MCP (`valid: true`).

---

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph Inputs
 NAME["var.name"]
 RULES["var.rules<br/>(ordered: matches, action)"]
 MESHES["var.meshes"]
 end

 KEYSTONE["google_network_services_tcp_route.this"]:::keystone

 subgraph Outputs
 ID["id"]
 SL["self_link"]
 NM["name"]
 end

 NAME --> KEYSTONE
 RULES --> KEYSTONE
 MESHES --> KEYSTONE

 KEYSTONE --> ID
 KEYSTONE --> SL
 KEYSTONE --> NM

 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
```

Validated via the Mermaid Chart MCP (`valid: true`).

**Resource inventory:** `google_network_services_tcp_route.this` (1 resource).

---

## ✅ Provider / Versions

| Component | Requirement |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` | `~> 7.0` (resolved v7.39.0 during authoring) |
| Provider block | None — the caller configures `google` |

**Schema notes that bite:**
- **Global-only scoping** — no `location` argument exists at all, a confirmed distinction from the
 sibling `google_network_services_tls_route`, which IS regional-capable.
- **`rules` is modeled as an ordered list, not a `for_each`-keyed map** — first-match-wins ordering
 is semantically load-bearing.
- **`action.destinations` is schema-Optional but functionally requires "at least one destination
 service"** unless `original_destination = true` is set instead.
- **`self_link` IS confirmed present** on this resource — unlike two of its three same-batch
 siblings (`endpoint_policy`, `service_binding`), which do not expose it.
- An empty `matches` list on a rule means **unconditional match**, not "matches nothing."

---

## 🔑 Required IAM Roles

- `roles/networkservices.admin` — confirmed against Google's own IAM roles-permissions reference;
 no separate per-resource-type admin role exists.

---

## ☁️ GCP Prerequisites

- `networkservices.googleapis.com` enabled on the target project. No location/region prerequisite
 applies — this resource is global-only.

---

## 📁 Module Structure

```
terraform-google-network-services-tcp-route/
├── providers.tf
├── variables.tf # name, rules (ordered), meshes, gateways, deletion_policy,...
├── main.tf # google_network_services_tcp_route.this
├── outputs.tf # id, self_link, name
├── README.md
├── SCOPE.md
└── examples/
 └── basic/
```

---

## ⚙️ Quick Start

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-prod-tcp-route"

  rules = [
    {
      # No `matches` block — this rule unconditionally matches all traffic.
      action = {
        destinations = [
          { service_name = module.backend_service.id, weight = 100 }
        ]
      }
    }
  ]
}
```

---

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| `meshes` entries | `string` (`.id` form) | `terraform-google-network-services-mesh` |
| `gateways` entries | `string` | Caller-supplied (no producer module yet) |
| `rules[*].action.destinations[*].service_name` | `string` (`.id` form) | `terraform-google-backend-service` |

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/locations/global/tcpRoutes/{{name}}` | Operational reference |
| `self_link` | Full GCP API URL | Operational reference |
| `name` | Echoes `var.name` | Operational reference |

---

## 📚 Example Library

<details><summary><strong>1 · Minimal rule — single address/port match</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-basic-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.0.0/8", port = "5432" }]
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>2 · Weighted multi-destination split</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-canary-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.0.0/8", port = "5432" }]
      action = {
        destinations = [
          { service_name = module.backend_service_stable.id, weight = 90 },
          { service_name = module.backend_service_canary.id, weight = 10 },
        ]
      }
    }
  ]
}
```

</details>

<details><summary><strong>3 · original_destination = true (no destinations list)</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-passthrough-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.0.0/8", port = "5432" }]
      action = {
        original_destination = true
      }
    }
  ]
}
```

> ℹ️ `destinations` is legitimately omitted here — `original_destination = true` is the documented
> alternative, not a validation gap.

</details>

<details><summary><strong>4 · idle_timeout override</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-longlived-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.0.0/8", port = "5432" }]
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
        idle_timeout = "300s"
      }
    }
  ]
}
```

</details>

<details><summary><strong>5 · Unconditional match (no matches block)</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-catchall-tcp-route"

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

> ⚠️ An empty/omitted `matches` list means this rule matches **all** traffic unconditionally — the
> opposite failure mode from a typo'd match that silently matches nothing. Place catch-all rules
> last if combining with more specific rules earlier in the list.

</details>

<details><summary><strong>6 · Multiple ordered rules — first match wins</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-ordered-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.1.0/24", port = "5432" }]
      action = {
        destinations = [{ service_name = module.backend_service_priority.id, weight = 100 }]
      }
    },
    {
      # Catch-all fallback — must come last.
      action = {
        destinations = [{ service_name = module.backend_service_default.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>7 · Attached to a mesh</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name   = "casey-mesh-tcp-route"
  meshes = [module.mesh.id]

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>8 · Attached to a gateway (companion gap)</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name     = "casey-gateway-tcp-route"
  gateways = ["projects/casey-prod/locations/global/gateways/casey-gateway"]

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

> ℹ️ `google_network_services_gateway` has no module in this catalog yet — `gateways` accepts a
> plain identity string until that companion module exists.

</details>

<details><summary><strong>9 · Description and labels</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name        = "casey-labeled-tcp-route"
  description = "Database TCP routing rules"

  labels = {
    environment = "prod"
  }

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>10 · deletion_policy = "DELETE" opt-out</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name            = "casey-scratch-tcp-route"
  deletion_policy = "DELETE"

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

> ⚠️ The house default is `"PREVENT"` — once attached to a mesh/gateway, this resource is
> load-bearing for live traffic routing. Only opt out for genuinely disposable/scratch routes.

</details>

<details><summary><strong>11 · Custom timeouts</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-timeout-tcp-route"

  timeouts = {
    create = "15m"
    delete = "15m"
  }

  rules = [
    {
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>12 · Narrow single-host match</strong></summary>

```hcl
module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name = "casey-single-host-tcp-route"

  rules = [
    {
      matches = [{ address = "10.0.5.4", port = "6379" }]
      action = {
        destinations = [{ service_name = module.redis_backend_service.id, weight = 100 }]
      }
    }
  ]
}
```

</details>

<details><summary><strong>13 · 🏗️ End-to-end composition</strong></summary>

```hcl
module "mesh" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-mesh.git?ref=v1.0.0"

  name = "casey-prod-mesh"
}

module "backend_service" {
  source = "git::https://github.com/microsoftexpert/terraform-google-backend-service.git?ref=v1.0.0"

  name = "casey-prod-tcp-backend"
  #... health_check_self_link, backends, etc.
}

module "tcp_route" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

  name   = "casey-prod-tcp-route"
  meshes = [module.mesh.id]

  rules = [
    {
      matches = [{ address = "10.0.0.0/8", port = "5432" }]
      action = {
        destinations = [{ service_name = module.backend_service.id, weight = 100 }]
        idle_timeout = "60s"
      }
    }
  ]
}
```

</details>

---

## 📥 Inputs

| Variable | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — (required) | Force-new; part of the resource's own `id` |
| `rules` | `list(object({...}))` | — (required) | Ordered; first-match-wins |
| `meshes` | `list(string)` | `[]` | Consumes mesh module's `id`; Mesh must be SIDECAR type |
| `gateways` | `list(string)` | `[]` | No producer module yet |
| `description` | `string` | `null` | 1024-char server-side ceiling |
| `deletion_policy` | `string` | `"PREVENT"` | Closed enum; house extension over provider default |
| `labels` | `map(string)` | `{}` | GCP label format validated |
| `timeouts` | `object({...})` | `null` | create/update/delete, all default 30 minutes |

<details><summary><strong>Full <code>rules</code> object schema</strong></summary>

See `variables.tf` for the complete `matches` (`address`, `port`) and `action` (`destinations`,
`original_destination`, `idle_timeout`) nested schema.

</details>

---

## 🧾 Outputs

| Output | Description |
|---|---|
| `id` | `projects/{{project}}/locations/global/tcpRoutes/{{name}}` |
| `self_link` | Full GCP API URL |
| `name` | Echoes `var.name` |

---

## 🧠 Architecture Notes

- **`rules` stays an ordered list, not a `for_each`-keyed map** — a deliberate departure from
 house's usual child-collection guidance, justified by confirmed first-match-wins ordering
 semantics; converting this to a keyed map would silently break routing precedence.
- **Global-only scoping** — no location concept exists on this resource at all.
- **`action.destinations` vs. `original_destination`** — a rule may legitimately supply only one
 of the two; this module does not enforce non-empty `destinations`.
- **`meshes` consumes `.id`, not `.self_link`.**

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Accidental destroy of a live traffic-routing resource | `deletion_policy = "PREVENT"` (house extension over the provider's native `"DELETE"` default) | Caller sets `"DELETE"` explicitly for genuinely disposable/scratch routes |

---

## 🚀 Runbook

```powershell
cd terraform-google-network-services-tcp-route
terraform init -backend=false
terraform validate
terraform fmt -check
```

---

## 🧪 Testing

`validate`/`fmt` confirm the nested rule/match/action shapes are well-formed. They cannot prove a
route actually steers live mesh traffic to the intended backend at the intended weight — that is
fundamentally an apply/runtime-only property, observable only via the Traffic Director control
plane or a live connectivity test.

---

## 💬 Example Output

```
$ terraform output
id = "projects/casey-prod/locations/global/tcpRoutes/casey-prod-tcp-route"
self_link = "https://networkservices.googleapis.com/v1/projects/casey-prod/locations/global/tcpRoutes/casey-prod-tcp-route"
name = "casey-prod-tcp-route"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Route plans/applies cleanly but traffic never reaches the expected backend | `meshes`/`gateways` attachment references a mesh/gateway that doesn't actually exist yet, or the wrong type (Mesh must be SIDECAR) | Confirm the referenced mesh/gateway id and type independently — Terraform cannot validate cross-resource type constraints like "Mesh must be SIDECAR" at plan time |
| A catch-all rule swallows traffic meant for a more specific rule | `matches` was omitted on a rule placed earlier in the list, matching unconditionally | Place rules with no `matches` (or broad CIDR ranges) last in the ordered list |
| Destroy fails / requires two-step apply | `deletion_policy = "PREVENT"` (the default) | Set `deletion_policy = "DELETE"` explicitly, `apply`, then destroy |

---

## 🔗 Related Docs

- [`google_network_services_tcp_route` provider docs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_services_tcp_route)
- `terraform-google-network-services-mesh`, `terraform-google-network-services-tls-route`, `terraform-google-backend-service`
- This module's `SCOPE.md`
