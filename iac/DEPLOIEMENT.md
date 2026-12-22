# Déployer l'infrastructure EpitaCorp avec l'IaC (pas à pas)

Ce guide se suit dans l'ordre, commande par commande. `README.md` explique **ce que contient** le dossier `iac/`. Ce fichier-ci explique **comment s'en servir**.

Il existe trois situations, de la plus courante à la plus grave :

| Situation | Aller à |
|---|---|
| Installer les outils et vérifier que le code correspond à l'infrastructure | Partie A |
| Une ou quelques VM ont été supprimées ou cassées | Partie B |
| Tout est perdu (Proxmox réinstallé, toutes les VM supprimées) | Partie C |

Les mots de passe ne sont **jamais** écrits ici. Ils sont dans `IDENTIFIANTS.md` et `.env`, à la racine du projet (accès restreint), et ce guide donne le nom de la variable à utiliser.

---

## Partie A — Préparation (une seule fois)

### A1. Sur le PC d'administration

Il faut un PC Linux connecté au VPN d'administration (Tailscale) et qui joint l'hôte Proxmox `<hôte Proxmox>`.

```bash
# 1. Terraform (https://developer.hashicorp.com/terraform/install)
terraform -version                       # doit afficher 1.7 ou plus

# 2. Ansible et le module Windows
python3 -m venv ~/ansible-venv && . ~/ansible-venv/bin/activate
pip install ansible-core pywinrm
cd iac/ansible && ansible-galaxy collection install -r requirements.yml

# 3. Mot de passe du coffre Ansible (variable ANSIBLE_VAULT_PASSWORD du fichier .env)
printf '%s' 'LE_MOT_DE_PASSE' > ~/.epitacorp-vault-pass && chmod 600 ~/.epitacorp-vault-pass
```

### A2. Brancher Terraform sur Proxmox

```bash
cd iac/terraform
export PROXMOX_VE_ENDPOINT=https://<hôte Proxmox>:8006/
export PROXMOX_VE_USERNAME=root@pam
export PROXMOX_VE_PASSWORD='...'         # variable EPITACORP_PROXMOX_SSH_PASSWD du .env
export PROXMOX_VE_SSH_PASSWORD="$PROXMOX_VE_PASSWORD"   # envoi des cloud-init lors d'une reconstruction
terraform init                           # télécharge le fournisseur Proxmox (bpg/proxmox)
terraform plan                           # LECTURE SEULE
```

**Résultat attendu** : `27 to import, 0 to add, 0 to change, 0 to destroy`. Le code décrit alors exactement l'infrastructure réelle.

- **« to change »** : quelqu'un a modifié une VM dans l'interface Proxmox. Mettre le code à jour (voir A4) avant toute autre action.
- **« to destroy »** : **ne pas continuer**, et chercher pourquoi.

Une fois le plan propre, `terraform apply` enregistre l'état (fichier `terraform.tfstate`). Cette commande **ne modifie aucune VM** : elle rattache seulement les VM existantes au code. Gardez une copie de `terraform.tfstate` en lieu sûr : il contient des informations sensibles.

### A3. Faire du bastion le contrôleur Ansible

Les serveurs Linux n'acceptent SSH que depuis DMZ-BASTION-01 (10.0.10.11). C'est donc lui qui lance Ansible.

```bash
cd iac/ansible
ansible-playbook playbooks/00_amorcage_bastion.yml -k    # -k : mot de passe root de l'hôte Proxmox
```

Ce playbook passe par l'agent invité des VM, sans SSH. Il :

1. installe Ansible sur le bastion ;
2. crée une clé SSH dédiée ;
3. autorise cette clé sur les 18 autres serveurs, uniquement depuis 10.0.10.11 ;
4. copie le dossier `iac/ansible` dans `~epitacorp/iac/ansible` sur le bastion.

Ensuite, sur le bastion (via Guacamole) :

```bash
# même fichier qu'en A1, à recréer sur le bastion
printf '%s' 'LE_MOT_DE_PASSE' > ~/.epitacorp-vault-pass && chmod 600 ~/.epitacorp-vault-pass
cd ~/iac/ansible
ansible linux -m ping                                   # chaque serveur doit répondre « pong »
ansible-playbook playbooks/site.yml --check --diff      # montre les écarts, NE MODIFIE RIEN
```

Peu ou pas d'écarts est le résultat attendu : les fichiers ont été relevés sur les serveurs eux-mêmes.

### A4. Garder le code à jour

Après **chaque** modification faite à la main sur Proxmox ou sur un serveur :

```bash
# VM modifiée dans Proxmox → régénérer la description Terraform
ssh root@<hôte Proxmox> 'for v in $(qm list | awk "NR>1{print \$1}"); do echo "##### $v"; qm config $v; done' > /tmp/qmconf.txt
python3 iac/tools/qmconf_vers_terraform.py /tmp/qmconf.txt > iac/terraform/vms.tf
cd iac/terraform && terraform plan                        # doit revenir à « 0 to change »

# Fichier de configuration modifié sur un serveur → le relever à nouveau
python3 iac/tools/capturer_configs.py iac/ansible/host_files
```

---

## Partie B — Une VM a été supprimée ou est cassée

### B1. La sauvegarde PBS existe : la restaurer (le plus rapide)

1. Dans Proxmox, aller dans Datacenter, puis **pve**, puis **pbs-data**, puis **Backups**.
2. Choisir la dernière sauvegarde de la VM, puis cliquer sur **Restore**.
   - Garder le même numéro de VM.
   - Cocher « Start after restore ».
3. Si la VM existe encore mais est cassée, retirer d'abord sa protection : `qm set <VMID> --protection 0`. Restaurer, puis la remettre : `qm set <VMID> --protection 1`.
4. Vérifier que la VM est d'accord avec le code :
   ```bash
   cd iac/terraform && terraform plan      # 0 to change
   ```

La VM revient **avec ses données**, dans l'état de la nuit précédente (sauvegarde de 01:30).

### B2. Pas de sauvegarde : reconstruire avec Terraform et Ansible

```bash
# 1. Recréer la VM à l'identique (même numéro, même MAC, même VLAN, même cloud-init)
cd iac/terraform
terraform plan  -var reconstruction=true      # doit annoncer « 1 to add » pour la VM perdue, rien d'autre
# Un clone hérite de la protection du modèle : la lever le temps du clonage, sinon
# « can't remove drive 'ide2' - protection mode enabled » (constaté au test du 11/12/2026)
ssh root@<hôte Proxmox> 'qm set 9000 --protection 0; qm set 9001 --protection 0'
terraform apply -var reconstruction=true
ssh root@<hôte Proxmox> 'qm set 9000 --protection 1; qm set 9001 --protection 1'
```

Les serveurs cloud-init sont clonés depuis le modèle 9000 (Ubuntu 24.04) ou 9001 (Debian 12), et démarrent avec leur adresse IP. Les VM installées depuis un ISO (Windows, OPNsense, TrueNAS) sont recréées **vides** : voir la partie C.

```bash
# 2. Reconfigurer la VM (depuis le bastion)
cd ~/iac/ansible
ssh-keyscan 10.0.x.y >> ~/.ssh/known_hosts    # la VM recréée a une nouvelle empreinte SSH
ansible-playbook playbooks/site.yml --limit NOM-DE-LA-VM
```

Ansible installe les paquets, remet les 622 fichiers de configuration et les liens symboliques à l'identique, puis démarre les services et les conteneurs.

> **Avant le playbook, restaurer les certificats TLS** du serveur (`/etc/nginx/ssl/` ou `/etc/ssl/epitacorp/`, voir `ssl_certificate` dans sa configuration nginx) depuis PBS, ou en émettre de nouveaux avec step-ca. Ils ne sont volontairement pas dans le code. Sans eux, nginx refuse de se recharger et le playbook s'arrête.

- Une VM recréée par Terraform n'a pas encore la clé du bastion. Il faut d'abord relancer `00_amorcage_bastion.yml` depuis le PC (A3).
- **3. Étapes manuelles** : Ansible les affiche à la fin, sous `étape manuelle`. C'est le cas par exemple de la jonction au domaine ou de l'inscription NetBird.
- **4. Données** (base, mails, fichiers) : à restaurer depuis une sauvegarde de fichiers, ou à repartir de zéro.

---

## Partie C — Tout est perdu

Il faut respecter cet ordre : chaque étape dépend de la précédente.

| Étape | Quoi | Comment | Vérification |
|---|---|---|---|
| 1 | Hôte Proxmox | Réinstaller Proxmox VE 9. Recréer les ponts `vmbr0` (Internet) et `vmbr1` (VLAN 10 à 99), les stockages `local-lvm` et `nvme-iso`, et les modèles 9000 et 9001 | `qm list` |
| 2 | Pare-feu OPNsense (100) | `terraform apply -target='proxmox_virtual_environment_vm.vm["GW-OPNSENSE-01"]'`, installer OPNsense depuis l'ISO, puis Système → Configuration → Sauvegardes → **Restaurer** avec le plus récent `ansible/files/opnsense/config-*.xml` (aujourd'hui `config-20261211-mfa.xml` ; déchiffrer avant : `ansible-vault decrypt --output config.xml …`). Ensuite, connexion `root` = mot de passe suivi du code TOTP | les VLAN se joignent |
| 3 | Sauvegardes (DATA-PBS-01, 411) | Si le disque des sauvegardes a survécu : recréer la VM, rattacher le disque, `ansible-playbook site.yml --limit DATA-PBS-01`, puis redéclarer `pbs-data` dans Proxmox | les anciennes sauvegardes réapparaissent |
| 4 | Si les sauvegardes existent | **Tout restaurer depuis PBS** (partie B1), en commençant par CORE-AD-02, CORE-AD-01, CORE-PKI-01 et DATA-SGBD-01 | — |
| 5 | Sinon, toutes les VM | `terraform apply -var reconstruction=true` | `terraform plan` = 0 |
| 6 | Active Directory | Installer Windows Server sur CORE-AD-02 et CORE-AD-01, activer WinRM, puis `ansible-playbook playbooks/windows_ad.yml -e @secrets_ad.yml` (voir README §4) | connexion d'un compte AD |
| 7 | Certificats (CORE-PKI-01) | `site.yml --limit CORE-PKI-01`. Sans les clés privées de la CA, il faut créer une **nouvelle** CA et redistribuer sa racine (`/usr/local/share/ca-certificates/epitacorp-root-ca.crt` dans `host_files`) | `step ca health` |
| 8 | Tous les Linux | `00_amorcage_bastion.yml` puis `site.yml` | `ansible linux -m ping`, puis Uptime Kuma tout vert |
| 9 | Étapes manuelles | Liste affichée par Ansible et tableau du README §5 | — |

> **Pourquoi l'ordre compte** : sans OPNsense, aucun réseau ; sans AD, aucun compte ni DNS ; sans PKI, aucun certificat HTTPS ; et les autres services dépendent des trois.

---

## Contrôles après un déploiement

```bash
cd iac/terraform && terraform plan                       # 0 to add, 0 to change, 0 to destroy
ssh root@<hôte Proxmox> 'qm list; for v in $(qm list | awk "NR>1{print \$1}"); do qm config $v | grep -q "protection: 1" || echo "VM $v NON protégée"; done'
# depuis le bastion :
ansible linux -m ping
ansible-playbook playbooks/site.yml --check --diff       # aucun écart
```

Enfin, ouvrir **status.epitacorp.local** (Uptime Kuma) : toutes les sondes doivent être vertes.

## En cas de problème

| Message | Cause | Solution |
|---|---|---|
| `can't remove VM … protection mode enabled` | Protection contre la suppression (voulue) | `qm set <VMID> --protection 0` seulement si la suppression est vraiment voulue |
| `Request cancelled` pendant `terraform plan` | L'agent invité d'une VM ne répond pas (ex. CORE-ADMIN-01) | Démarrer l'agent dans la VM, ou exclure la VM avec `-target` |
| `UNREACHABLE` dans Ansible | Ansible lancé ailleurs que sur le bastion, ou clé du bastion absente | Lancer depuis 10.0.10.11 ; relancer `00_amorcage_bastion.yml` |
| `Host key verification failed` | VM recréée = nouvelle empreinte SSH | `ssh-keygen -R <IP>` puis `ssh-keyscan <IP> >> ~/.ssh/known_hosts` |
| `can't remove drive 'ide2' - protection mode enabled` | Le clone a hérité de la protection du modèle 9000/9001 | Lever la protection des modèles le temps du `terraform apply` (B2) |
| `unable to authenticate user "root" over SSH to "192.168.10.2:22"` | Ancienne version de `provider.tf` ou `PROXMOX_VE_SSH_PASSWORD` absent | Vérifier `node { address = "<hôte Proxmox>" }` et exporter la variable |
| `cannot load certificate "/etc/nginx/ssl/…"` | Certificats TLS pas encore restaurés | Les restaurer (PBS ou step-ca), puis relancer le playbook |
| `Decryption failed` | Mauvais mot de passe du coffre | Vérifier `~/.epitacorp-vault-pass` (variable `ANSIBLE_VAULT_PASSWORD`) |
