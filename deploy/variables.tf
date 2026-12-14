variable "tenancy_ocid" {
  type = string
}

variable "user_ocid" {
  type = string
}

variable "fingerprint" {
  type = string
}

variable "private_key_path" {
  type = string
}

variable "region" {
  type = string
}

variable "ssh_password_hash" {
  type      = string
  sensitive = true
}

variable "ssh_public_key_file" {
  type    = string
  default = "/work/.cache/ssh/id_ed25519.pub"
}

variable "ad_index" {
  type    = number
  default = 0
}

variable "ocpus" {
  type    = number
  default = 2
}

variable "memory_gb" {
  type    = number
  default = 12
}

variable "boot_gb" {
  type    = number
  default = 100
}

variable "image_file" {
  type    = string
  default = "debian-13-genericcloud-arm64-20261116-2664.qcow2"
}
