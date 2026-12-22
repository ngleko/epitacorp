# Infrastructure as Code — EpitaCorp

Terraform crée les machines virtuelles sur Proxmox. Ansible installe et configure les serveurs. Un seul script, `deploy.sh`, enchaîne les deux selon deux modes :

| Mode | Quand l'utiliser | Secrets | Données |
|---|---|---|---|
| **`restore`** | Une VM, une zone ou toute l'architecture est perdue : la reconstruire **à l'identique** | Coffre actuel (dépôt privé `epitacorp-secrets`) | Dernière sauvegarde Proxmox Backup Server de chaque VM |
| **`fresh`** | Déployer EpitaCorp **sur un serveur neuf**, sans rien de l'ancien serveur ni de ses sauvegardes | Coffre **neuf**, généré par `generate-secrets` | Annuaire recréé depuis l'organigramme, royaume SSO importé |

## Sommaire

- [Prérequis](#prérequis)
- [Démarrage rapide](#démarrage-rapide)
- [Référence des commandes](#référence-des-commandes)
- [Ce que fait chaque mode](#ce-que-fait-chaque-mode)
- [Secrets](#secrets)
- [Ce qui reste manuel](#ce-qui-reste-manuel)
- [Maintenir le code à jour](#maintenir-le-code-à-jour)
- [Organisation du dossier](#organisation-du-dossier)

## Prérequis

| Élément | Détail |
|---|---|
| Hôte | Proxmox VE 8.4 ou 9, accès root (API sur le port 8006 et SSH) |
| Réseau de l'hôte | Un pont VLAN-aware (`vmbr1` par défaut) pour les zones internes, un stockage pour les disques (`nvme-data` par défaut), le stockage `local` avec les contenus « ISO » et « Snippets » |
| Poste qui lance le déploiement | Terraform ≥ 1.7, Ansible ≥ 2.16, Python 3, OpenSSL, et les collections : `ansible-galaxy collection install -r ansible/requirements.yml` |
| Secrets | Le dossier du coffre (`epitacorp-secrets` ou celui créé par `generate-secrets`) et son mot de passe dans `~/.epitacorp-vault-pass` (droits 600) |

Les noms de stockage et de pont du nouveau serveur peuvent différer : ils se font correspondre dans `terraform/terraform.tfvars` :

```hcl
stockages = { "nvme-data" = "local-lvm" }   # stockage d'origine → stockage du serveur cible
ponts     = { vmbr1 = "vmbr0" }              # pont d'origine → pont du serveur cible
```

## Démarrage rapide

```bash
cd iac
export PROXMOX_VE_ENDPOINT=https://<hôte-proxmox>:8006/
```

**Reconstruire ce qui a été perdu**

```bash
./deploy.sh --mode restore --scope all --check          # simulation : montre ce qui serait fait
./deploy.sh --mode restore --scope vm:METIER-GLPI-01    # une seule VM
./deploy.sh --mode restore --scope zone:metier          # une zone
./deploy.sh --mode restore --scope all                  # toute l'architecture
```

**Déployer EpitaCorp sur un serveur neuf**

```bash
./deploy.sh generate-secrets --output ../epitacorp-secrets-neuf
ansible-vault edit ../epitacorp-secrets-neuf/ansible/vault.yml   # saisir les valeurs de A_FOURNIR.txt
./deploy.sh --mode fresh --scope all --secrets ../epitacorp-secrets-neuf
```

Ensuite, faire les [étapes manuelles](#ce-qui-reste-manuel), puis relancer la même commande : elle est idempotente et termine ce qui attendait.

## Référence des commandes

### `deploy.sh`

```
./deploy.sh --mode <restore|fresh> --scope <périmètre> [options]
./deploy.sh generate-secrets --output <dossier> [--vault-password-file <fichier>] [--force]
```

| Option | Valeur | Effet |
|---|---|---|
| `--mode` | `restore` | Reconstruction à l'identique : secrets actuels, VM restaurées depuis PBS |
| | `fresh` | Entreprise neuve : modèles construits par Terraform, secrets neufs, annuaire et SSO créés |
| `--scope` | `all` | Toute l'architecture |
| | `zone:<nom>` | Une zone : `dmz`, `core`, `metier`, `ia`, `data`, `users`, `windows` |
| | `vm:<NOM>` | Une VM, par son nom d'inventaire (ex. `vm:CORE-IAM-01`) |
| `--secrets` | `<dossier>` | Dossier du coffre, qui contient `ansible/vault.yml` (défaut : `../epitacorp-secrets`) |
| `--check` | | Simulation : `terraform plan` et `ansible-playbook --check --diff`, rien n'est modifié |
| `--skip-terraform` | | Configuration seulement, les VM ne sont pas touchées |
| `--yes` | | Pas de demande de confirmation |

| Variable d'environnement | Rôle |
|---|---|
| `PROXMOX_VE_ENDPOINT` | Adresse de l'API Proxmox, ex. `https://192.0.2.10:8006/` (obligatoire, sauf avec `--skip-terraform`) |
| `PROXMOX_VE_PASSWORD` | Mot de passe root de l'hôte. Par défaut : `vault_proxmox_root_password` du coffre |
| `PROXMOX_SSH` | Cible SSH de l'hôte (alias de `~/.ssh/config` accepté). Par défaut : `root@<hôte de l'endpoint>` |
| `ANSIBLE_VAULT_PASSWORD_FILE` | Fichier du mot de passe du coffre (défaut : `~/.epitacorp-vault-pass`) |

### `generate-secrets`

Crée, dans le dossier indiqué (refusé s'il est dans ce dépôt) :

| Fichier | Contenu |
|---|---|
| `ansible/vault.yml` | Le coffre chiffré : toutes les variables de [`ansible/vault.example.yml`](ansible/vault.example.yml), avec des valeurs neuves |
| `remise/<identifiant>.txt` | Une fiche par employé : identifiant, mot de passe initial **unique**, marche à suivre pour la première connexion |
| `remise/index.csv` | La liste des fiches, sans les mots de passe |
| `A_FOURNIR.txt` | Les valeurs qui ne s'inventent pas (mot de passe root du nouvel hôte, jeton NetBird…) |

## Ce que fait chaque mode

### `restore`

1. Pour chaque VM du périmètre **absente** de l'hôte, `deploy.sh` restaure sa dernière sauvegarde depuis le stockage PBS (`pbs-data`) avec `qmrestore`, puis la démarre.
2. Terraform recrée les VM sans sauvegarde, avec la même configuration matérielle (numéro, MAC, VLAN, disques). Les serveurs Linux sont clonés des modèles 9000/9001, que Terraform reconstruit s'ils ont disparu.
3. Ansible réapplique la configuration de référence (`playbooks/site.yml`). Une VM restaurée depuis PBS n'a en général rien à changer.

Ordre conseillé après un sinistre complet : `vm:GW-OPNSENSE-01`, `zone:windows` (annuaire, DNS), `vm:CORE-PKI-01`, `vm:DATA-SGBD-01`, puis `all`. Si un contrôleur de domaine survit, ne recréez que l'autre : la réplication AD recopie tout.

### `fresh`

1. **Terraform** :
   - télécharge les images cloud officielles (Ubuntu 24.04, Debian 12) ;
   - construit les modèles 9000 et 9001 ;
   - clone les 20 serveurs Linux, chacun avec son cloud-init (adresse, compte d'administration, durcissement SSH) ;
   - crée les VM Windows et les appliances avec un disque vide.
2. **Active Directory** (`playbooks/windows_ad.yml`) :
   - crée le domaine, les OU, les groupes, les GPO et LAPS à partir de `files/ad/annuaire.json` ;
   - crée chaque employé avec son mot de passe initial et un changement imposé à la première connexion ;
   - crée les comptes de service avec les mots de passe du coffre.
3. **Initialisation** (`playbooks/fresh_init.yml`) : prépare le royaume SSO (clients des applications, fédération LDAPS vers l'AD en écriture, TOTP obligatoire).
4. **Configuration** (`playbooks/site.yml`) : socle durci, services, plus de 600 fichiers de configuration rendus avec le coffre neuf, projets Docker.

**Arrivée d'un employé.** Il reçoit sa fiche de remise et se connecte une première fois au SSO. Keycloak lui fait choisir un nouveau mot de passe, qu'il écrit dans l'AD en LDAPS. L'employé enrôle ensuite son application TOTP. Ce même mot de passe sert ensuite partout : messagerie, partages, poste de travail.

## Secrets

- **Aucun secret dans ce dépôt, même chiffré.** Les fichiers de configuration qui en contiennent sont des modèles Jinja (`{{ vault_… }}`).
- **Un coffre unique**, chiffré avec `ansible-vault`, rangé hors du dépôt, fournit les valeurs. [`ansible/vault.example.yml`](ansible/vault.example.yml) décrit chaque variable et la façon de la générer.
- **Une variable par secret**, utilisée partout où il apparaît. Par exemple, le secret d'un client SSO sert à la fois dans Keycloak et dans l'application. Avec des valeurs neuves, les services restent donc cohérents.
- **Commandes utiles :**
  - `ansible-vault view <coffre>` : lire le coffre ;
  - `ansible-vault edit <coffre>` : le modifier ;
  - `ansible-vault rekey <coffre>` : changer son mot de passe.

## Ce qui reste manuel

Terraform et Ansible ne peuvent pas tout faire. Voici chaque étape concernée, avec sa raison et la procédure à suivre.

| Étape | Pourquoi ce n'est pas automatisable | Procédure |
|---|---|---|
| **Installer OPNsense** (`GW-OPNSENSE-01`) | Appliance FreeBSD sans cloud-init ni agent, installée depuis son ISO | Déposer l'ISO sur l'hôte, l'insérer dans la VM et installer. Puis dans l'interface web : Système → Configuration → Sauvegardes → **Restaurer**. Prendre le fichier `opnsense/config-*.xml` du coffre (déchiffré avec `ansible-vault view`). Serveur neuf : configurer les VLAN 10 à 99 et les règles d'après le [DAT](../docs/rapports/02-DAT.pdf), § 5. |
| **Installer Windows Server** (`CORE-AD-01`, `CORE-AD-02`, `CORE-ADMIN-01`) et **Windows 10** (`USERS-WIN-01`) | Licence et ISO Microsoft non redistribuables. L'installation interactive précède WinRM, dont Ansible a besoin | Insérer l'ISO et `virtio-win.iso`, installer, puis activer WinRM : `winrm quickconfig -q`. Ensuite, lancer `./deploy.sh --mode fresh --scope zone:windows`. Pour le premier passage, ajouter `-e ansible_user=Administrateur -e ansible_winrm_transport=ntlm` à `windows_ad.yml`. |
| **Installer TrueNAS** (`DATA-NAS-01`) | Appliance installée depuis son ISO, configuration propre à l'appliance | Installer depuis l'ISO, puis System → General → **Upload Config** (sauvegarde du coffre). Serveur neuf : créer le pool ZFS et le joindre à l'AD avec `svc-nas-join`. |
| **Créer une PKI neuve** (`CORE-PKI-01`, mode `fresh`) | La clé de l'autorité doit naître sur le serveur. Ses clés chiffrées vont ensuite dans le coffre | `step ca init` sur la VM, puis reporter les deux `encryptedKey` de `/etc/step-ca/config.json` dans le coffre (`vault_stepca_provisioner*_encrypted_key`). Relancer `--scope vm:CORE-PKI-01`, puis émettre les certificats des services avec `/root/issue.sh <nom>`. |
| **Certificats TLS et clés privées** (mode `fresh`) | Les clés privées ne quittent jamais les serveurs, y compris vers l'IaC | Émettre un certificat par service avec step-ca (ligne précédente). En `restore`, elles reviennent avec la sauvegarde PBS de la VM. |
| **Magasin de confiance de Guacamole** (mode `fresh`) | Fichier binaire PKCS#12, construit à partir de la nouvelle autorité | `keytool -importcert -alias epitacorp -file root_ca.crt -keystore truststore.p12 -storetype PKCS12`, avec `vault_guacamole_truststore_password`. |
| **VPN NetBird** | Le serveur de coordination est hors de l'hôte. La clé d'inscription est à usage unique | Console NetBird : créer une clé d'inscription. Sur `DMZ-VPN-01` : `netbird up --setup-key <clé> --management-url <URL du serveur>`. |
| **Joindre au domaine** `METIER-SMB-01` et `USERS-LNX-01` | La jonction demande un compte d'administration du domaine, de façon interactive | `realm join -U adm-<nom> epitacorp.local` sur chaque VM |
| **Données métier** (mode `fresh`) | Une entreprise neuve n'a pas de données : chaque application crée sa base vide au premier démarrage | Créer le premier administrateur de chaque application (Zabbix, GLPI, Odoo, GitLab) avec la valeur du coffre (`vault_*_admin_password`) |

## Maintenir le code à jour

Après une modification faite à la main sur un serveur, relevez-la pour que le code reste la référence :

```bash
export PROXMOX_SSH=root@<hôte-proxmox>
python3 tools/capturer_configs.py /tmp/releve          # fichiers de configuration de chaque VM
python3 tools/capturer_configs.py --droits /tmp/droits  # propriétaires et droits
python3 tools/capturer_configs.py --liens ansible/host_vars
python3 tools/generer_host_vars.py /tmp/droits          # met à jour host_vars/<VM>/fichiers.yml
```

Avant de recopier un fichier relevé dans `ansible/host_files/`, remplacez chaque secret par sa variable `{{ vault_… }}` et ajoutez la valeur au coffre. Les clés privées et les fichiers de sauvegarde ne sont jamais relevés.

Après un changement de matériel dans l'interface Proxmox (RAM, disque, carte réseau) :

```bash
ssh root@<hôte-proxmox> 'for v in $(qm list | awk "NR>1{print \$1}"); do echo "##### $v"; qm config $v; done' > qmconf.txt
python3 tools/qmconf_vers_terraform.py qmconf.txt > terraform/vms.tf
cd terraform && terraform fmt && terraform plan     # doit n'annoncer aucun changement
```

## Organisation du dossier

```
iac/
├── deploy.sh                    point d'entrée (restore / fresh / generate-secrets)
├── terraform/
│   ├── vms.tf                   les VM (généré depuis la configuration réelle)
│   ├── templates.tf             modèles Ubuntu et Debian construits depuis les images cloud
│   ├── main.tf, imports.tf      ressource VM, rattachement des VM existantes
│   ├── variables.tf             correspondances de stockage et de réseau, options des modes
│   └── cloud-init/              une configuration cloud-init par serveur Linux
├── ansible/
│   ├── inventory/hosts.yml      serveurs, zones, adresses, services
│   ├── vault.example.yml        modèle du coffre : chaque secret et sa génération
│   ├── group_vars/all/          socle commun, catalogue des services, rechargements
│   ├── host_files/<VM>/         fichiers de configuration (modèles pour ceux qui ont des secrets)
│   ├── host_vars/<VM>/          liste des fichiers avec propriétaire et droits, liens symboliques
│   ├── files/                   annuaire AD et GPO, royaume Keycloak, paquets
│   ├── roles/                   socle, service, fichiers_hote, docker_compose
│   └── playbooks/               site, windows_ad, fresh_init, 00_amorcage_bastion
└── tools/                       relevé des configurations, génération de vms.tf et des secrets
```
