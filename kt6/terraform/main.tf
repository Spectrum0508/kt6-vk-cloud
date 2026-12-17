resource "vkcs_networking_secgroup" "lb" { name = "devops-korolev-lb" }
resource "vkcs_networking_secgroup" "app" { name = "devops-korolev-app" }
resource "vkcs_networking_secgroup" "db" { name = "devops-korolev-db" }
resource "vkcs_networking_secgroup_rule" "ssh_lb" {
  security_group_id = vkcs_networking_secgroup.lb.id
  direction         = "ingress"

  protocol         = "tcp"
  port_range_min   = 22
  port_range_max   = 22
  remote_ip_prefix = var.admin_cidr
}
resource "vkcs_networking_secgroup_rule" "ssh_app" {
  security_group_id = vkcs_networking_secgroup.app.id
  direction         = "ingress"

  protocol        = "tcp"
  port_range_min  = 22
  port_range_max  = 22
  remote_group_id = vkcs_networking_secgroup.lb.id
}
resource "vkcs_networking_secgroup_rule" "http" {
  security_group_id = vkcs_networking_secgroup.lb.id
  direction         = "ingress"

  protocol         = "tcp"
  port_range_min   = 80
  port_range_max   = 80
  remote_ip_prefix = "0.0.0.0/0"
}
resource "vkcs_networking_secgroup_rule" "https" {
  security_group_id = vkcs_networking_secgroup.lb.id
  direction         = "ingress"

  protocol         = "tcp"
  port_range_min   = 443
  port_range_max   = 443
  remote_ip_prefix = "0.0.0.0/0"
}
resource "vkcs_networking_secgroup_rule" "backend" {
  security_group_id = vkcs_networking_secgroup.app.id
  direction         = "ingress"

  protocol        = "tcp"
  port_range_min  = 80
  port_range_max  = 80
  remote_group_id = vkcs_networking_secgroup.lb.id
}
resource "vkcs_networking_secgroup_rule" "db_apps" {
  security_group_id = vkcs_networking_secgroup.db.id
  direction         = "ingress"

  protocol        = "tcp"
  port_range_min  = 3306
  port_range_max  = 3306
  remote_group_id = vkcs_networking_secgroup.app.id
}
module "lb" {
  source = "../../modules/vm"

  name                = "Ubuntu-${var.lastname}"
  zone                = "MS1"
  size                = 20
  image_id            = var.image_id
  flavor_id           = lookup(var.zone_flavor_ids, "MS1", var.flavor_id)
  network_id          = var.network_id
  subnet_id           = var.subnet_id
  keypair             = var.keypair
  security_group_ids  = [vkcs_networking_secgroup.lb.id]
  external_network_id = var.external_network_id
  floating            = true
}
module "app" {
  source   = "../../modules/vm"
  for_each = { "1" = "PA2", "2" = "ME1" }

  name                = "Ubuntu-${each.key}-${var.lastname}"
  zone                = each.value
  size                = 20
  image_id            = var.image_id
  flavor_id           = lookup(var.zone_flavor_ids, each.value, var.flavor_id)
  network_id          = var.network_id
  subnet_id           = var.subnet_id
  keypair             = var.keypair
  security_group_ids  = [vkcs_networking_secgroup.app.id]
  external_network_id = var.external_network_id
  floating            = false
}

variable "db_flavor_id" { type = string }
variable "db_password" {
  type      = string
  sensitive = true
}
module "mysql" {
  source             = "../../modules/mysql"
  name               = "mysql-${var.lastname}"
  network_id         = var.network_id
  subnet_id          = var.subnet_id
  security_group_ids = [vkcs_networking_secgroup.db.id]
  flavor_id          = var.db_flavor_id
  password           = var.db_password
}
output "db_host" { value = module.mysql.host }

output "lb_ip" { value = module.lb.ip }
output "lb_floating_ip" { value = module.lb.floating_ip }
output "apps" { value = { for k, v in module.app : k => v.ip } }
