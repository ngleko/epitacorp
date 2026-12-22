# Identifiants : jamais dans le code. Exporter avant usage (voir README) :
#   export PROXMOX_VE_ENDPOINT=https://<hôte Proxmox>:8006/
#   export PROXMOX_VE_USERNAME=root@pam
#   export PROXMOX_VE_PASSWORD=...        (coffre : vault_proxmox_root_password ; deploy.sh l'exporte)
#   export PROXMOX_VE_SSH_PASSWORD=...    (même mot de passe : envoi des cloud-init en reconstruction)
provider "proxmox" {
  # Le certificat de l'interface Proxmox est émis pour proxmox.epitacorp.local (réseau MGMT) ;
  # depuis le PC on passe par une adresse absente du certificat.
  insecure = true

  # SSH vers l'hôte : seulement pour envoyer les fichiers cloud-init lors d'une reconstruction.
  ssh {
    agent    = false
    username = "root"
    # Adresse de l'hôte vue depuis la machine qui lance Terraform (sinon le fournisseur vise l'adresse
    # locale de l'hôte, souvent injoignable). Corrigé le 11/12/2026, paramétré le 22/12/2026.
    node {
      name    = var.node_name
      address = var.proxmox_ssh_address
    }
  }
}
