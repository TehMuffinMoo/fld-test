# Each request reserves a future provider address block as a Forward Looking
# Delegation. Provider subnets are discovered separately, not created here.

locals {
  # A lookup returns distinct addresses for requests of the same size in an environment.
  # Lookups of different sizes are independent and can return overlapping ranges.
  allocation_groups = {
    for k, r in var.network_requests : "${r.environment}/${r.cidr}" => k... if r.environment != "onprem"
  }

  allocated_address = merge([
    for group, keys in local.allocation_groups : {
      for i, k in sort(keys) :
      k => data.bloxone_federation_next_available_federated_blocks.this[group].results[i]
    }
  ]...)
}

data "bloxone_federation_next_available_federated_blocks" "this" {
  for_each = local.allocation_groups

  id                    = bloxone_federation_federated_block.this[split("/", each.key)[0]].id
  cidr                  = tonumber(split("/", each.key)[1])
  federated_block_count = length(each.value)
}

resource "bloxone_federation_forward_looking_delegation" "this" {
  for_each = { for k, r in var.network_requests : k => r if r.environment != "onprem" }

  name             = each.key
  federated_realms = [bloxone_federation_federated_realm.this.id]
  address          = local.allocated_address[each.key]
  cidr             = each.value.cidr
  comment          = each.value.comment

  lifecycle {
    precondition {
      condition     = contains(keys(var.federated_blocks), each.value.environment)
      error_message = "environment must be a key in federated_blocks."
    }

    # The next-available lookup returns a fresh address on every plan; once a
    # delegation exists its address must stay put rather than be replaced.
    ignore_changes = [address]
  }
}
