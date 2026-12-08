resource "bloxone_ipam_ip_space" "onprem" {
  count = var.onprem_enabled ? 1 : 0

  name           = "On-Prem"
  default_realms = [bloxone_federation_federated_realm.this.id]
}

resource "bloxone_ipam_address_block" "onprem" {
  count = var.onprem_enabled ? 1 : 0

  name             = "${var.realm_name}-On-Prem"
  address          = bloxone_federation_federated_block.this["onprem"].address
  cidr             = bloxone_federation_federated_block.this["onprem"].cidr
  space            = bloxone_ipam_ip_space.onprem[0].id
  federated_realms = [bloxone_federation_federated_realm.this.id]
}

resource "bloxone_ipam_address_block" "site" {
  for_each = var.onprem_enabled ? var.onprem_sites : toset([])

  name              = each.key
  cidr              = var.onprem_site_cidr
  space             = bloxone_ipam_ip_space.onprem[0].id
  next_available_id = bloxone_ipam_address_block.onprem[0].id
  tags              = { Site = each.key }

  lifecycle {
    precondition {
      condition     = var.onprem_site_cidr > bloxone_federation_federated_block.this["onprem"].cidr
      error_message = "onprem_site_cidr must be longer than the on-prem Federated Block prefix."
    }
  }
}

locals {
  onprem_site_subnets = {
    for subnet in flatten([
      for site in var.onprem_sites : [
        for name, config in var.onprem_subnets : {
          site    = site
          name    = name
          cidr    = config.cidr
          comment = config.comment
        }
      ]
    ]) : "${subnet.site}/${subnet.name}" => subnet
  }
}

resource "bloxone_ipam_subnet" "onprem" {
  for_each = var.onprem_enabled ? local.onprem_site_subnets : {}

  name              = "${each.value.site} - ${each.value.name}"
  cidr              = each.value.cidr
  comment           = each.value.comment
  space             = bloxone_ipam_ip_space.onprem[0].id
  next_available_id = bloxone_ipam_address_block.site[each.value.site].id
  tags              = { Site = each.value.site }

  lifecycle {
    precondition {
      condition     = each.value.cidr > var.onprem_site_cidr
      error_message = "On-prem subnet prefixes must be longer than onprem_site_cidr."
    }
  }
}
