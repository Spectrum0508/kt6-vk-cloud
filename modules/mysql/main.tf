variable "name" { type = string }
variable "network_id" { type = string }
variable "subnet_id" { type = string }
variable "security_group_ids" { type = list(string) }
variable "flavor_id" { type = string }
variable "size" { default = 10 }
variable "zone" { default = "MS1" }
variable "password" {
  type      = string
  sensitive = true
}
resource "vkcs_db_instance" "mysql" {
  name                = var.name
  availability_zone   = var.zone
  flavor_id           = var.flavor_id
  size                = var.size
  volume_type         = "ceph-ssd"
  floating_ip_enabled = false
  datastore {
    type    = "mysql"
    version = "8.0"
  }
  network {
    uuid            = var.network_id
    subnet_id       = var.subnet_id
    security_groups = var.security_group_ids
  }
  lifecycle { prevent_destroy = true }
}
resource "vkcs_db_database" "app" {
  dbms_id = vkcs_db_instance.mysql.id
  name    = "devops_lab"
  charset = "utf8mb4"
  collate = "utf8mb4_unicode_ci"
}
resource "vkcs_db_user" "app" {
  dbms_id   = vkcs_db_instance.mysql.id
  name      = "devops_app"
  password  = var.password
  databases = [vkcs_db_database.app.name]
}
output "host" { value = vkcs_db_instance.mysql.ip }
output "database" { value = vkcs_db_database.app.name }
