mock_provider "bloxone" {}

run "onprem_disabled" {
  command = plan

  variables {
    network_requests = {}
    onprem_enabled   = false
    onprem_sites     = ["London"]
    onprem_subnets   = { servers = { cidr = 24 } }
  }

  assert {
    condition     = length(bloxone_ipam_ip_space.onprem) == 0 && length(bloxone_ipam_subnet.onprem) == 0
    error_message = "On-prem IPAM resources must not be planned when disabled."
  }
}

run "onprem_ipam" {
  command = plan

  override_resource {
    target          = bloxone_federation_federated_realm.this
    override_during = plan
    values = {
      id = "federation/federated_realm/00000000-0000-0000-0000-000000000000"
    }
  }

  override_resource {
    target          = bloxone_ipam_address_block.site["London"]
    override_during = plan
    values = {
      id = "ipam/address_block/00000000-0000-0000-0000-000000000000"
    }
  }

  variables {
    network_requests = {}
    onprem_enabled   = true
    onprem_sites     = ["Birmingham", "Bristol", "Cardiff", "Edinburgh", "Glasgow", "Leeds", "Liverpool", "London", "Manchester", "Newcastle"]
    onprem_subnets = {
      "Client WiFi" = { cidr = 24 }
      "Management"  = { cidr = 24 }
      "Guest"       = { cidr = 24 }
    }
  }

  assert {
    condition     = length(bloxone_ipam_ip_space.onprem) == 1 && length(bloxone_ipam_address_block.onprem) == 1 && length(bloxone_ipam_address_block.site) == 10 && length(bloxone_ipam_subnet.onprem) == 30
    error_message = "Enabling on-prem must plan ten site blocks and thirty subnets."
  }

  assert {
    condition     = bloxone_ipam_subnet.onprem["London/Client WiFi"].next_available_id == bloxone_ipam_address_block.site["London"].id
    error_message = "Each subnet must be allocated from its site block."
  }

  assert {
    condition     = alltrue([for site, block in bloxone_ipam_address_block.site : block.tags["Site"] == site]) && alltrue([for key, subnet in bloxone_ipam_subnet.onprem : subnet.tags["Site"] == split("/", key)[0]])
    error_message = "Each site block and subnet must have a Site tag matching its site."
  }

  assert {
    condition     = length(bloxone_ipam_ip_space.onprem[0].default_realms) == 1 && bloxone_ipam_ip_space.onprem[0].default_realms[0] == bloxone_federation_federated_realm.this.id
    error_message = "The on-prem IP space must use the federated realm as its default realm."
  }
}

run "reject_onprem_fld" {
  command = plan

  variables {
    network_requests = { servers = { environment = "onprem", cidr = 24 } }
  }

  expect_failures = [var.network_requests]
}

run "reject_subnet_as_large_as_site" {
  command = plan

  variables {
    network_requests = {}
    onprem_enabled   = true
    onprem_sites     = ["London"]
    onprem_subnets   = { Guest = { cidr = 20 } }
  }

  expect_failures = [bloxone_ipam_subnet.onprem["London/Guest"]]
}
