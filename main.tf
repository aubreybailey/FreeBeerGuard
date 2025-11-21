terraform {
  required_providers {
    oci = { source = "oracle/oci" }
  }
}

variable "compartment_id" {}
variable "ssh_public_key" {}

provider "oci" {
  region = "eu-frankfurt-1"
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

resource "oci_core_vcn" "fbg" {
  compartment_id = var.compartment_id
  cidr_blocks    = ["10.0.0.0/16"]
  display_name   = "fbg-net"
}

resource "oci_core_internet_gateway" "fbg" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.fbg.id
  display_name   = "fbg-gateway"
}

resource "oci_core_default_route_table" "fbg" {
  manage_default_resource_id = oci_core_vcn.fbg.default_route_table_id
  route_rules {
    network_entity_id = oci_core_internet_gateway.fbg.id
    destination       = "0.0.0.0/0"
  }
}

resource "oci_core_default_security_list" "fbg" {
  manage_default_resource_id = oci_core_vcn.fbg.default_security_list_id
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options { min = 22; max = 22 }
  }
  ingress_security_rules {
    protocol = "17"
    source   = "0.0.0.0/0"
    udp_options { min = 51820; max = 51820 }
  }
}

resource "oci_core_subnet" "fbg" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.fbg.id
  cidr_block     = "10.0.1.0/24"
  display_name   = "fbg-subnet"
}

data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = "VM.Standard.E2.1.Micro"
}

resource "oci_core_instance" "fbg" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  shape               = "VM.Standard.E2.1.Micro"
  display_name        = "fbg"

  create_vnic_details {
    subnet_id        = oci_core_subnet.fbg.id
    assign_public_ip = true
    display_name     = "fbg-nic"
  }

  source_details {
    source_type = "image"
    source_id   = data.oci_core_images.ubuntu.images[0].id
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(<<-EOF
      #!/bin/bash
      apt update && apt install -y wireguard
      cd /etc/wireguard
      wg genkey | tee private.key | wg pubkey > public.key
      cat > wg0.conf << CONFIG
      [Interface]
      PrivateKey = $(cat private.key)
      Address = 10.8.0.1/24
      ListenPort = 51820
      PostUp = iptables -t nat -A POSTROUTING -o $(ip -4 route ls | grep default | grep -Po '(?<=dev )(\S+)') -j MASQUERADE; iptables -A FORWARD -i wg0 -j ACCEPT
      PostDown = iptables -t nat -D POSTROUTING -o $(ip -4 route ls | grep default | grep -Po '(?<=dev )(\S+)') -j MASQUERADE; iptables -D FORWARD -i wg0 -j ACCEPT
      CONFIG
      echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf && sysctl -p
      systemctl enable --now wg-quick@wg0
    EOF
    )
  }
}

output "fbg_setup" {
  value = <<-EOF

    # FreeBeerGuard is ready at ${oci_core_instance.fbg.public_ip}

    SERVER_IP=${oci_core_instance.fbg.public_ip}
    SERVER_KEY=$(ssh -o StrictHostKeyChecking=no ubuntu@${oci_core_instance.fbg.public_ip} 'sudo cat /etc/wireguard/public.key')
    CLIENT_KEY=$(wg genkey)

    # Configure FreeBeerGuard:
    ssh ubuntu@${oci_core_instance.fbg.public_ip} "echo '[Peer]
    PublicKey = $(echo $CLIENT_KEY | wg pubkey)
    AllowedIPs = 10.8.0.2/32' | sudo tee -a /etc/wireguard/wg0.conf && sudo systemctl restart wg-quick@wg0"

    # Create fbg-client.conf:
    echo "[Interface]
    PrivateKey = $CLIENT_KEY
    Address = 10.8.0.2/24
    DNS = 1.1.1.1

    [Peer]
    PublicKey = $SERVER_KEY
    Endpoint = ${oci_core_instance.fbg.public_ip}:51820
    AllowedIPs = 0.0.0.0/0" > fbg-client.conf
  EOF
}
