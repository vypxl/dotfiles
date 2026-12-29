mock_provider "oci" {}

variables {
  region           = "eu-zurich-1"
  compartment_ocid = "ocid1.compartment.oc1..test"
}

run "private_by_default" {
  command = plan

  assert {
    condition = alltrue([
      for rule in oci_core_default_security_list.default.ingress_security_rules :
      rule.protocol == "1"
    ])
    error_message = "Shared subnet rules must not expose TCP or UDP on either VM."
  }

  assert {
    condition     = length(oci_core_network_security_group_security_rule.armada_emergency_ssh) == 0
    error_message = "Armada recovery SSH must default to closed."
  }

  assert {
    condition = (
      alltrue([for rule in oci_core_network_security_group_security_rule.x86_tcp :
        alltrue([for p in [80, 443, 2333] : p < rule.tcp_options[0].destination_port_range[0].min || p > rule.tcp_options[0].destination_port_range[0].max])
      ]) &&
      alltrue([for rule in oci_core_network_security_group_security_rule.x86_udp :
        alltrue([for p in [2333, 51820] : p < rule.udp_options[0].destination_port_range[0].min || p > rule.udp_options[0].destination_port_range[0].max])
      ])
    )
    error_message = "Keep the x86 Scoria relay ports closed."
  }
}

run "one_recovery_client" {
  command = plan
  variables {
    armada_emergency_ssh_ipv4 = "192.0.2.1"
  }
  assert {
    condition = (
      one(oci_core_network_security_group_security_rule.armada_emergency_ssh).source == "192.0.2.1/32" &&
      one(oci_core_network_security_group_security_rule.armada_emergency_ssh).protocol == "6" &&
      oci_core_network_security_group_security_rule.armada_emergency_ssh[0].tcp_options[0].destination_port_range[0].min == 22 &&
      oci_core_network_security_group_security_rule.armada_emergency_ssh[0].tcp_options[0].destination_port_range[0].max == 22
    )
    error_message = "Recovery must allow only SSH from one IPv4 address."
  }
}

run "reject_broad_source" {
  command = plan
  variables {
    armada_emergency_ssh_ipv4 = "0.0.0.0/0"
  }
  expect_failures = [var.armada_emergency_ssh_ipv4]
}
