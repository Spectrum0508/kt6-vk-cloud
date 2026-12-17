mock_provider "vkcs" {}
variables {
  name               = "mysql-korolev-test"
  network_id         = "00000000-0000-0000-0000-000000000001"
  subnet_id          = "00000000-0000-0000-0000-000000000002"
  security_group_ids = ["00000000-0000-0000-0000-000000000003"]
  flavor_id          = "00000000-0000-0000-0000-000000000004"
  password           = "TEST_ONLY_NOT_A_REAL_PASSWORD_123"
}
run "private_mysql8_database_and_user" {
  command = plan
  assert {
    condition     = vkcs_db_instance.mysql.floating_ip_enabled == false
    error_message = "Database must not receive public floating IP."
  }
  assert {
    condition     = vkcs_db_instance.mysql.datastore[0].version == "8.0"
    error_message = "MySQL8 required."
  }
  assert {
    condition     = vkcs_db_database.app.name == "devops_lab" && contains(vkcs_db_user.app.databases, "devops_lab")
    error_message = "Application database must be created and granted to the user."
  }
}
