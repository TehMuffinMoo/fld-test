output "federated_realm_id" {
  value = bloxone_federation_federated_realm.this.id
}

output "root_block" {
  value = "${bloxone_federation_federated_block.root.address}/${bloxone_federation_federated_block.root.cidr}"
}

output "federated_blocks" {
  value = {
    for k, b in bloxone_federation_federated_block.this : k => {
      id   = b.id
      cidr = "${b.address}/${b.cidr}"
    }
  }
}

output "provisioned_networks" {
  description = "Future provider address blocks reserved as Forward Looking Delegations; no provider networks or subnets are created."
  value = {
    for k, d in bloxone_federation_forward_looking_delegation.this : k => {
      id          = d.id
      environment = var.network_requests[k].environment
      cidr        = "${d.address}/${d.cidr}"
    }
  }
}

output "onprem_sites" {
  description = "On-prem site address blocks."
  value = {
    for name, block in bloxone_ipam_address_block.site : name => {
      id   = block.id
      cidr = "${block.address}/${block.cidr}"
    }
  }
}

output "onprem_subnets" {
  description = "On-prem IPAM subnets."
  value = {
    for name, subnet in bloxone_ipam_subnet.onprem : name => {
      id   = subnet.id
      cidr = "${subnet.address}/${subnet.cidr}"
    }
  }
}
