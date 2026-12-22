# Rattache les VM existantes au code (Terraform >= 1.7).
import {
  for_each = local.vms
  to       = proxmox_virtual_environment_vm.vm[each.key]
  id       = "${var.node_name}/${each.value.vm_id}"
}
