# EpitaCorp 2 — Infrastructure as Code (Terraform + Ansible)

Ce dossier décrit **toute l'infrastructure sous forme de code**. En cas de sinistre, il permet de la reconstruire, par exemple si des VM sont supprimées comme lors de la phase 1.

| Couche | Outil | Ce qui est décrit | Où |
|---|---|---|---|
| Les machines | Terraform | Les 28 VM et modèles (DMZ-MANAGEMENT 112, supprimée le 11/12, remplacée par METIER-GIT-01 317) (CPU, RAM, disques, cartes réseau, VLAN, adresses MAC, ordre de démarrage, cloud-init) | `terraform/` |
| Le contenu des serveurs Linux | Ansible | Socle commun, paquets, services et **622 fichiers de configuration relevés à l'identique** sur les 19 serveurs | `ansible/` |
| L'annuaire Active Directory | Ansible | OU, 58 groupes, 53 comptes (sans mot de passe), 40 enregistrements DNS, 13 GPO et leurs liens, politique de mots de passe, LAPS | `ansible/playbooks/windows_ad.yml` |
| Les données | Proxmox Backup Server | Bases de données, boîtes mail, fichiers, coffres, clés privées : tout ce qui ne doit **pas** être dans du code | Sauvegarde quotidienne de 01:30 |

> **Principe** : Terraform recrée les VM, Ansible recrée les configurations, et les **données** viennent des sauvegardes. Aucun secret n'est en clair ici : les 22 fichiers sensibles sont chiffrés avec `ansible-vault`.

## Ce qui a été vérifié (10/12/2026)

- **Terraform** : `terraform plan` sur l'infrastructure réelle donne `0 to add, 0 to change, 0 to destroy` pour 27 VM sur 28. Le code décrit donc exactement ce qui tourne. CORE-ADMIN-01 n'a pas pu être vérifiée parce que son agent invité ne répond pas.
- **Ansible** : `--syntax-check` passe sur les 3 playbooks, et l'inventaire et les variables se chargent, fichiers chiffrés compris.
- **Pas encore testé** : le playbook Active Directory. L'exécution réelle Terraform + Ansible a été validée le 11/12 sur une VM jetable (section suivante).

## Mise à jour du 11/12/2026 (bascule AD + MFA)

Fichiers relevés à nouveau sur les serveurs et mis à jour ici :

| Serveur | Fichier | Changement |
|---|---|---|
| DMZ-BASTION-01 | `guacamole/ldap.env` 🔒, `guacamole/docker-compose.yml` 🔒, **`guacamole/guacamole-home/ldap-servers.yml`** (nouveau) | TOTP Guacamole, délai réseau LDAP 3 s, 2 contrôleurs de domaine |
| CORE-MON-01 | **`/etc/ldap/ldap.conf`** (nouveau) | `NETWORK_TIMEOUT 3` : Zabbix abandonne un DC éteint en 3 s |
| METIER-MAIL-01 | `dovecot-ldap.conf.ext` 🔒, **`/etc/postfix/ldap-lists.cf`** 🔒, **`ldap-mailbox.cf`** 🔒 (nouveaux, oubliés jusqu'ici) | 2 contrôleurs de domaine |
| DATA-PBS-01 | `/etc/proxmox-backup/domains.cfg` | `server2 core-ad-01` |
| IA-UI-01 | `open-webui/.env` 🔒 | `ENABLE_MFA`, `MFA_ALLOW_OAUTH_BYPASS` |
| OPNsense | `ansible/files/opnsense/config-20261211-mfa.xml` 🔒 | Serveur d'authentification « TOTP EpitaCorp » sur l'interface web |

🔒 = chiffré avec `ansible-vault`. L'outil `tools/capturer_configs.py` relève désormais aussi les 4 nouveaux chemins.

**Ce qui n'est pas dans ce code** (stocké dans les bases de données, donc restauré par les sauvegardes PBS) : le TOTP obligatoire et la politique OTP du royaume Keycloak, le MFA et l'adresse des 2 DC dans Zabbix, les secrets TOTP de Guacamole, le TOTP de `root@pam` sur PBS. Les clés TOTP des comptes partagés sont dans `IDENTIFIANTS.md` et `.env` (variables `TOTP_*_SECRET`).

**Tâches de sauvegarde Proxmox** (`/etc/pve/jobs.cfg`, non décrites par Terraform) : `epitacorp-quotidien` tous les jours à 01:30 vers PBS (toutes les VM sauf 214, dont le NAS 414 depuis le 10/12) ; `epitacorp-admin-local` le dimanche à 01:00, VM 214 sur le stockage `local`, 1 copie gardée. À recréer à la main dans Datacenter → Backup après une réinstallation de l'hôte.

## Nouvelle marque EpitaCorp (11/12/2026)

| Serveur | Fichiers | Changement |
|---|---|---|
| METIER-WEB-01 | `/var/www/intranet/` : `index.html`, `logo.svg`, `logo-negatif.svg`, `favicon.svg`, `favicon-32.png`, `apple-touch-icon.png`, **`polices/`** (nouveau) | Intranet à la charte EpitaCorp (mêmes liens qu'avant, forge Git comprise) |
| CORE-IAM-01 | **`/opt/keycloak/themes/epitacorp/`** (nouveau), `docker-compose.yml` (volume du thème) | Thème de la page de connexion |

Le choix du thème (`loginTheme = epitacorp`) et le nom affiché du royaume (`EpitaCorp`) sont stockés dans la base Keycloak : ils reviennent avec la sauvegarde PBS. Après une reconstruction sans sauvegarde, les remettre avec `kcadm.sh update realms/epitacorp -s loginTheme=epitacorp -s 'displayName=EpitaCorp'`. Les fichiers sources de la marque sont dans `branding/`, à la racine du projet.

## Test réel sur une VM jetable (11/12/2026)

Pour vérifier que le code reconstruit vraiment un serveur, une VM de test **TEST-IAC-01** (VMID 9990, 10.0.30.250, VLAN 30) a été créée par Terraform à partir de la description de METIER-WEB-01 (clone du modèle 9000, cloud-init). Ansible lui a ensuite appliqué la configuration de l'intranet depuis le PC d'administration. La VM a été détruite après le test avec `terraform destroy`, et son inscription au SIEM Wazuh a été retirée.

**Résultat** : l'intranet est servi en HTTPS à l'identique (page « Intranet EpitaCorp », redirection HTTP → HTTPS, mêmes règles de pare-feu). L'agent Zabbix et l'agent Wazuh tournent, et l'agent Wazuh est connecté au SIEM. Deux passages successifs ne changent plus rien (idempotence), à part l'agent GLPI, dont la configuration avait été volontairement exclue du test.

Le test a révélé **10 défauts**, tous corrigés dans le code :

| # | Défaut | Correction |
|---|---|---|
| 1 | Terraform envoyait les cloud-init à l'adresse locale de l'hôte (192.168.10.2), injoignable depuis le PC | `provider.tf` : `node { address = "<hôte Proxmox>" }` + variable `PROXMOX_VE_SSH_PASSWORD` |
| 2 | Un clone hérite de la protection du modèle 9000/9001 : Proxmox refuse alors de poser le lecteur cloud-init | Procédure : retirer la protection du modèle le temps de la reconstruction (DEPLOIEMENT B2) |
| 3 | Ansible ne trouvait pas `host_vars`/`group_vars` (placés à côté de `inventory/`) | Liens `inventory/host_vars` et `inventory/group_vars` |
| 4 | Dépôts Zabbix/Wazuh ajoutés mais cache apt pas rafraîchi (1 h) | Rafraîchissement immédiat si un dépôt vient d'être copié |
| 5 | Dépôt Wazuh volontairement commenté sur les serveurs (blocage des mises à jour) : agent introuvable | Dépôt temporaire le temps de l'installation, agent **épinglé** sur la version du SIEM (`wazuh_version: 4.14.11-1`) |
| 6 | `glpi-agent` n'existe dans aucun dépôt | Paquet officiel 1.21 rangé dans `ansible/files/paquets/` (SHA-256 `a17c94e6…`) |
| 7 | Agents démarrés avant la copie de leur configuration (Wazuh refuse `MANAGER_IP`) | Agents seulement activés par le socle, démarrés en fin de playbook |
| 8 | Dossiers absents sur un serveur neuf (ex. `/var/www/intranet`) | Création des dossiers parents avant la copie |
| 9 | Liens symboliques jamais relevés : sites nginx non activés (`sites-enabled`) | `capturer_configs.py --liens` → `host_vars/<VM>/liens.yml` (18 serveurs sur 19, USERS-LNX-01 à relever quand son agent répondra) ; recréation des liens et retrait du site `default` |
| 10 | Un passage interrompu ne relançait plus les rechargements | nginx vérifié (`nginx -t`) puis rechargé à chaque passage |

Corrigé aussi : 8 règles `ufw` mal formées dans les cloud-init de METIER-WEB-01, METIER-SMB-01 et DATA-SGBD-01 (port collé à l'adresse), et `vms.tf` régénéré (retrait de 112, ajout de 317 et de son cloud-init).

**Ce que le test confirme** : les **certificats TLS** ne sont pas dans le code (choix voulu). Sans eux, nginx refuse de démarrer. Avant le playbook, il faut les restaurer depuis PBS, ou en émettre de nouveaux avec step-ca (CORE-PKI-01).

**`terraform plan` sur l'infrastructure réelle** (11/12) : 27 VM importées sans aucun changement. L'erreur « Cannot import non-existent remote object » venait de DMZ-MANAGEMENT (112), supprimée la veille ; elle est corrigée par la régénération de `vms.tf`.

## Protection déjà en place

- **Protection contre la suppression** sur les 30 VM. Proxmox refuse de supprimer une VM protégée, même pour un administrateur, tant que la protection n'est pas retirée. Terraform la conserve avec `protection = true`.
- **Compte professeur limité** : `samuel.marrazzo@pve`, rôle PVEAuditor, en lecture seule (voir `IDENTIFIANTS.md`).

## Prérequis

- **PC d'administration** : Terraform ≥ 1.7 et un accès Tailscale à l'hôte Proxmox (`<hôte Proxmox>`).
- **Contrôleur Ansible** : DMZ-BASTION-01 (10.0.10.11). Les serveurs n'acceptent SSH que depuis lui.
- **Mot de passe du coffre Ansible** : la variable `ANSIBLE_VAULT_PASSWORD` du fichier `.env`. À mettre dans `~/.epitacorp-vault-pass` (droits 600) sur la machine qui lance Ansible.
- **Collections Ansible** : `ansible-galaxy collection install -r ansible/requirements.yml`.

## 1. Terraform : les VM

```bash
cd terraform
export PROXMOX_VE_ENDPOINT=https://<hôte Proxmox>:8006/ PROXMOX_VE_USERNAME=root@pam
export PROXMOX_VE_PASSWORD=...        # mot de passe root de l'hôte (.env)
terraform init
terraform plan                        # lecture seule : doit afficher « 0 to change »
```

- **Première utilisation** : `imports.tf` rattache les VM existantes au code sans les modifier. `terraform apply` enregistre alors l'état, sans rien changer aux VM.
- **Reconstruire après une suppression** : `terraform apply -var reconstruction=true`.
  - Les VM manquantes sont recréées avec la même configuration (même MAC, même VLAN, même numéro).
  - Les serveurs cloud-init sont clonés depuis les modèles 9000 (Ubuntu 24.04) et 9001 (Debian 12), avec leurs snippets cloud-init (`terraform/cloud-init/`).
  - Les VM installées depuis un ISO (Windows, OPNsense, TrueNAS) sont recréées vides. Il faut les **restaurer depuis PBS** (étape 3) ou les réinstaller.
- **Régénérer `vms.tf`** après un changement fait dans l'interface Proxmox :
  ```bash
  ssh root@<hôte Proxmox> 'for v in $(qm list | awk "NR>1{print \$1}"); do echo "##### $v"; qm config $v; done' > qmconf.txt
  python3 tools/qmconf_vers_terraform.py qmconf.txt > terraform/vms.tf && terraform plan
  ```

## 2. Ansible : les configurations Linux

**Amorçage, une seule fois depuis le PC.** Le playbook installe Ansible sur le bastion, crée sa clé SSH, autorise cette clé sur les 18 autres serveurs (uniquement depuis 10.0.10.11) et copie ce dossier sur le bastion :

```bash
cd ansible && ansible-playbook playbooks/00_amorcage_bastion.yml -k
```

**Ensuite, depuis le bastion** (`~epitacorp/iac/ansible`) :

```bash
ansible-playbook playbooks/site.yml --check --diff         # montre les écarts, ne modifie rien
ansible-playbook playbooks/site.yml --limit METIER-VAULT-01 # applique sur un serveur
```

Pour chaque serveur, `site.yml` applique dans l'ordre :

1. **socle** : miroir apt, dépôts (Zabbix, Wazuh, NetBird, Odoo, Proxmox) avec leurs clés publiques, certificat racine EpitaCorp, agents (Zabbix, Wazuh, GLPI, invité), chrony, fail2ban, ufw.
2. **service** : les services listés pour ce serveur dans `inventory/hosts.yml`, décrits dans `group_vars/all/services.yml`. Ce sont les paquets et les installations particulières (step-ca, Ollama et ses modèles, Wazuh…). Les étapes restées manuelles sont affichées.
3. **fichiers_hote** : les fichiers de configuration relevés sur la VM (`host_files/<VM>/`), avec leur propriétaire et leurs droits réels (`host_vars/<VM>/fichiers.yml`). Seuls les services dont un fichier a changé sont rechargés.
4. **docker_compose** : démarrage des projets Docker (Guacamole, Keycloak, Matrix, Vaultwarden, LLM).

**Mettre à jour les fichiers relevés** après une modification faite à la main sur un serveur :

```bash
python3 tools/capturer_configs.py ansible/host_files        # relève à nouveau les fichiers
python3 tools/capturer_configs.py --droits /tmp/droits       # propriétaires et droits
python3 tools/generer_host_vars.py /tmp/droits
```

Il faut ensuite chiffrer de nouveau les fichiers sensibles avec `ansible-vault encrypt`. Ils sont listés avec `secret: true` dans `host_vars/*/fichiers.yml`.

## 3. Les données : restauration depuis PBS

Le code ne contient **aucune donnée** : bases, mails, fichiers partagés, coffres, historique de supervision. Il ne contient pas non plus de **clé privée** : CA step-ca, clé de signature Synapse, certificats TLS, clé OAuth GLPI. Tout cela vient des sauvegardes :

- **Restaurer une VM entière** : Proxmox, puis Stockage `pbs-data`, puis la sauvegarde voulue, puis « Restaurer ». C'est le plus rapide quand la sauvegarde existe.
- **Restaurer seulement des fichiers** dans une VM recréée par Terraform et Ansible : « File Restore » sur la sauvegarde.

**Ordre recommandé** après un sinistre :

1. **OPNsense** (le réseau).
2. **CORE-AD-02 / CORE-AD-01** (annuaire et DNS).
3. **CORE-PKI-01** (certificats).
4. **DATA-SGBD-01**.
5. **Les autres serveurs**.

> ⚠️ **Limite connue** : le datastore PBS est un disque de la VM DATA-PBS-01, sur le même disque physique que Proxmox. Si DATA-PBS-01 est supprimée **avec ses disques**, les sauvegardes disparaissent aussi. La protection contre la suppression empêche ce scénario, mais une **copie hors site** reste recommandée (prévue plus tard).

## 4. Windows et Active Directory

```bash
ansible-playbook playbooks/windows_ad.yml -e @secrets_ad.yml --ask-vault-pass
```

- `secrets_ad.yml` est un fichier chiffré à créer avec `ansible-vault create`. Il contient `vault_mdp_dsrm`, `vault_mdp_admin_domaine` et `vault_mdp_initial`.
- Le playbook recrée le domaine à partir de `files/ad/annuaire.json` et `files/ad/gpo-sauvegarde.zip` (exportés le 10/12/2026).
- Les comptes recréés reçoivent un **mot de passe initial** à changer à la première connexion : les vrais mots de passe ne sont jamais exportés.
- **Si au moins un DC survit**, ne pas lancer ce playbook : il suffit de recréer l'autre DC. La réplication AD recopie tout.

## 5. À faire à la main (non automatisable ici)

| Élément | Pourquoi | Comment |
|---|---|---|
| OPNsense | Pas d'agent invité, configuration dans un seul fichier | Interface web : Système → Configuration → Sauvegardes → Télécharger. Chiffrer le fichier avec `ansible-vault encrypt`, puis le ranger dans `ansible/files/opnsense/`. Restauration : même page, « Restaurer ». Depuis le 11/12, la connexion `root` demande le **mot de passe suivi du code TOTP** dans le même champ. |
| TrueNAS (DATA-NAS-01) | Configuration propre à l'appliance | System → General → Save Config. Chiffrer le fichier de la même façon. |
| NetBird (routeur DMZ-VPN-01) | Clé d'inscription à usage unique | Console NetBird : créer une clé, puis `netbird up --setup-key …` |
| Jonction au domaine des Linux (SMB, poste Linux) | Demande un compte administrateur AD | `realm join -U adm-<nom> epitacorp.local` |
| Royaume Keycloak | Contient les secrets des clients SSO | Export JSON du royaume, ou restauration de la VM |

## Arborescence

```
iac/
├── terraform/          VM (vms.tf généré), modèles, cloud-init, imports
├── ansible/
│   ├── inventory/      serveurs, adresses, comptes SSH, services
│   ├── group_vars/all/ socle, catalogue des services, actions après modification
│   ├── host_vars/<VM>/ fichiers de configuration de chaque VM (droits réels)
│   ├── host_files/<VM>/ contenu de ces fichiers (secrets chiffrés)
│   ├── roles/          socle, service, fichiers_hote, docker_compose
│   ├── files/ad/       export Active Directory + sauvegarde des GPO
│   └── playbooks/      00_amorcage_bastion, site, windows_ad
└── tools/              scripts de relevé (Proxmox vers Terraform, VM vers Ansible)
```
