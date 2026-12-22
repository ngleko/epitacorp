# GÉNÉRÉ par iac/tools/qmconf_vers_terraform.py à partir des « qm config » réels.
# Ne pas modifier à la main : changer la VM, régénérer, puis vérifier avec « terraform plan ».
locals {
  vms = {
    "GW-OPNSENSE-01" = {
      vm_id          = 100
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 1
      agent          = false
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "other"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "f055f357-f2fe-4c35-a488-e52b64ac2cda"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 20
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = null
          mac_address  = "BC:24:11:C2:F9:2F"
          firewall     = false
          trunks       = null
          disconnected = false
        },
        {
          bridge       = "vmbr1"
          vlan_id      = null
          mac_address  = "BC:24:11:B3:23:1D"
          firewall     = false
          trunks       = "10;20;30;35;40;50;60;99"
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "DMZ-PROXY-01" = {
      vm_id          = 110
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "8d1fd098-324c-4434-9bee-2b92ef95d679"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 32
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 10
          mac_address  = "BC:24:11:E2:FB:B7"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "DMZ-BASTION-01" = {
      vm_id          = 111
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "6ba20364-0911-4fce-b1b1-5d73da383f54"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 32
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 10
          mac_address  = "BC:24:11:62:15:A2"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "DMZ-VPN-01" = {
      vm_id          = 113
      description    = "Routeur VPN NetBird (routing peer) - VLAN10 DMZ - 10.0.10.13. Cree le 09/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = null
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "7319d61b-c179-4fba-8001-502ea81bbc36"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 16
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 10
          mac_address  = "BC:24:11:75:B0:D6"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.10.13/24"
        ipv4_gateway      = "10.0.10.1"
        dns_servers       = ["10.0.10.1"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/dmz-vpn-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "CORE-AD-01" = {
      vm_id          = 210
      description    = "Second controleur de domaine epitacorp.local (redondance AD/DNS/LDAPS avec CORE-AD-02). 10.0.20.10. Recree le 09/12/2026."
      template       = false
      on_boot        = true
      startup_order  = 3
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "win11"
      bios           = "ovmf"
      machine        = "pc-q35-11.1"
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "6cd89899-ffac-4fc1-9e12-0b756a9e677c"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = {
        datastore_id      = "nvme-data"
        pre_enrolled_keys = true
      }
      tpm = "nvme-data"
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:ED:99:80"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = [
        {
          interface = "ide2"
          file_id   = "none"
        }
      ]
      cloud_init = null
    }
    "CORE-PKI-01" = {
      vm_id          = 212
      description    = "CORE-PKI-01 - Step-CA (internal CA). 10.0.20.12/24 VLAN20"
      template       = false
      on_boot        = true
      startup_order  = null
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "host"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "b8bf3a95-38c4-45cd-8bf1-a5c8ce28ee3d"
      serial_console = true
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "ignore"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:AC:20:E6"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.20.12/24"
        ipv4_gateway      = "10.0.20.1"
        dns_servers       = ["10.0.20.16", "10.0.20.1"]
        dns_domain        = null
        user_data_file_id = null
        username          = "epita"
        ssh_keys          = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILL152Nqg5urJDPwmbSogAtTKtDEdWCLQnK16GBXOiVA clement@clement-ThinkBook-16-G7-ARP", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICUTvOl+gJkPPyFjn6QHWHPoz/qEKPCP5801oJL81vio epitacorp-claude"]
      }
    }
    "CORE-MON-01" = {
      vm_id          = 213
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "0a740768-56ef-4cdb-baa9-357d13eb9094"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:9B:C9:29"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "CORE-ADMIN-01" = {
      vm_id          = 214
      description    = null
      template       = false
      on_boot        = false
      startup_order  = null
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "win10"
      bios           = "seabios"
      machine        = "pc-i440fx-11.1"
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "403c97e1-7fed-40b4-b42b-f0f9d8a68e6a"
      serial_console = false
      vga_serial     = false
      boot_order     = ["sata0", "ide2", "net0"]
      disks = [
        {
          interface    = "sata0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = false
          discard      = "ignore"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:C5:14:34"
          firewall     = true
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = [
        {
          interface = "ide2"
          file_id   = "nvme-iso:iso/virtio-win.iso"
        }
      ]
      cloud_init = null
    }
    "CORE-IAM-01" = {
      vm_id          = 215
      description    = "SSO Keycloak - VLAN20 - 10.0.20.15 - 8080 (via DMZ-PROXY-01)"
      template       = false
      on_boot        = true
      startup_order  = 5
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "b092a791-5a3d-4b23-9599-249bb23ad89f"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 32
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:06:4E:DF"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.20.15/24"
        ipv4_gateway      = "10.0.20.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/iam-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "CORE-AD-02" = {
      vm_id          = 216
      description    = "Second controleur de domaine epitacorp.local (remplacera CORE-AD-01 dont la licence d evaluation expire). 10.0.20.16. Cree le 08/12/2026."
      template       = false
      on_boot        = true
      startup_order  = 3
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "win11"
      bios           = "ovmf"
      machine        = "pc-q35-11.1"
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "87ecd13b-5dfa-48bc-86ca-6c13c855edf6"
      serial_console = false
      vga_serial     = false
      boot_order     = ["ide2", "scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = {
        datastore_id      = "nvme-data"
        pre_enrolled_keys = true
      }
      tpm = "nvme-data"
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 20
          mac_address  = "BC:24:11:EC:7C:AE"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = [
        {
          interface = "ide0"
          file_id   = "nvme-iso:iso/virtio-win.iso"
        },
        {
          interface = "ide2"
          file_id   = "nvme-iso:iso/ws2022-eval-fr.iso"
        },
        {
          interface = "ide3"
          file_id   = "nvme-iso:iso/autounattend-core-ad-02.iso"
        }
      ]
      cloud_init = null
    }
    "METIER-MAIL-01" = {
      vm_id          = 310
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "f6364308-c8af-4a0d-9275-0ea1e9f5c35e"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:25:17:2F"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "METIER-SMB-01" = {
      vm_id          = 311
      description    = "Samba membre du domaine - VLAN30 - 10.0.30.11 - 445. Cree le 08/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "89ee31d4-94b4-48fb-bc12-53b859fbf725"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:3A:0D:36"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.11/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-smb-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-WEB-01" = {
      vm_id          = 312
      description    = "Intranet Nginx HTTPS - VLAN30 - 10.0.30.12 - intranet.epitacorp.local. Cree le 08/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 1
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 1024
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "ca7e5ba7-77b0-4f06-b259-9436b0ee3ecf"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 20
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:C1:BB:B3"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.12/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-web-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-ERP-01" = {
      vm_id          = 313
      description    = "ERP Odoo - VLAN30 - 10.0.30.13 - 8069/8072 (via DMZ-PROXY-01)"
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 3072
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "8786bd22-0292-43c3-8429-7b75d18ecc1d"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 32
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:29:53:04"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.13/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.30.1"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/erp-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-CHAT-01" = {
      vm_id          = 314
      description    = "Messagerie interne Matrix Synapse + Element - VLAN30 - 10.0.30.14 - chat.epitacorp.local / matrix.epitacorp.local. Cree le 08/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "72aac5b8-ae82-489c-bfc5-1255b80d6963"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:62:C1:BF"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.14/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-chat-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-GLPI-01" = {
      vm_id          = 315
      description    = "GLPI helpdesk + inventaire du parc - VLAN30 - 10.0.30.15 - glpi.epitacorp.local. Cree le 09/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "46dc59bf-9567-43ba-a1ed-b7f1a6ef1d8d"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:26:08:EA"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.15/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-glpi-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-VAULT-01" = {
      vm_id          = 316
      description    = "Coffre-fort de mots de passe Vaultwarden - VLAN30 - 10.0.30.16 - vault.epitacorp.local. Cree le 09/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "7d808206-1fa7-46b9-bed6-6e443e144a66"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 20
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:91:E8:61"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.16/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-vault-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "METIER-GIT-01" = {
      vm_id          = 317
      description    = "Forge Git GitLab CE - VLAN30 - 10.0.30.17 - git.epitacorp.local. Cree le 10/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 4
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 8192
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "d6b95330-b2f5-4249-b556-652da056ec71"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:49:DA:12"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.17/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/metier-git-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "IA-UI-01" = {
      vm_id          = 320
      description    = "Open WebUI + LiteLLM + Nginx - ia.epitacorp.local - 10.0.30.20:443. Cree le 08/12/2026."
      template       = false
      on_boot        = true
      startup_order  = 20
      agent          = true
      cores          = 4
      sockets        = 1
      cpu_type       = "host"
      memory         = 8192
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "76d16378-b282-4799-adef-69afbb65a2a3"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 30
          mac_address  = "BC:24:11:86:4B:2D"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.30.20/24"
        ipv4_gateway      = "10.0.30.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/ia-ui-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "IA-OLLAMA-01" = {
      vm_id          = 350
      description    = "Moteur IA Ollama - VLAN35 isole - 10.0.35.10:11434 (IA-UI-01 seul). CPU host (AVX, pas AVX2). Cree le 08/12/2026."
      template       = false
      on_boot        = true
      startup_order  = 20
      agent          = true
      cores          = 8
      sockets        = 1
      cpu_type       = "host"
      memory         = 8192
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "29e31802-bf56-45b9-8249-70d7120594bc"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 35
          mac_address  = "BC:24:11:6C:2D:3F"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.35.10/24"
        ipv4_gateway      = "10.0.35.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/ia-ollama-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "DATA-SGBD-01" = {
      vm_id          = 410
      description    = "PostgreSQL 16 - VLAN40 - 10.0.40.10 - 5432 depuis Metier et CORE-IAM-01. Cree le 08/12/2026 (clone 9000)."
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "43100f4f-34cd-4cd5-a419-ac3fefebad8a"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 40
          mac_address  = "BC:24:11:8A:41:E2"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.40.10/24"
        ipv4_gateway      = "10.0.40.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/data-sgbd-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "DATA-PBS-01" = {
      vm_id          = 411
      description    = "Proxmox Backup Server - VLAN40 - 10.0.40.13:8007. Datastore sur scsi1 = local-lvm (disque physique sda, separe du NVMe des VM). Cree le 08/12/2026."
      template       = false
      on_boot        = true
      startup_order  = 5
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "7349069e-87bc-4986-a59e-ec85d6273297"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 20
          iothread     = true
          discard      = "on"
          serial       = null
        },
        {
          interface    = "scsi1"
          datastore_id = "local-lvm"
          size         = 180
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 40
          mac_address  = "BC:24:11:38:74:52"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = "10.0.40.13/24"
        ipv4_gateway      = "10.0.40.1"
        dns_servers       = ["10.0.20.16"]
        dns_domain        = "epitacorp.local"
        user_data_file_id = "local:snippets/data-pbs-01-user.yaml"
        username          = null
        ssh_keys          = []
      }
    }
    "DATA-SIEM-01" = {
      vm_id          = 412
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 4
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 8192
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "509697cd-3071-41aa-b0a5-17b30ae19e72"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 100
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 40
          mac_address  = "BC:24:11:E1:03:C3"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "DATA-NAS-01" = {
      vm_id          = 414
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 8192
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "dbdf7abb-1e16-4a64-95e1-b4ba7d0544bf"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 32
          iothread     = true
          discard      = "on"
          serial       = null
        },
        {
          interface    = "scsi1"
          datastore_id = "nvme-data"
          size         = 200
          iothread     = true
          discard      = "on"
          serial       = "NASDATA01"
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 40
          mac_address  = "BC:24:11:2B:58:B5"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "USERS-LNX-01" = {
      vm_id          = 511
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "13e3d43d-5906-4a8c-aa65-72be14257be2"
      serial_console = false
      vga_serial     = false
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 40
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 50
          mac_address  = "BC:24:11:96:E4:03"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "USERS-WIN-01" = {
      vm_id          = 514
      description    = null
      template       = false
      on_boot        = true
      startup_order  = 10
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 4096
      os_type        = "win11"
      bios           = "ovmf"
      machine        = "pc-q35-10.1"
      scsi_hardware  = "lsi"
      smbios_uuid    = "2d2451e6-1374-4ca8-8dec-497e54185a1f"
      serial_console = false
      vga_serial     = false
      boot_order     = ["sata0"]
      disks = [
        {
          interface    = "sata0"
          datastore_id = "nvme-data"
          size         = 60
          iothread     = false
          discard      = "on"
          serial       = null
        }
      ]
      efi = {
        datastore_id      = "nvme-data"
        pre_enrolled_keys = true
      }
      tpm = "nvme-data"
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = 50
          mac_address  = "BC:24:11:3E:88:8A"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms     = []
      cloud_init = null
    }
    "tpl-ubuntu-2404-cloud" = {
      vm_id          = 9000
      description    = "Modele Ubuntu Server 24.04 cloud-init VIERGE (image noble-server-cloudimg). Cree le 08/12/2026. Ne rien installer dedans."
      template       = true
      on_boot        = false
      startup_order  = null
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "7d88ae5e-afb9-49e0-8e74-324c033e926f"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 3
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = null
          mac_address  = "BC:24:11:73:5A:39"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = null
        ipv4_gateway      = null
        dns_servers       = []
        dns_domain        = null
        user_data_file_id = null
        username          = null
        ssh_keys          = []
      }
    }
    "tpl-debian-12-cloud" = {
      vm_id          = 9001
      description    = "Modele Debian 12 cloud-init VIERGE (genericcloud). Cree le 08/12/2026 pour PBS."
      template       = true
      on_boot        = false
      startup_order  = null
      agent          = true
      cores          = 2
      sockets        = 1
      cpu_type       = "x86-64-v2-AES"
      memory         = 2048
      os_type        = "l26"
      bios           = "seabios"
      machine        = null
      scsi_hardware  = "virtio-scsi-single"
      smbios_uuid    = "48863685-aeb8-4fc9-9d3a-da0e093bd96c"
      serial_console = true
      vga_serial     = true
      boot_order     = ["scsi0"]
      disks = [
        {
          interface    = "scsi0"
          datastore_id = "nvme-data"
          size         = 3
          iothread     = true
          discard      = "on"
          serial       = null
        }
      ]
      efi = null
      tpm = null
      networks = [
        {
          bridge       = "vmbr1"
          vlan_id      = null
          mac_address  = "BC:24:11:08:4A:8D"
          firewall     = false
          trunks       = null
          disconnected = false
        }
      ]
      cdroms = []
      cloud_init = {
        interface         = "ide2"
        datastore_id      = "nvme-data"
        ipv4_address      = null
        ipv4_gateway      = null
        dns_servers       = []
        dns_domain        = null
        user_data_file_id = null
        username          = null
        ssh_keys          = []
      }
    }
  }
}
