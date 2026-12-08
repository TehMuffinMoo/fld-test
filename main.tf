resource "bloxone_federation_federated_realm" "this" {
  name    = var.realm_name
  comment = "Federated Realm for AWS, Azure and On-Prem address space"
}

resource "bloxone_federation_federated_block" "root" {
  name            = "${var.realm_name}-Root"
  federated_realm = bloxone_federation_federated_realm.this.id
  address         = split("/", var.root_cidr)[0]
  cidr            = tonumber(split("/", var.root_cidr)[1])
  comment         = "Root address space for ${var.realm_name}"
}

resource "bloxone_federation_federated_block" "this" {
  for_each = var.federated_blocks

  name              = each.value.name
  federated_realm   = bloxone_federation_federated_realm.this.id
  next_available_id = bloxone_federation_federated_block.root.id
  cidr              = each.value.cidr
  comment           = each.value.comment
}
