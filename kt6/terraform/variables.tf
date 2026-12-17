provider "vkcs" {} # OS_* environment, never commit credentials
variable "lastname" { default = "korolev" }
variable "network_id" { type = string }
variable "subnet_id" { type = string }
variable "external_network_id" { type = string }
variable "admin_cidr" {
  type = string
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && !endswith(var.admin_cidr, "/0")
    error_message = "Use a restricted administrator CIDR, never /0."
  }
}
variable "image_id" { type = string } # Ubuntu 22.04, verify catalog
variable "flavor_id" { type = string }
variable "keypair" { type = string }

variable "zone_flavor_ids" {
  type        = map(string)
  default     = {}
  description = "Optional flavor UUID overrides per availability zone from the actual project catalog."
}
