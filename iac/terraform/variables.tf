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
  default     = []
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

# --- Portabilité vers un autre serveur ------------------------------------------------------------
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

# --- Déploiement vierge -------------------------------------------------------------------------
variable "vierge" {
  description = "true = serveur neuf : modèles construits par Terraform, aucune VM existante importée, lecteurs CD vides, serveurs Linux tous clonés."
  type        = bool
  default     = false
}

variable "construire_modeles" {
  description = "Reconstruire seulement les modèles 9000/9001 (ex. modèles perdus en mode restore)."
  type        = bool
  default     = false
}

variable "stockage_images" {
  description = "Stockage « iso » de l'hôte où Terraform télécharge les images cloud."
  type        = string
  default     = "local"
}

variable "linux_sans_cloudinit" {
  description = "Serveurs Linux installés à l'origine depuis un ISO : adresse donnée au clone en déploiement vierge."
  type        = map(object({ ip = string, passerelle = string }))
  default = {
    "DMZ-PROXY-01"   = { ip = "10.0.10.10/24", passerelle = "10.0.10.1" }
    "DMZ-BASTION-01" = { ip = "10.0.10.11/24", passerelle = "10.0.10.1" }
    "CORE-MON-01"    = { ip = "10.0.20.13/24", passerelle = "10.0.20.1" }
    "METIER-MAIL-01" = { ip = "10.0.30.10/24", passerelle = "10.0.30.1" }
    "DATA-SIEM-01"   = { ip = "10.0.40.12/24", passerelle = "10.0.40.1" }
    "USERS-LNX-01"   = { ip = "10.0.50.11/24", passerelle = "10.0.50.1" }
  }
}
