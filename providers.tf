# providers.tf — terraform-google-network-services-tcp-route
#
# No provider {} block — the caller configures `google` (ADC, WIF, or a service-account key per
# our authentication model).

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}
