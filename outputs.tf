# outputs.tf — terraform-google-network-services-tcp-route

output "id" {
 description = "Terraform-internal id, format `projects/{{project}}/locations/global/tcpRoutes/{{name}}` (global-only — no location segment varies)."
 value = google_network_services_tcp_route.this.id
}

output "self_link" {
 description = "Server-defined full URL of this TcpRoute resource. Confirmed present — unlike two of its three same-batch siblings (endpoint_policy, service_binding), which do NOT expose self_link."
 value = google_network_services_tcp_route.this.self_link
}

output "name" {
 description = "The route's name (echoes `var.name`)."
 value = google_network_services_tcp_route.this.name
}
