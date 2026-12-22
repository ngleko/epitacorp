# EpitaCorp — machines virtuelles de l'hôte Proxmox « pve »
#
# Une ressource par VM, décrite dans vms.tf (généré depuis les « qm config » réels).
# - Infra existante : les blocs « import » (imports.tf) rattachent chaque VM réelle à ce code ;
#   « terraform plan » doit alors annoncer « No changes ».
# - Reconstruction : avec var.reconstruction = true, Terraform recrée les VM absentes
#   (Linux : clone des modèles cloud-init 9000/9001 ; Windows et appliances : disque vide,
#   à restaurer depuis PBS ou à réinstaller, voir README).

resource "proxmox_virtual_environment_vm" "vm" {
  for_each   = local.vms
  depends_on = [proxmox_virtual_environment_vm.modele, proxmox_virtual_environment_file.cloud_init]

  node_name   = var.node_name
  vm_id       = each.value.vm_id
  name        = each.key
  description = each.value.description
  template    = each.value.template
  on_boot     = each.value.on_boot
  started     = each.value.template ? false : !contains(var.vms_eteintes, each.key)
  protection  = true # Proxmox refuse la suppression de la VM

  bios          = each.value.bios
  machine       = each.value.machine
  scsi_hardware = each.value.scsi_hardware
  boot_order    = each.value.boot_order

  # Reconstruction des serveurs Linux : clone du modèle cloud-init correspondant.
  dynamic "clone" {
    for_each = (var.reconstruction || var.vierge) && (contains(keys(var.modeles_clone), each.key) || (var.vierge && contains(keys(var.linux_sans_cloudinit), each.key))) ? [1] : []
    content {
      vm_id = lookup(var.modeles_clone, each.key, 9000)
      full  = true
    }
  }

  dynamic "agent" {
    for_each = each.value.agent ? [1] : []
    content {
      enabled = true
    }
  }

  cpu {
    cores   = each.value.cores
    sockets = each.value.sockets
    type    = each.value.cpu_type
  }

  memory {
    dedicated = each.value.memory
  }

  # « other » est la valeur par défaut de Proxmox : le fournisseur ne la relit pas comme un bloc.
  dynamic "operating_system" {
    for_each = each.value.os_type == "other" ? [] : [each.value.os_type]
    content {
      type = operating_system.value
    }
  }

  dynamic "startup" {
    for_each = each.value.startup_order == null ? [] : [each.value.startup_order]
    content {
      order = startup.value
    }
  }

  dynamic "smbios" {
    for_each = each.value.smbios_uuid == null ? [] : [each.value.smbios_uuid]
    content {
      uuid = smbios.value
    }
  }

  dynamic "disk" {
    for_each = each.value.disks
    content {
      interface    = disk.value.interface
      datastore_id = lookup(var.stockages, disk.value.datastore_id, disk.value.datastore_id)
      size         = disk.value.size
      iothread     = disk.value.iothread
      discard      = disk.value.discard
      serial       = disk.value.serial
      file_format  = "raw"
    }
  }

  dynamic "efi_disk" {
    for_each = each.value.efi == null ? [] : [each.value.efi]
    content {
      datastore_id      = lookup(var.stockages, efi_disk.value.datastore_id, efi_disk.value.datastore_id)
      type              = "4m"
      pre_enrolled_keys = efi_disk.value.pre_enrolled_keys
    }
  }

  dynamic "tpm_state" {
    for_each = each.value.tpm == null ? [] : [each.value.tpm]
    content {
      datastore_id = lookup(var.stockages, tpm_state.value, tpm_state.value)
      version      = "v2.0"
    }
  }

  dynamic "network_device" {
    for_each = each.value.networks
    content {
      bridge       = lookup(var.ponts, network_device.value.bridge, network_device.value.bridge)
      vlan_id      = network_device.value.vlan_id
      mac_address  = network_device.value.mac_address
      firewall     = network_device.value.firewall
      trunks       = network_device.value.trunks
      disconnected = network_device.value.disconnected
      model        = "virtio"
    }
  }

  dynamic "serial_device" {
    for_each = each.value.serial_console ? [1] : []
    content {
      device = "socket"
    }
  }

  dynamic "vga" {
    for_each = each.value.vga_serial ? [1] : []
    content {
      type = "serial0"
    }
  }

  # Un seul lecteur CD géré par VM (limite du fournisseur) : le premier.
  dynamic "cdrom" {
    for_each = slice(each.value.cdroms, 0, min(1, length(each.value.cdroms)))
    content {
      interface = cdrom.value.interface
      file_id   = var.vierge ? "none" : cdrom.value.file_id # serveur neuf : ISO à insérer à la main
    }
  }

  dynamic "initialization" {
    for_each = each.value.cloud_init != null ? [each.value.cloud_init] : (
      var.vierge && contains(keys(var.linux_sans_cloudinit), each.key) ? [{
        interface    = "ide2", datastore_id = "nvme-data", ipv4_address = var.linux_sans_cloudinit[each.key].ip,
        ipv4_gateway = var.linux_sans_cloudinit[each.key].passerelle, dns_servers = [var.linux_sans_cloudinit[each.key].passerelle],
        dns_domain   = "epitacorp.local", user_data_file_id = "local:snippets/generique-user.yaml", username = null, ssh_keys = []
    }] : [])
    content {
      interface         = initialization.value.interface
      datastore_id      = lookup(var.stockages, initialization.value.datastore_id, initialization.value.datastore_id)
      user_data_file_id = initialization.value.user_data_file_id

      dynamic "ip_config" {
        for_each = initialization.value.ipv4_address == null ? [] : [1]
        content {
          ipv4 {
            address = initialization.value.ipv4_address
            gateway = initialization.value.ipv4_gateway
          }
        }
      }

      dynamic "dns" {
        for_each = length(initialization.value.dns_servers) == 0 && initialization.value.dns_domain == null ? [] : [1]
        content {
          servers = initialization.value.dns_servers
          domain  = initialization.value.dns_domain
        }
      }

      dynamic "user_account" {
        for_each = initialization.value.username == null ? [] : [1]
        content {
          username = initialization.value.username
          keys     = initialization.value.ssh_keys
        }
      }
    }
  }

  lifecycle {
    # Le clone ne sert qu'à la création ; les instantanés, vmgenid et l'état d'allumage
    # sont gérés hors Terraform.
    # smbios, scsi_hardware : le fournisseur ne relit pas toujours ces valeurs
    # (appliquées à la création ; USERS-WIN-01 n'a pas de contrôleur SCSI déclaré).
    # description : les notes publiées dans vms.tf sont nettoyées (aucun nom de serveur public).
    ignore_changes = [clone, smbios, scsi_hardware, description]
  }

}
