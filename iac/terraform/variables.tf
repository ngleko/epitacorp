variable "node_name" {
  description = "Nom du nœud Proxmox"
  type        = string
  default     = "pve"
}

variable "reconstruction" {
  description = "false : décrire l'existant (plan sans écart). true : recréer les VM absentes (clone des modèles, envoi des cloud-init)."
  type        = bool
  default     = false
}

variable "vms_eteintes" {
  description = "VM laissées éteintes"
  type        = list(string)
  default     = ["DMZ-MANAGEMENT"]
}

variable "modeles_clone" {
  description = "Serveurs Linux recréés par clone d'un modèle cloud-init (9000 = Ubuntu 24.04, 9001 = Debian 12)"
  type        = map(number)
  default = {
    "DMZ-VPN-01"      = 9000
    "CORE-PKI-01"     = 9000
    "CORE-IAM-01"     = 9000
    "METIER-SMB-01"   = 9000
    "METIER-WEB-01"   = 9000
    "METIER-ERP-01"   = 9000
    "METIER-CHAT-01"  = 9000
    "METIER-GLPI-01"  = 9000
    "METIER-VAULT-01" = 9000
    "METIER-GIT-01"   = 9000
    "IA-UI-01"        = 9000
    "IA-OLLAMA-01"    = 9000
    "DATA-SGBD-01"    = 9000
    "DATA-PBS-01"     = 9001
  }
}

# --- Portabilité vers un autre serveur (mode « fresh ») : ajout du 22/12/2026 -----------------------
variable "stockages" {
  description = "Correspondance stockage d'origine → stockage du serveur cible, ex. { \"nvme-data\" = \"local-lvm\" }. Vide = mêmes noms."
  type        = map(string)
  default     = {}
}

variable "ponts" {
  description = "Correspondance pont réseau d'origine → pont du serveur cible, ex. { vmbr1 = \"vmbr0\" }. Vide = mêmes noms."
  type        = map(string)
  default     = {}
}

variable "proxmox_ssh_address" {
  description = "Adresse SSH de l'hôte Proxmox (envoi des cloud-init en reconstruction). deploy.sh la déduit de PROXMOX_VE_ENDPOINT."
  type        = string
}

variable "cloudinit_passwd_hashes" {
  description = "Hash SHA-512 du mot de passe console d'epitadmin, par fichier cloud-init (vault_cloudinit_passwd_hashes du coffre)."
  type        = map(string)
  sensitive   = true
  default     = {}
}
