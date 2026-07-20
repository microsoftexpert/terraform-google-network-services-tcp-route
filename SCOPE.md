# SCOPE.md — terraform-google-network-services-tcp-route

## Design intent

TcpRoute defines how TCP traffic is routed by a Cloud Service Mesh (Traffic Director) mesh or
gateway — L4 routing by destination CIDR/port match, not path/header matching, with
weighted-split or original-destination forwarding to one or more backend services. This is the
catalog's first slice into the network_services / Traffic Director domain (same batch as
`terraform-google-network-services-mesh`, `-http-route`, `-grpc-route`).

## In scope

- `google_network_services_tcp_route.this` (single keystone, standalone). The `rules` nested block
  is modeled as an ordered `list(object(...))`, NOT a `for_each`-keyed map — rule order is
  semantically load-bearing ("first rule to match wins"), so these are not independently
  addressable child resources the way a typical child collection would be.

## Out of scope / consumed by id

- `google_network_services_mesh` — created by `terraform-google-network-services-mesh`, referenced via
  `meshes` (that module's `id`, not `self_link`; attached Mesh must be type SIDECAR — Terraform
  cannot validate this cross-resource constraint at plan time).
- `google_network_services_gateway` — a confirmed-to-exist GA resource genuinely absent from this
  catalog (not even PLANNED as of this module's authoring) — a currently-unfilled companion gap.
- The BackendService referenced by `rules[*].action.destinations[*].service_name` — created by
  `terraform-google-backend-service`, consumed via `.id` per this resource's own executable example.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `meshes` entries | `string` (`.id` form) | `terraform-google-network-services-mesh` |
| `gateways` entries | `string` | Caller-supplied (no producer module yet) |
| `rules[*].action.destinations[*].service_name` | `string` (`.id` form) | `terraform-google-backend-service` |

## 🔑 Required IAM Roles

- `roles/networkservices.admin` — confirmed this session against Google's own IAM
  roles-permissions reference (docs.cloud.google.com/iam/docs/roles-permissions/networkservices).
  No separate per-resource-type admin role exists (`roles/networkservices.networkServicesAdmin`
  does not exist).

## ☁️ GCP Prerequisites

- `networkservices.googleapis.com` enabled on the target project. This resource is global-only —
  no location/region prerequisite applies.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/locations/global/tcpRoutes/{{name}}` | Operational reference |
| `self_link` | Full GCP API URL — confirmed present | Operational reference |
| `name` | Echoes `var.name` | Operational reference |

## Provider gotchas

- **Global-only scoping** — no `location` argument exists at all, confirmed distinct from the
  sibling `google_network_services_tls_route`, which IS regional-capable.
- **"Schema-optional but functionally-required" `action.destinations`** — the prose states "at
  least one destination service is required" unless `original_destination = true` is set instead;
  this module does not enforce a non-empty-destinations validation since the alternative is
  legitimate.
- **`meshes` reference is `.id`, not `.self_link`** — confirmed via the resource's own executable
  example.
- **`gateways` is a currently unfilled companion gap** — no `terraform-google-network-services-gateway`
  module exists yet in this catalog.
- **`self_link` IS confirmed present** on this resource, unlike two of its three same-batch
  siblings (`endpoint_policy`, `service_binding`), which do not expose it.
- **`deletion_policy` defaults to `"PREVENT"`** — a house extension over the provider's own native
  `"DELETE"` default, matching the identical reasoning already used by
  `terraform-google-kms-keyring` / `terraform-google-certificate-authority` / `terraform-google-iap-tunnel` /
  `terraform-google-network-security-address-group` / `terraform-google-network-security-authz-policy` /
  `terraform-google-network-security-firewall-endpoint`: once attached to a mesh/gateway, this resource
  is load-bearing for live traffic routing.

## Design decisions

- Kept standalone; no natural child collection.
- `rules` stays an ordered list rather than a `for_each`-keyed map — a deliberate departure from
  the usual "for_each over a keyed map" child-collection guidance, justified by the confirmed
  first-match-wins ordering semantics.
- `deletion_policy` defaults to `"PREVENT"`, not the provider's native `"DELETE"` default.
