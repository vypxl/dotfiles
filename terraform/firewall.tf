# The two VMs share a subnet. OCI combines all allows, so keep the subnet's
# security list free of TCP/UDP ingress and put exceptions on each VNIC.
resource "oci_core_network_security_group" "armada" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "armada"
}

resource "oci_core_network_security_group_security_rule" "minecraft" {
  network_security_group_id = oci_core_network_security_group.armada.id
  description               = "Minecraft Java"
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  tcp_options {
    destination_port_range {
      min = 25565
      max = 25565
    }
  }
}

variable "armada_emergency_ssh_ipv4" {
  description = "Temporary public IPv4 address of the SSH client. Omit to close SSH."
  type        = string
  default     = null

  validation {
    condition     = var.armada_emergency_ssh_ipv4 == null || can(cidrnetmask("${var.armada_emergency_ssh_ipv4}/32"))
    error_message = "Provide one IPv4 address without a CIDR suffix."
  }
}

resource "oci_core_network_security_group_security_rule" "armada_emergency_ssh" {
  count                     = var.armada_emergency_ssh_ipv4 == null ? 0 : 1
  network_security_group_id = oci_core_network_security_group.armada.id
  description               = "Temporary Armada recovery SSH"
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "${var.armada_emergency_ssh_ipv4}/32"
  tcp_options {
    destination_port_range {
      min = 22
      max = 22
    }
  }
}

# Preserve the x86 VM's existing IPv4 access independently of Armada.
resource "oci_core_network_security_group" "x86" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "x86-server-0"
}

resource "oci_core_network_security_group_security_rule" "x86_tcp" {
  for_each                  = toset(["22", "80", "443", "2333", "6443", "25565"])
  network_security_group_id = oci_core_network_security_group.x86.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  tcp_options {
    destination_port_range {
      min = tonumber(each.key)
      max = tonumber(each.key)
    }
  }
}

resource "oci_core_network_security_group_security_rule" "x86_udp" {
  for_each                  = toset(["2333", "25565", "51820"])
  network_security_group_id = oci_core_network_security_group.x86.id
  direction                 = "INGRESS"
  protocol                  = "17"
  source                    = "0.0.0.0/0"
  udp_options {
    destination_port_range {
      min = tonumber(each.key)
      max = tonumber(each.key)
    }
  }
}
