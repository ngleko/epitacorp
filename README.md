<p align="center">
  <img src="branding/logos/epitacorp-logo.svg" alt="EpitaCorp" height="56">
</p>

<h1 align="center">EpitaCorp — le système d'information complet d'une entreprise, construit de zéro</h1>

<p align="center">
  <b>Infrastructure d'entreprise auto-hébergée et sécurisée</b> pour un bureau d'études de 44 personnes :<br>
  26 VM segmentées en 8 zones, identité centralisée avec SSO et double authentification, VPN zero-trust,<br>
  supervision, SIEM, sauvegardes testées, plan de reprise et Infrastructure as Code.
</p>

<p align="center">
  <img alt="Proxmox VE" src="https://img.shields.io/badge/Proxmox_VE-9-E57000?logo=proxmox&logoColor=white">
  <img alt="OPNsense" src="https://img.shields.io/badge/OPNsense-26.7-D94F00?logo=opnsense&logoColor=white">
  <img alt="Active Directory" src="https://img.shields.io/badge/Active_Directory-Windows_Server_2022-0078D4?logo=windows&logoColor=white">
  <img alt="Keycloak" src="https://img.shields.io/badge/Keycloak-26-4D4D4D?logo=keycloak&logoColor=white">
  <img alt="Terraform" src="https://img.shields.io/badge/Terraform-bpg%2Fproxmox-844FBA?logo=terraform&logoColor=white">
  <img alt="Ansible" src="https://img.shields.io/badge/Ansible-vault-EE0000?logo=ansible&logoColor=white">
  <img alt="WireGuard" src="https://img.shields.io/badge/NetBird-WireGuard-88171A?logo=wireguard&logoColor=white">
  <img alt="Wazuh" src="https://img.shields.io/badge/Wazuh-4.14-3595F9">
  <img alt="Zabbix" src="https://img.shields.io/badge/Zabbix-7.0_LTS-D40000?logo=zabbix&logoColor=white">
  <img alt="Docker" src="https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white">
</p>

<p align="center">
  <img src="docs/images/intranet-accueil.png" alt="Intranet EpitaCorp" width="100%">
</p>

---

## En bref

| | |
|---|---|
| **Le besoin** | Donner à un bureau d'études de l'industrie tech (44 personnes, 8 services) un SI **souverain** (aucun SaaS), qui protège la **confidentialité des études clients** et reste disponible pour la production. |
| **Ce qui a été livré** | Une infrastructure de production complète sur un serveur Dell PowerEdge : **26 VM**, **8 VLAN** filtrés par un pare-feu, **20 services** auto-hébergés, accès distant, supervision, sauvegardes et documentation d'exploitation. |
| **Les points forts** | Segmentation stricte avec refus par défaut · **un seul compte par personne** (AD + SSO) · **MFA TOTP obligatoire** · Active Directory **à deux contrôleurs, bascule testée** · bastion avec sessions enregistrées · PKI interne, TLS partout · SIEM · **restauration testée** · **IaC** Terraform + Ansible. |
| **Livrables** | Dossier d'architecture technique, PCA/PRA, document organisationnel, feuille de route : voir [`docs/rapports/`](docs/rapports/). |
| **Équipe** | 3 ingénieurs : Léonce Koman, Clément Hoyaux, Abel Tiene ([rôles](#équipe)). |

## Sommaire

- [Architecture](#architecture)
- [Ce qui a été construit](#ce-qui-a-été-construit)
- [Sécurité](#sécurité)
- [Continuité d'activité](#continuité-dactivité-pca--pra)
- [Infrastructure as Code](#infrastructure-as-code)
- [Interfaces](#interfaces)
- [Technologies](#technologies)
- [Améliorations récentes](#améliorations-récentes)
- [Reste à faire](#reste-à-faire)
- [Équipe](#équipe)

---

## Architecture

<p align="center"><img src="docs/schemas/01-architecture.svg" alt="Architecture du système d'information" width="100%"></p>

**Principes**

1. **Segmentation par zones.** Chaque type de serveur a son VLAN (DMZ, Core, Métier, IA, Data, Users, Management). Tout trafic entre zones traverse OPNsense, avec refus par défaut.
2. **Identité centralisée.** Active Directory est la source unique des comptes, et Keycloak fournit le SSO (OIDC) à toutes les applications web.
3. **PKI interne.** Tous les services sont en HTTPS avec un certificat Step-CA. La racine est diffusée par GPO et sur l'intranet.
4. **Administration par rebond.** Aucune administration depuis Internet ni depuis les postes : tout passe par le bastion Guacamole ou le poste d'administration dédié.
5. **Auto-hébergement.** Aucun service SaaS. Seul le serveur de coordination VPN est dans le cloud, et il ne voit pas le trafic métier.
6. **Nommage parlant.** `<ZONE>-<RÔLE>-<NN>`, avec des VMID dont le premier chiffre donne la zone (1xx DMZ, 2xx Core, 3xx Métier, 4xx Data, 5xx Users).

| Zone | VLAN | Contenu |
|---|---|---|
| DMZ | 10 | Reverse proxy Nginx, bastion Guacamole, routeur VPN NetBird |
| LAN Core | 20 | 2 contrôleurs AD (DNS, LDAPS), PKI Step-CA, SSO Keycloak, supervision, poste d'admin |
| Métier | 30 | Messagerie, fichiers, intranet, ERP, chat, helpdesk, coffre-fort, forge Git, interface IA |
| IA | 35 | Moteur LLM Ollama isolé, **sans accès Internet** |
| Data | 40 | PostgreSQL (TLS obligatoire), NAS TrueNAS, Proxmox Backup Server, SIEM Wazuh |
| Users | 50 | Postes Windows et Linux joints au domaine |
| Management | 99 | Hyperviseur, joignable depuis le seul poste d'administration |

<details>
<summary><b>Matrice des flux et accès distant</b></summary>

<p align="center"><img src="docs/schemas/03-acces-distant.svg" alt="Accès distant NetBird" width="100%"></p>

Le détail des flux autorisés entre zones, avec les ports, est dans le [Dossier d'Architecture Technique](docs/rapports/02-DAT.pdf) (§ 5.4).
</details>

## Ce qui a été construit

| Domaine | Réalisation |
|---|---|
| **Virtualisation** | Proxmox VE 9 (nœud unique), modèles cloud-init Ubuntu 24.04 / Debian 12, démarrage ordonné, protection des VM critiques |
| **Réseau et sécurité périmétrique** | OPNsense 26.7 : routage inter-VLAN, refus par défaut, alias, DHCP, DNS Unbound (relais vers l'AD), NTP, NAT sortant, journaux vers le SIEM. Aucun port entrant ouvert |
| **Annuaire** | Active Directory Windows Server 2022 **à deux contrôleurs** (FSMO, DNS, GC, LDAPS), OU par service, groupes **AGDLP**, 13 GPO, **Windows LAPS**, comptes de service dédiés en lecture seule, comptes `adm-*` séparés |
| **Identité et SSO** | Keycloak 26 (OIDC) fédéré à l'AD en LDAPS. Applications en SSO : ERP, chat, forge Git, coffre-fort, IA, helpdesk. **TOTP obligatoire** |
| **PKI** | Step-CA (racine + intermédiaire), certificats serveur d'un an, LDAPS et PostgreSQL en `verify-full` |
| **Accès distant** | VPN **NetBird** (WireGuard, pair à pair) : serveur de coordination dans le cloud, routeur en DMZ, politiques par groupe (Admins / Employés / Auditeurs) |
| **Administration** | Bastion **Apache Guacamole** (RDP/SSH, sessions enregistrées, TOTP), clé SSH du bastion acceptée depuis sa seule adresse. Headscale pour l'accès à l'hyperviseur |
| **Services métier** | Messagerie Postfix / Dovecot / Roundcube · partages Samba joints à l'AD (9 partages) · **ERP Odoo 19** · **Matrix Synapse + Element** · **GLPI** (helpdesk, inventaire) · **Vaultwarden** · **GitLab CE** · intranet Nginx |
| **IA interne** | **Ollama** (VLAN isolé, sans Internet) + **Open WebUI** + **LiteLLM**, filtre **llama-guard** sur chaque message, accès par groupe AD |
| **Données** | PostgreSQL 16 mutualisé (TLS), NAS **TrueNAS SCALE** joint à l'AD (instantanés ZFS) |
| **Supervision et détection** | **Zabbix 7.0** (auto-enregistrement des agents), **Uptime Kuma** (page d'état), **Wazuh 4.14** (agents sur toutes les VM + syslog du pare-feu), miroir apt interne pour les zones sans Internet |
| **Sauvegarde** | **Proxmox Backup Server** : sauvegarde quotidienne de toutes les VM, rétention 3 jours / 2 semaines / 1 mois, sauvegardes applicatives (GLPI, GitLab), restauration testée |
| **Postes** | Windows 10 et Ubuntu Desktop (SSSD) joints au domaine, poste d'administration RSAT |

## Sécurité

<p align="center"><img src="docs/schemas/02-identite-sso-mfa.svg" alt="Identité, SSO et MFA" width="100%"></p>

| Domaine | Mesures en place |
|---|---|
| **Périmètre** | Aucun port entrant. Accès distant uniquement par VPN WireGuard. Les consoles critiques ne sont pas joignables depuis le VPN |
| **Segmentation** | 8 VLAN, refus par défaut. Les zones IA et Data n'ont pas d'accès Internet (mises à jour par le miroir apt interne) |
| **Identité** | Un compte par personne, SSO, **MFA TOTP obligatoire** sur le SSO et les outils d'administration, LAPS, comptes de service dédiés, RBAC par groupes AD |
| **Durcissement Linux** | Image cloud-init commune : SSH par clé uniquement, root interdit, `ufw` en refus entrant, `fail2ban`, mises à jour de sécurité automatiques, `sysctl` durci |
| **Chiffrement** | TLS partout (PKI interne), LDAPS, PostgreSQL `verify-full` |
| **Traçabilité** | Comptes nominatifs, sessions du bastion enregistrées, SIEM Wazuh |
| **IA** | Moteur isolé, filtre de modération sur chaque message, accès réservé à des groupes AD |

## Continuité d'activité (PCA / PRA)

<p align="center"><img src="docs/schemas/04-sauvegarde-reprise.svg" alt="Sauvegarde et reprise" width="100%"></p>

- **Analyse d'impact (BIA)** : RTO et RPO cibles pour chaque service, de 1 h (réseau, AD) à 3 jours (IA).
- **Continuité** : 2 contrôleurs de domaine avec réplication et applications configurées sur les deux. La **bascule a été testée** : principal arrêté, DNS, SSO et messagerie continuent sur le secondaire. Modes dégradés documentés pour les utilisateurs.
- **Reprise** : ordre de redémarrage en 8 niveaux, procédures par scénario (VM, DC, pare-feu, hyperviseur), cellule de crise et plan de communication.
- **Tests** : restauration d'un serveur PKI en VM isolée en 80 s ; exercice de bascule AD.

Détail complet : [PCA / PRA](docs/rapports/03-PCA-PRA.pdf).

## Infrastructure as Code

<p align="center"><img src="docs/schemas/05-infrastructure-as-code.svg" alt="Infrastructure as Code" width="100%"></p>

- **Terraform** (fournisseur `bpg/proxmox`) décrit toutes les VM : CPU, RAM, disques, cartes réseau, VLAN, ordre de démarrage, cloud-init. Un `terraform plan` sur l'infrastructure réelle donne **0 changement**.
- **Ansible** recrée le contenu des serveurs : socle durci commun, services, plus de 600 fichiers de configuration, et l'annuaire AD (OU, groupes, comptes, DNS, GPO, LAPS).
- **Les données** (bases, boîtes mail, fichiers, coffres, clés privées) ne sont jamais dans le code : elles reviennent des sauvegardes PBS.
- **Les secrets** sont dans un dépôt privé distinct, chiffré avec `ansible-vault`. Ce dépôt n'en contient aucun, même chiffré.
- **Testé** : une VM jetable a été recréée par Terraform puis configurée par Ansible, et le service répondait à l'identique, avec un deuxième passage sans changement (idempotence).

## Interfaces

Une identité visuelle commune a été appliquée à tous les services : logo, couleurs, polices auto-hébergées, interfaces en français avec bascule FR / EN.

| Connexion unique (Keycloak) | Double authentification |
|---|---|
| ![Connexion SSO](docs/images/sso-connexion.png) | ![Enrôlement TOTP](docs/images/sso-double-authentification.png) |
| **Bastion (Guacamole)** | **Messagerie web (Roundcube)** |
| ![Bastion](docs/images/bastion-connexion.png) | ![Messagerie](docs/images/messagerie-connexion.png) |

<details>
<summary><b>Intranet : catalogue des outils</b></summary>

![Outils de l'intranet](docs/images/intranet-outils.png)
</details>

Thèmes et sources de la charte : [`themes/`](themes/) et [`branding/`](branding/).

## Technologies

| Catégorie | Outils |
|---|---|
| Virtualisation | Proxmox VE 9, cloud-init, QEMU guest agent |
| Réseau et sécurité | OPNsense, VLAN 802.1Q, Unbound, NetBird (WireGuard), Headscale, ufw, fail2ban |
| Identité | Active Directory (Windows Server 2022), Keycloak (OIDC), LDAPS, Windows LAPS, TOTP |
| PKI | Step-CA |
| Applications | Postfix, Dovecot, Roundcube, Samba, Odoo 19, Matrix Synapse, Element, GLPI, Vaultwarden, GitLab CE, Nginx |
| IA | Ollama, Open WebUI, LiteLLM, llama-guard |
| Données | PostgreSQL 16, MariaDB, TrueNAS SCALE (ZFS) |
| Supervision et sécurité | Zabbix 7.0, Uptime Kuma, Wazuh 4.14, Apache Guacamole |
| Sauvegarde | Proxmox Backup Server |
| Automatisation | Terraform, Ansible, ansible-vault, Python, PowerShell, Docker Compose |
| Cloud | Microsoft Azure (serveur de coordination VPN) |

## Améliorations récentes

Après une première version de l'infrastructure, plusieurs améliorations ont été apportées :

- **Haute disponibilité de l'annuaire** : second contrôleur de domaine, déclaré dans toutes les applications (Keycloak, messagerie, PBS, GLPI, Zabbix, Guacamole). La bascule a été testée en arrêtant le contrôleur principal, et les délais réseau ont été réglés pour qu'un DC éteint soit abandonné en 3 s.
- **Double authentification généralisée** : TOTP obligatoire sur le SSO Keycloak (tous les utilisateurs), sur Guacamole, Zabbix, OPNsense, PBS et Open WebUI, et TOTP partagé sur les comptes de secours.
- **Identité visuelle EpitaCorp** sur toutes les interfaces : page de connexion Keycloak, bastion Guacamole, helpdesk GLPI, chat Element, coffre-fort Vaultwarden, forge GitLab, supervision Zabbix, messagerie et intranet.
- **Infrastructure as Code** : premières briques Terraform et Ansible validées sur une VM jetable.

## Reste à faire

Feuille de route complète : [Évolutions futures](docs/rapports/04-evolutions-futures.pdf).

**Priorité haute**
- [ ] Déplacer le datastore PBS sur le stockage NVMe et superviser le remplissage des stockages.
- [ ] **Copie des sauvegardes hors site** (PBS distant + disque hors ligne) pour respecter la règle 3-2-1.
- [ ] Verrouiller les règles du pare-feu zone par zone (supprimer les dernières règles « any »).
- [ ] Secrets d'infrastructure dans un coffre, changement des mots de passe par défaut.
- [x] ~~MFA sur le SSO et les comptes d'administration~~ (fait, sauf le SIEM Wazuh).

**Priorité moyenne**
- [ ] Second hyperviseur et cluster Proxmox avec haute disponibilité.
- [ ] Pare-feu OPNsense de secours (CARP + pfsync, VLAN 60 déjà réservé).
- [ ] Serveur VPN sur un hébergement pérenne, connecté au SSO.
- [ ] Proxy web filtrant pour les postes.
- [ ] **IaC en deux modes** : *restauration* (mêmes secrets + sauvegardes) et *déploiement vierge* sur n'importe quel serveur (secrets générés, aucune dépendance au serveur actuel), puis CI GitLab.
- [ ] Alertes Zabbix et Wazuh branchées sur la messagerie, tableaux de bord de capacité.

**Priorité basse**
- [ ] Domaine public et portail client pour l'échange des livrables.
- [ ] Gestion des postes : déploiement, chiffrement BitLocker, EDR.
- [ ] Conformité : RGPD, PSSI, démarche ISO 27001.
- [ ] IA interne avec GPU et recherche dans la documentation interne (RAG).

## Équipe

| Membre | Périmètre |
|---|---|
| **Léonce Koman** | Exploitation : supervision Zabbix, SIEM Wazuh, sauvegardes PBS, NAS, PostgreSQL · reverse proxy, partages Samba, messagerie, intranet, VPN NetBird, IA interne · Infrastructure as Code |
| **Clément Hoyaux** | Réseau : réseau virtuel de l'hyperviseur, VLAN, OPNsense, matrice des flux · SSO Keycloak, ERP Odoo, Matrix, coffre-fort, GLPI, forge Git, Headscale |
| **Abel Tiene** | Active Directory complet, PKI Step-CA, bastion Guacamole, postes de travail |
