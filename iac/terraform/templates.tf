# Modèles cloud-init construits par Terraform (déploiement vierge, ou modèles perdus).
# Terraform télécharge l'image cloud officielle, crée la VM modèle (template) puis clone les
# serveurs Linux à partir d'elle : aucune dépendance aux modèles d'un serveur existant.
locals {
  construire_modeles = var.vierge || var.construire_modeles
  modeles = {
    ubuntu = {
      vm_id   = 9000
      nom     = "tpl-ubuntu-2404-cloud"
      url     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
      fichier = "noble-server-cloudimg-amd64.img"
    }
    debian = {
      vm_id   = 9001
      nom     = "tpl-debian-12-cloud"
      url     = "https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-genericcloud-amd64.qcow2"
      fichier = "debian-12-genericcloud-amd64.img"
    }
  }
}

resource "proxmox_virtual_environment_download_file" "image" {
  for_each = local.construire_modeles ? local.modeles : {}

  node_name    = var.node_name
  datastore_id = var.stockage_images
  content_type = "iso"
  url          = each.value.url
  file_name    = each.value.fichier
  overwrite    = false
}

resource "proxmox_virtual_environment_vm" "modele" {
  for_each = local.construire_modeles ? local.modeles : {}

  node_name   = var.node_name
  vm_id       = each.value.vm_id
  name        = each.value.nom
  description = "Modèle cloud-init vierge (${each.value.fichier}), construit par Terraform."
  template    = true
  started     = false
  on_boot     = false

  agent { enabled = true }
  cpu {
    cores = 2
    type  = "x86-64-v2-AES"
  }
  memory { dedicated = 2048 }
  operating_system { type = "l26" }
  scsi_hardware = "virtio-scsi-single"
  boot_order    = ["scsi0"]

  disk {
    interface    = "scsi0"
    datastore_id = lookup(var.stockages, "nvme-data", "nvme-data")
    file_id      = proxmox_virtual_environment_download_file.image[each.key].id
    iothread     = true
    discard      = "on"
  }

  network_device { bridge = lookup(var.ponts, "vmbr1", "vmbr1") }
  serial_device {}
  vga { type = "serial0" }

  initialization {
    datastore_id = lookup(var.stockages, "nvme-data", "nvme-data")
  }
}
