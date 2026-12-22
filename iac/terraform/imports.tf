# Rattache les VM existantes au code (Terraform >= 1.7).
import {
  for_each = { for k, v in local.vms : k => v.vm_id if !var.vierge } # serveur neuf : rien à rattacher
  to       = proxmox_virtual_environment_vm.vm[each.key]
  id       = "${var.node_name}/${each.value}"
}
