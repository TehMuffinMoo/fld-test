terraform {
  required_version = ">= 1.5.0"

  required_providers {
    bloxone = {
      source  = "infobloxopen/bloxone"
      version = "~> 1.7"
    }
  }
}

# Credentials are read from INFOBLOX_PORTAL_URL / INFOBLOX_PORTAL_KEY when not set here.
provider "bloxone" {
  csp_url = var.csp_url
}
