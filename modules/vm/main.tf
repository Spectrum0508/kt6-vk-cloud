variable "name" { type = string }
variable "zone" { type = string }
variable "size" { type = number }
variable "image_id" { type = string }
variable "flavor_id" { type = string }
variable "network_id" { type = string }
variable "subnet_id" { type = string }
variable "keypair" { type = string }
variable "security_group_ids" { type = list(string) }
variable "external_network_id" { type = string }
variable "floating" { default = false }
resource "vkcs_networking_port" "vm" {
  name               = var.name
  network_id         = var.network_id
  security_group_ids = var.security_group_ids
  fixed_ip { subnet_id = var.subnet_id }
}
resource "vkcs_compute_instance" "vm" {
  name              = var.name
  availability_zone = var.zone
  flavor_id         = var.flavor_id
  key_pair          = var.keypair
  block_device {
    uuid                  = var.image_id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.size
    volume_type           = "ceph-ssd"
    boot_index            = 0
    delete_on_termination = true
  }
  network { port = vkcs_networking_port.vm.id }
  lifecycle { prevent_destroy = true }
}
resource "vkcs_networking_floatingip" "vm" {
  count = var.floating ? 1 : 0
  pool  = var.external_network_id
}
resource "vkcs_networking_floatingip_associate" "vm" {
  count       = var.floating ? 1 : 0
  floating_ip = vkcs_networking_floatingip.vm[0].address
  port_id     = vkcs_networking_port.vm.id
}
output "ip" { value = vkcs_networking_port.vm.all_fixed_ips[0] }
output "id" { value = vkcs_compute_instance.vm.id }
output "floating_ip" { value = try(vkcs_networking_floatingip.vm[0].address, null) }
