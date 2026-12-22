output "inventaire" {
  description = "VM décrites : numéro, nom"
  value       = { for nom, v in local.vms : v.vm_id => nom }
}
