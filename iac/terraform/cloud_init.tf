# Fichiers cloud-init (snippets) utilisés par les VM Linux, stockés sur « local:snippets ».
# Envoyés uniquement en reconstruction : en temps normal ils sont déjà sur l'hôte.
resource "proxmox_virtual_environment_file" "cloud_init" {
  for_each = var.reconstruction || var.vierge ? fileset("${path.module}/cloud-init", "*.yaml") : toset([])

  node_name    = var.node_name
  datastore_id = "local"
  content_type = "snippets"

  # Le hash du mot de passe console n'est pas dans le dépôt : il vient du coffre (repère __EPITADMIN_PASSWD_HASH__).
  source_raw {
    file_name = each.value
    data = replace(file("${path.module}/cloud-init/${each.value}"), "__EPITADMIN_PASSWD_HASH__",
    lookup(var.cloudinit_passwd_hashes, each.value, "!"))
  }
}
