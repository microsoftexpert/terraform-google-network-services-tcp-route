# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.
#
# NOTE: this example references a literal backend-service identity string rather than a live
# module reference, since that sibling module isn't provisioned in this standalone example.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

module "tcp_route" {
 source = "git::https://github.com/microsoftexpert/terraform-google-network-services-tcp-route.git?ref=v1.0.0"

 name = "casey-prod-tcp-route"

 rules = [
 {
 # No `matches` block — this rule unconditionally matches all traffic.
 action = {
 destinations = [
 {
 service_name = "projects/casey-prod/global/backendServices/casey-prod-tcp-backend"
 weight = 100
 }
 ]
 }
 }
 ]
}

output "tcp_route_id" {
 value = module.tcp_route.id
}
