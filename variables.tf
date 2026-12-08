variable "csp_url" {
  description = "Infoblox Portal URL. Leave null to use INFOBLOX_PORTAL_URL."
  type        = string
  default     = null
}

variable "realm_name" {
  description = "Name of the Federated Realm."
  type        = string
  default     = "Global-Realm"
}

variable "root_cidr" {
  description = "Static parent allocation for the realm. Every other block and network is allocated dynamically beneath it."
  type        = string
  default     = "10.0.0.0/8"

  validation {
    condition     = can(cidrhost(var.root_cidr, 0)) && cidrhost(var.root_cidr, 0) == split("/", var.root_cidr)[0]
    error_message = "root_cidr must be a valid network address in CIDR notation, e.g. a.b.c.d/n."
  }
}

variable "federated_blocks" {
  description = "Federated Blocks allocated next-available from the root block, keyed by environment. Network requests reference these keys."
  type = map(object({
    name    = string
    cidr    = optional(number, 16)
    comment = optional(string, "")
  }))

  default = {
    aws    = { name = "AWS", comment = "Address space federated to AWS" }
    azure  = { name = "Azure", comment = "Address space federated to Azure" }
    onprem = { name = "On-Prem", comment = "Address space federated to on-premises" }
  }
}

variable "network_requests" {
  description = <<-EOT
    Future provider address blocks to reserve as Forward Looking Delegations,
    allocated next-available from the Federated Block of the given cloud
    environment. On-prem requests use onprem_sites and onprem_subnets instead.
    Provider subnets are discovered separately.
      environment - key of var.federated_blocks (aws | azure)
      cidr        - prefix length of the requested network
  EOT
  type = map(object({
    environment = string
    cidr        = number
    comment     = optional(string, "")
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.network_requests) : r.cidr >= 8 && r.cidr <= 32])
    error_message = "Each network request cidr must be between 8 and 32."
  }

  validation {
    condition     = alltrue([for r in values(var.network_requests) : r.environment != "onprem"])
    error_message = "On-prem subnets must be configured using onprem_sites and onprem_subnets, not network_requests."
  }
}

variable "onprem_enabled" {
  description = "Whether to manage the on-prem IP space, address block and subnets."
  type        = bool
  default     = false
}

variable "onprem_sites" {
  description = "Site names for on-prem address blocks."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for site in var.onprem_sites : length(trimspace(site)) > 0 && !strcontains(site, "/")])
    error_message = "Site names must not be empty or contain '/'."
  }
}

variable "onprem_site_cidr" {
  description = "Prefix length allocated next-available for each on-prem site."
  type        = number
  default     = 20

  validation {
    condition     = var.onprem_site_cidr >= 1 && var.onprem_site_cidr <= 31 && floor(var.onprem_site_cidr) == var.onprem_site_cidr
    error_message = "onprem_site_cidr must be a whole number between 1 and 31."
  }
}

variable "onprem_subnets" {
  description = "Subnet types allocated next-available in every on-prem site."
  type = map(object({
    cidr    = number
    comment = optional(string, "")
  }))
  default = {}

  validation {
    condition     = alltrue([for name, subnet in var.onprem_subnets : length(trimspace(name)) > 0 && !strcontains(name, "/") && subnet.cidr >= 1 && subnet.cidr <= 32 && floor(subnet.cidr) == subnet.cidr])
    error_message = "Subnet names must not be empty or contain '/', and cidrs must be whole numbers between 1 and 32."
  }
}
