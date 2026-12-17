mock_provider "vkcs" {
  override_during = plan
  mock_resource "vkcs_networking_port" {
    defaults = { all_fixed_ips = ["10.77.0.10"] }
  }
}
override_resource {
  target          = vkcs_networking_secgroup.app
  override_during = plan
  values          = { id = "00000000-0000-0000-0000-000000000011" }
}
override_resource {
  target          = vkcs_networking_secgroup.lb
  override_during = plan
  values          = { id = "00000000-0000-0000-0000-000000000012" }
}
override_resource {
  target          = vkcs_networking_secgroup.db
  override_during = plan
  values          = { id = "00000000-0000-0000-0000-000000000013" }
}
variables {
  network_id          = "00000000-0000-0000-0000-000000000001"
  subnet_id           = "00000000-0000-0000-0000-000000000002"
  external_network_id = "00000000-0000-0000-0000-000000000003"
  image_id            = "00000000-0000-0000-0000-000000000004"
  flavor_id           = "00000000-0000-0000-0000-000000000005"
  db_flavor_id        = "00000000-0000-0000-0000-000000000006"
  admin_cidr          = "192.0.2.10/32"
  keypair             = "test-public-key-name"
  db_password         = "TEST_ONLY_NOT_A_REAL_PASSWORD_123"
}
run "security_group_boundaries" {
  command = plan # MOCK PROVIDER ONLY: zero cloud requests
  assert {
    condition     = vkcs_networking_secgroup_rule.db_apps.remote_group_id == vkcs_networking_secgroup.app.id && vkcs_networking_secgroup_rule.db_apps.port_range_min == 3306
    error_message = "Only app security group may access MySQL3306."
  }
  assert {
    condition     = vkcs_networking_secgroup_rule.backend.remote_group_id == vkcs_networking_secgroup.lb.id
    error_message = "Backend HTTP must accept only the load balancer group."
  }
  assert {
    condition     = vkcs_networking_secgroup_rule.ssh_lb.remote_ip_prefix == "192.0.2.10/32"
    error_message = "Administrative SSH must not be public."
  }
  assert {
    condition     = length(module.app) == 2
    error_message = "Exactly two backend VMs required."
  }
}
