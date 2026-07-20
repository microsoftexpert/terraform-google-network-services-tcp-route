# main.tf — terraform-google-network-services-tcp-route
#
# Standalone module: single keystone resource. `rules` is rendered as a plain ordered dynamic block
# over var.rules (a list), preserving evaluation order — first-match-wins semantics are load-bearing
# here, unlike a typical for_each-keyed child collection. Does NOT emit `project` or `location` (this
# resource has no location concept at all — global-only).

resource "google_network_services_tcp_route" "this" {
 name = var.name

 description = try(var.description, null)
 meshes = var.meshes
 gateways = var.gateways
 deletion_policy = var.deletion_policy
 labels = var.labels

 dynamic "rules" {
 for_each = var.rules
 content {
 dynamic "matches" {
 for_each = try(rules.value.matches, [])
 content {
 address = matches.value.address
 port = matches.value.port
 }
 }

 action {
 dynamic "destinations" {
 for_each = try(rules.value.action.destinations, [])
 content {
 service_name = try(destinations.value.service_name, null)
 weight = try(destinations.value.weight, null)
 }
 }

 original_destination = try(rules.value.action.original_destination, false)
 idle_timeout = try(rules.value.action.idle_timeout, null)
 }
 }
 }

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
