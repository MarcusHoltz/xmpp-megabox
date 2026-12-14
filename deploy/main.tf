locals {
  name = "xmpp-megabox"

  tcp_ports = [22, 443, 3478, 5222, 5269, 5349]
  udp_ports = [3478]
  relay_min = 49152
  relay_max = 65535
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.tenancy_ocid
}

resource "oci_objectstorage_bucket" "images" {
  compartment_id = var.tenancy_ocid
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = "${local.name}-images"
  access_type    = "NoPublicAccess"
}

resource "oci_objectstorage_object" "debian" {
  namespace = data.oci_objectstorage_namespace.ns.namespace
  bucket    = oci_objectstorage_bucket.images.name
  object    = var.image_file
  source    = "/work/.cache/images/${var.image_file}"
}

resource "oci_core_image" "debian" {
  compartment_id = var.tenancy_ocid
  display_name   = trimsuffix(var.image_file, ".qcow2")
  launch_mode    = "PARAVIRTUALIZED"

  image_source_details {
    source_type              = "objectStorageTuple"
    namespace_name           = data.oci_objectstorage_namespace.ns.namespace
    bucket_name              = oci_objectstorage_bucket.images.name
    object_name              = oci_objectstorage_object.debian.object
    source_image_type        = "QCOW2"
    operating_system         = "Debian"
    operating_system_version = "13"
  }
}

data "oci_core_compute_global_image_capability_schemas" "global" {}

resource "oci_core_compute_image_capability_schema" "debian" {
  compartment_id = var.tenancy_ocid
  image_id       = oci_core_image.debian.id
  compute_global_image_capability_schema_version_name = (
    data.oci_core_compute_global_image_capability_schemas.global.compute_global_image_capability_schemas[0].current_version_name
  )
  schema_data = {
    "Compute.Firmware" = jsonencode({
      descriptorType = "enumstring"
      source         = "IMAGE"
      defaultValue   = "UEFI_64"
      values         = ["UEFI_64"]
    })
  }
}

resource "oci_core_shape_management" "a1" {
  compartment_id = var.tenancy_ocid
  image_id       = oci_core_image.debian.id
  shape_name     = "VM.Standard.A1.Flex"
}

resource "oci_core_vcn" "main" {
  compartment_id = var.tenancy_ocid
  cidr_blocks    = ["10.80.0.0/16"]
  display_name   = local.name
  dns_label      = "xmpp"
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = var.tenancy_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = local.name
}

resource "oci_core_route_table" "main" {
  compartment_id = var.tenancy_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = local.name

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }
}

resource "oci_core_security_list" "main" {
  compartment_id = var.tenancy_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = local.name

  dynamic "ingress_security_rules" {
    for_each = local.tcp_ports
    content {
      protocol = "6"
      source   = "0.0.0.0/0"
      tcp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  dynamic "ingress_security_rules" {
    for_each = local.udp_ports
    content {
      protocol = "17"
      source   = "0.0.0.0/0"
      udp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  ingress_security_rules {
    protocol = "17"
    source   = "0.0.0.0/0"
    udp_options {
      min = local.relay_min
      max = local.relay_max
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
}

resource "oci_core_subnet" "main" {
  compartment_id    = var.tenancy_ocid
  vcn_id            = oci_core_vcn.main.id
  cidr_block        = "10.80.1.0/24"
  display_name      = local.name
  dns_label         = "pub"
  route_table_id    = oci_core_route_table.main.id
  security_list_ids = [oci_core_security_list.main.id]
}

resource "oci_core_instance" "server" {
  compartment_id      = var.tenancy_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.ad_index].name
  display_name        = local.name
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_gb
  }

  source_details {
    source_type             = "image"
    source_id               = oci_core_image.debian.id
    boot_volume_size_in_gbs = var.boot_gb
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.main.id
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_file)
    user_data = base64encode("#cloud-config\n${yamlencode({
      ssh_pwauth = true
      chpasswd = {
        expire = false
        users  = [{ name = "debian", password = var.ssh_password_hash }]
      }
      package_update = true
      packages       = ["fail2ban"]
    })}")
  }

  depends_on = [
    oci_core_compute_image_capability_schema.debian,
    oci_core_shape_management.a1,
  ]
}
