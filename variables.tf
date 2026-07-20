# variables.tf — terraform-google-network-services-tcp-route
#
# Standalone module: single keystone `google_network_services_tcp_route.this`. Verified against the
# live `hashicorp/google ~> 7.0` schema (v7.39.0, provider_doc_id 12684024).
#
# THIS RESOURCE IS GLOBAL-ONLY — there is no `location` argument at all (confirmed distinct from the
# sibling `google_network_services_tls_route`, which IS regional-capable). No location variable is
# modeled here because the resource's own schema has nothing region/zone-shaped to expose.
#
# NO `project` VARIABLE — house rule.

variable "name" {
 description = <<-EOT
 Name of the TcpRoute resource (`google_network_services_tcp_route.this.name`). Required.

 Force-new: part of this resource's own `id`
 (`projects/{{project}}/locations/global/tcpRoutes/{{name}}`).
 EOT
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name: must be a non-empty string."
 }
}

variable "rules" {
 description = <<-EOT
 Ordered list of routing rules (`google_network_services_tcp_route.this.rules`). Required, at
 least one rule.

 CONFIRMED SEMANTICS: "At least one RouteRule must be supplied. If there are multiple rules then
 the action taken will be the first rule to match" — rule order is semantically load-bearing.
 This is why `rules` is modeled as a plain ordered `list(object(...))`, NOT a `for_each`-keyed
 map the way a typical child collection would be modeled under house convention — these are not
 independently-addressable child resources, they are ordered match/action rules evaluated
 top-to-bottom, first-match-wins.

 `matches` — optional list; "Multiple match types are 'OR'ed for evaluation. If no routeMatch
 field is specified, this rule will unconditionally match traffic" — an EMPTY matches list means
 this rule matches everything, not nothing. Each match entry: `address` (required CIDR string,
 IPv4 only, e.g. "10.0.0.1" or "10.0.0.0/8" or "0.0.0.0/0", default prefix length /32 if omitted)
 and `port` (required — modeled as `string` per the resource's own executable example,
 `port = "8081"`, not `number`).

 `action` — required object. `destinations` is schema-Optional but functionally requires "at
 least one destination service" UNLESS `original_destination = true` is set instead — a genuine
 "schema-optional but functionally-required" gap the type system cannot enforce; this module
 deliberately does NOT add a validation{} block requiring a non-empty destinations list, since a
 rule may legitimately set only `original_destination` and no `destinations` at all.
 `destinations[*].service_name` consumes a BackendService's `.id` (the confirmed reference form
 per this resource's own executable example). `destinations[*].weight` — proportional split;
 "If weights are unspecified for all services, then traffic is distributed in equal proportions
 to all of them." `original_destination` (optional bool, default false) — "If true, Router will
 use the destination IP and port of the original connection as the destination of the request."
 `idle_timeout` (optional string, duration format e.g. "3.5s") — server-side API default is 30
 seconds if unset, disabled entirely if set to "0s"; this module leaves its own default as
 `null` rather than hardcoding "30s", since that default is the API's to own, not this module's.
 EOT
 type = list(object({
 matches = optional(list(object({
 address = string
 port = string
 })), [])

 action = object({
 destinations = optional(list(object({
 service_name = optional(string)
 weight = optional(number)
 })), [])
 original_destination = optional(bool, false)
 idle_timeout = optional(string)
 })
 }))

 validation {
 condition = length(var.rules) > 0
 error_message = "rules: must contain at least one rule."
 }
}

variable "meshes" {
 description = <<-EOT
 List of Mesh resource ids this TcpRoute attaches to
 (`google_network_services_tcp_route.this.meshes`). Optional; defaults to `[]`.

 CONFIRMED reference pattern: "Each mesh reference should match the pattern:
 projects/*/locations/global/meshes/<mesh_name>. The attached Mesh should be of a type SIDECAR" —
 verified via this resource's own executable example that the reference is the mesh's `.id`
 output, NOT `.self_link` (`meshes = [google_network_services_mesh.default.id]`).

 This module does not validate the reference format locally with a regex — GCP's own API
 rejects a malformed reference or wrong Mesh type at apply time; Terraform cannot validate the
 "must be SIDECAR type" cross-resource constraint at plan time regardless.
 EOT
 type = list(string)
 default = []
}

variable "gateways" {
 description = <<-EOT
 List of Gateway resource ids this TcpRoute attaches to
 (`google_network_services_tcp_route.this.gateways`). Optional; defaults to `[]`.

 KNOWN CATALOG GAP: `google_network_services_gateway` is a confirmed-to-exist GA resource in
 this provider genuinely absent from this catalog (not even PLANNED in CATALOG_COVERAGE.md as of
 this module's authoring) — document this as a currently-unfilled companion gap. Pattern:
 `projects/*/locations/global/gateways/<gateway_name>`.
 EOT
 type = list(string)
 default = []
}

variable "description" {
 description = <<-EOT
 Free-text description of the route (`google_network_services_tcp_route.this.description`).
 Optional; defaults to `null`. Confirmed server-side ceiling of 1024 characters (API-enforced,
 not validated locally).
 EOT
 type = string
 default = null
}

variable "deletion_policy" {
 description = <<-EOT
 Whether Terraform is prevented from destroying this route
 (`google_network_services_tcp_route.this.deletion_policy`). One of `"DELETE"`, `"ABANDON"`, or
 `"PREVENT"`.

 Defaults to `"PREVENT"` — an explicit house extension over the provider's own native `"DELETE"`
 default, mirroring terraform-google-kms-keyring / terraform-google-certificate-authority /
 terraform-google-iap-tunnel / terraform-google-network-security-address-group /
 terraform-google-network-security-authz-policy / terraform-google-network-security-firewall-endpoint's
 identical reasoning: once attached to a mesh or gateway, this resource is load-bearing for live
 traffic routing — an accidental destroy silently removes the routing rule steering traffic to a
 specific backend, a real availability blast radius, not merely a connectivity inconvenience.
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "labels" {
 description = <<-EOT
 Labels applied to the route. Non-authoritative per the provider. GCP label keys/values must be
 lowercase; contain only lowercase letters, numbers, underscores, or hyphens; 63 chars max each.
 EOT
 type = map(string)
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.labels: can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))
 ])
 error_message = "labels: keys must start with a lowercase letter and contain only lowercase letters, numbers, underscores, or hyphens (max 63 chars); values must match the same character set (max 63 chars)."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for `google_network_services_tcp_route.this`. Confirmed
 against the live schema: all three operations default to 30 minutes.
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
