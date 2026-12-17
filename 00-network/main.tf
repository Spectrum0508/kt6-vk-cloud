provider "vkcs" {}
variable "external_network_id" { type = string }
resource "vkcs_networking_network" "lab" {
  name               = "devops-korolev-lab"
  sdn                = "sprut"
  private_dns_domain = "mcs.local."
}
resource "vkcs_networking_subnet" "lab" {
  name       = "devops-korolev-subnet"
  network_id = vkcs_networking_network.lab.id
  cidr       = "10.77.0.0/24"

  enable_dhcp = true
}
resource "vkcs_networking_router" "lab" {
  name                = "devops-korolev-router"
  external_network_id = var.external_network_id
}
resource "vkcs_networking_router_interface" "lab" {
  router_id = vkcs_networking_router.lab.id
  subnet_id = vkcs_networking_subnet.lab.id
}
output "network_id" { value = vkcs_networking_network.lab.id }
output "subnet_id" { value = vkcs_networking_subnet.lab.id }
