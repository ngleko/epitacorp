#!/usr/bin/env python3
"""Génère les schémas d'architecture EpitaCorp (SVG autonomes, charte sombre).

Usage : python3 docs/schemas/generer_schemas.py   (écrit les .svg à côté de ce script)
Les données viennent du DAT et du PCA/PRA ; modifier ce fichier puis relancer.
"""
from pathlib import Path
from xml.sax.saxutils import escape

ICI = Path(__file__).resolve().parent

NUIT, NUIT2, SURF, SURF2 = "#060912", "#0A0F1E", "#0E1428", "#131B34"
TRAIT, TRAIT_FORT = "#1D2642", "#2C3864"
TXT, TXT2, TXT3 = "#EEF1FA", "#A3ACC4", "#6E7893"
BLEU, BLEU_CLAIR, PERV, VIOLET = "#9DB2FF", "#B4C6FF", "#8E98FF", "#7B62F0"
VERT, ORANGE, ROUGE = "#5BD6A2", "#F2B45A", "#F27272"
TITRE = "'Space Grotesk','Segoe UI',Helvetica,Arial,sans-serif"
TEXTE = "'IBM Plex Sans','Segoe UI',Helvetica,Arial,sans-serif"
MONO = "'IBM Plex Mono',Consolas,'Courier New',monospace"

# Couleur d'accent de chaque zone (filet de gauche des cartes)
ZONES = {
    "dmz": "#F2B45A", "core": "#9DB2FF", "metier": "#5BD6A2", "ia": "#C084FC",
    "data": "#7DD3FC", "users": "#F9A8D4", "mgmt": "#A3ACC4",
}


class Svg:
    def __init__(self, l, h, titre, sous_titre):
        self.l, self.h, self.e = l, h, []
        self.defs = [
            f'<linearGradient id="deg" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{BLEU_CLAIR}"/>'
            f'<stop offset=".55" stop-color="{PERV}"/><stop offset="1" stop-color="{VIOLET}"/></linearGradient>',
            f'<radialGradient id="halo1" cx="85%" cy="0%" r="60%"><stop offset="0" stop-color="#4084FF" stop-opacity=".18"/>'
            f'<stop offset="1" stop-color="#4084FF" stop-opacity="0"/></radialGradient>',
            f'<radialGradient id="halo2" cx="100%" cy="100%" r="55%"><stop offset="0" stop-color="{VIOLET}" stop-opacity=".16"/>'
            f'<stop offset="1" stop-color="{VIOLET}" stop-opacity="0"/></radialGradient>',
            f'<marker id="fl" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{TXT2}"/></marker>',
            f'<marker id="flb" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{BLEU}"/></marker>',
        ]
        self.e.append(f'<rect width="{l}" height="{h}" fill="{NUIT}"/>')
        self.e.append(f'<rect width="{l}" height="{h}" fill="url(#halo1)"/><rect width="{l}" height="{h}" fill="url(#halo2)"/>')
        self.texte(56, 70, "EPITACORP", 13, TXT3, MONO, poids=500, esp=3)
        self.texte(56, 112, titre, 36, TXT, TITRE, poids=700, esp=-1)
        self.texte(56, 144, sous_titre, 16, TXT2, TEXTE)

    def texte(self, x, y, t, taille=14, coul=TXT, police=TEXTE, poids=400, ancre="start", esp=0, style=""):
        ls = f' letter-spacing="{esp}"' if esp else ""
        self.e.append(f'<text x="{x}" y="{y}" font-family="{police}" font-size="{taille}" font-weight="{poids}" '
                      f'fill="{coul}" text-anchor="{ancre}"{ls}{style}>{escape(t)}</text>')

    def boite(self, x, y, l, h, fond=SURF, bord=TRAIT_FORT, r=12, pointille=False, epaisseur=1):
        d = ' stroke-dasharray="6 6"' if pointille else ""
        self.e.append(f'<rect x="{x}" y="{y}" width="{l}" height="{h}" rx="{r}" fill="{fond}" stroke="{bord}" stroke-width="{epaisseur}"{d}/>')

    def pastille(self, x, y, t, coul=BLEU):
        l = 16 + len(t) * 7.4
        self.e.append(f'<rect x="{x}" y="{y - 15}" width="{l}" height="22" rx="11" fill="none" stroke="{coul}" stroke-opacity=".55"/>')
        self.texte(x + l / 2, y + 0.5, t, 11, coul, MONO, 500, "middle", 1)
        return l

    def ligne(self, x1, y1, x2, y2, coul=TRAIT_FORT, ep=1.5, fleche=False, pointille=False, bleue=False):
        m = ' marker-end="url(#flb)"' if (fleche and bleue) else (' marker-end="url(#fl)"' if fleche else "")
        d = ' stroke-dasharray="5 5"' if pointille else ""
        self.e.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{coul}" stroke-width="{ep}"{m}{d}/>')

    def chemin(self, d, coul=TRAIT_FORT, ep=1.5, fleche=False, bleue=False, pointille=False):
        m = ' marker-end="url(#flb)"' if (fleche and bleue) else (' marker-end="url(#fl)"' if fleche else "")
        p = ' stroke-dasharray="5 5"' if pointille else ""
        self.e.append(f'<path d="{d}" fill="none" stroke="{coul}" stroke-width="{ep}"{m}{p}/>')

    def carte(self, x, y, l, h, titre, sous, lignes, accent=BLEU, taille_lignes=13):
        self.boite(x, y, l, h, SURF, TRAIT_FORT, 12)
        self.e.append(f'<rect x="{x}" y="{y + 14}" width="3" height="{h - 28}" rx="1.5" fill="{accent}"/>')
        self.texte(x + 20, y + 32, titre, 17, TXT, TITRE, 700)
        if sous:
            self.texte(x + 20, y + 54, sous, 12, accent, MONO, 500)
        yy = y + (80 if sous else 60)
        for t in lignes:
            self.texte(x + 20, yy, t, taille_lignes, TXT2, TEXTE)
            yy += taille_lignes + 8

    def ecrire(self, nom):
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.l} {self.h}" width="{self.l}" height="{self.h}" '
               f'role="img" aria-label="{escape(nom)}"><defs>{"".join(self.defs)}</defs>{"".join(self.e)}</svg>\n')
        (ICI / nom).write_text(svg, encoding="utf-8")
        print("écrit", nom)


# ---------------------------------------------------------------- 1. Vue d'ensemble
def vue_ensemble():
    s = Svg(1600, 1060, "Architecture du système d'information",
            "Un hyperviseur Proxmox · un pare-feu OPNsense · 8 zones isolées par VLAN · 26 VM de production · accès distant NetBird")
    # Extérieur
    s.carte(56, 200, 250, 110, "Internet", "sortie NAT", ["Aucun port entrant ouvert"], TXT3)
    s.carte(56, 340, 250, 140, "Serveur VPN", "NetBird · cloud Azure", ["Coordination WireGuard", "Traefik + Let's Encrypt", "MFA à la connexion"], VIOLET)
    s.carte(56, 510, 250, 110, "Télétravailleurs", "clients NetBird", ["Groupes Admins / Employés /", "Auditeurs"], ORANGE)
    s.ligne(181, 480, 181, 510, TXT3, 1.2, pointille=True)
    # Hyperviseur
    s.boite(350, 190, 1194, 830, "none", TRAIT_FORT, 18, pointille=True)
    s.texte(376, 222, "Proxmox VE 9 — Dell PowerEdge R720xd", 17, TXT, TITRE, 700)
    s.texte(376, 244, "24 threads · 125 Go RAM · NVMe 1 To (VM) + 232 Go (système) · nœud unique", 13, TXT3, TEXTE)
    # Pare-feu
    s.boite(376, 330, 230, 290, SURF2, BLEU, 14, epaisseur=1.4)
    s.texte(396, 362, "GW-OPNSENSE-01", 17, TXT, TITRE, 700)
    s.texte(396, 384, "OPNsense 26.7 · VM 100", 12, BLEU, MONO, 500)
    for i, t in enumerate(["Routage inter-VLAN", "Refus par défaut", "DHCP · DNS Unbound · NTP", "NAT sortant", "Journaux → SIEM", "MFA sur la console"]):
        s.texte(396, 414 + i * 24, "· " + t, 13, TXT2)
    s.ligne(306, 255, 376, 400, TXT3, 1.2, fleche=True)
    s.ligne(306, 410, 376, 470, VIOLET, 1.4, fleche=True)
    s.texte(312, 500, "WireGuard", 11, VIOLET, MONO, 500)
    # Trunk
    s.e.append(f'<rect x="640" y="270" width="8" height="720" rx="4" fill="url(#deg)" opacity=".85"/>')
    s.texte(626, 1000, "trunk 802.1Q", 11, TXT3, MONO, 500, "end")
    s.ligne(606, 475, 640, 475, BLEU, 2)
    # Zones
    zones = [
        ("DMZ", "VLAN 10 · 10.0.10.0/24", ["Reverse proxy Nginx", "Bastion Guacamole", "Routeur VPN NetBird"], ZONES["dmz"]),
        ("LAN Core", "VLAN 20 · 10.0.20.0/24", ["2 contrôleurs AD (DNS, LDAPS)", "PKI Step-CA · SSO Keycloak", "Zabbix · Uptime Kuma", "Poste d'administration"], ZONES["core"]),
        ("Métier", "VLAN 30 · 10.0.30.0/24", ["Mail · Fichiers · Intranet", "ERP Odoo · Chat Matrix", "GLPI · Vaultwarden · GitLab", "Interface IA"], ZONES["metier"]),
        ("IA", "VLAN 35 · sans Internet", ["Moteur Ollama", "Filtre llama-guard"], ZONES["ia"]),
        ("Data", "VLAN 40 · 10.0.40.0/24", ["PostgreSQL (TLS)", "NAS TrueNAS · PBS", "SIEM Wazuh"], ZONES["data"]),
        ("Users", "VLAN 50 · 10.0.50.0/24", ["Postes Windows / Linux", "joints au domaine"], ZONES["users"]),
        ("Management", "VLAN 99 · 10.0.99.0/24", ["Hyperviseur", "depuis le poste d'admin seul"], ZONES["mgmt"]),
        ("Sync HA", "VLAN 60 · réservé", ["Pare-feu de secours", "(évolution prévue)"], TXT3),
    ]
    cx, cy, l, h, ex, ey = 690, 270, 410, 170, 22, 20
    pos = [(cx + (i % 2) * (l + ex), cy + (i // 2) * (h + ey)) for i in range(len(zones))]
    for (x, y), z in zip(pos, zones):  # liaisons d'abord : les cartes passent devant
        s.ligne(648, y + 36, x, y + 36, z[3], 1.2)
    for (x, y), (t, sous, lignes, acc) in zip(pos, zones):
        s.carte(x, y, l, h, t, sous, lignes, acc)
    s.texte(56, 1040, "Tout trafic entre deux zones traverse OPNsense. Sur chaque serveur : pare-feu local ufw, SSH par clé, fail2ban, agents Zabbix et Wazuh.",
            13, TXT3, TEXTE)
    s.ecrire("01-architecture.svg")


# ---------------------------------------------------------------- 2. Identité, SSO et MFA
def identite():
    s = Svg(1600, 860, "Identité, connexion unique et double authentification",
            "Un seul compte par personne · Active Directory source unique · MFA (TOTP) obligatoire pour tous les comptes")
    # Utilisateurs
    s.carte(56, 210, 260, 140, "Collaborateur", "compte prenom.nom", ["Mot de passe AD", "+ code TOTP à 6 chiffres"], VERT)
    s.carte(56, 520, 260, 140, "Administrateur", "compte adm-prenom", ["Compte séparé, non délégable", "+ code TOTP par outil"], ORANGE)
    # Keycloak
    s.boite(400, 190, 330, 200, SURF2, BLEU, 14, epaisseur=1.4)
    s.texte(424, 226, "Keycloak 26 — SSO", 19, TXT, TITRE, 700)
    s.texte(424, 250, "OIDC · royaume epitacorp", 12, BLEU, MONO, 500)
    for i, t in enumerate(["TOTP obligatoire (enrôlement à la 1re connexion)", "Fédération LDAPS en lecture seule", "Console d'admin joignable du Core seul", "Thème EpitaCorp FR / EN"]):
        s.texte(424, 282 + i * 24, "· " + t, 13, TXT2)
    s.ligne(316, 280, 400, 280, VERT, 1.6, fleche=True)
    # AD
    s.boite(400, 470, 330, 250, SURF2, TRAIT_FORT, 14)
    s.texte(424, 506, "Active Directory", 19, TXT, TITRE, 700)
    s.texte(424, 530, "epitacorp.local · 2 contrôleurs", 12, BLEU, MONO, 500)
    for i, t in enumerate(["CORE-AD-02 : FSMO, DNS, GC, LDAPS", "CORE-AD-01 : DC secondaire, DNS", "Bascule testée : un DC arrêté, tout tient", "Groupes RBAC (AGDLP), LAPS", "Comptes de service en lecture seule"]):
        s.texte(424, 562 + i * 24, "· " + t, 13, TXT2)
    s.chemin("M565,390 L565,470", BLEU, 1.6, fleche=True, bleue=True)
    s.texte(580, 436, "LDAPS 636", 11, BLEU, MONO, 500)
    # Applications SSO
    apps = ["ERP Odoo", "Chat Matrix", "Forge GitLab", "Coffre Vaultwarden", "Assistant IA", "Support GLPI"]
    s.texte(820, 206, "APPLICATIONS EN SSO (OIDC)", 12, TXT3, MONO, 500, esp=2)
    for i, a in enumerate(apps):
        x, y = 820 + (i % 2) * 230, 226 + (i // 2) * 62
        s.boite(x, y, 214, 48, SURF, TRAIT_FORT, 10)
        s.texte(x + 18, y + 30, a, 14, TXT, TEXTE, 500)
    s.ligne(730, 290, 820, 290, BLEU, 1.6, fleche=True, bleue=True)
    # Outils d'admin
    outils = [("Bastion Guacamole", "LDAP 2 DC + TOTP"), ("Supervision Zabbix", "LDAP 2 DC + TOTP"), ("Pare-feu OPNsense", "compte local + TOTP"),
              ("Sauvegardes PBS", "royaume AD · root + TOTP"), ("Messagerie", "LDAP 2 DC"), ("SIEM Wazuh", "LDAP (sans MFA, limite connue)")]
    s.texte(820, 470, "OUTILS EN LDAP DIRECT + TOTP NATIF", 12, TXT3, MONO, 500, esp=2)
    for i, (a, b) in enumerate(outils):
        x, y = 820 + (i % 2) * 360, 490 + (i // 2) * 74
        s.boite(x, y, 344, 60, SURF, TRAIT_FORT, 10)
        s.texte(x + 18, y + 26, a, 14, TXT, TEXTE, 500)
        s.texte(x + 18, y + 46, b, 12, TXT3, MONO)
    s.ligne(730, 590, 820, 590, TXT2, 1.4, fleche=True)
    s.ligne(316, 590, 400, 590, ORANGE, 1.6, fleche=True)
    s.texte(56, 820, "Comptes de secours locaux (break-glass) protégés par un TOTP partagé ; secrets conservés hors du SI.", 13, TXT3)
    s.ecrire("02-identite-sso-mfa.svg")


# ---------------------------------------------------------------- 3. Accès distant
def acces_distant():
    s = Svg(1600, 620, "Accès distant : VPN NetBird (WireGuard)",
            "Le serveur de coordination ne voit jamais le trafic métier · aucun port entrant ouvert sur le site")
    etapes = [
        (56, "Poste distant", "client NetBird", ["Connexion + MFA", "Clé WireGuard locale"], ORANGE),
        (420, "Serveur NetBird", "cloud Azure", ["Échange des clés", "Politiques par groupe", "Relais si P2P impossible"], VIOLET),
        (784, "DMZ-VPN-01", "routeur NetBird · DMZ", ["Fin du tunnel", "Masquerade vers le LAN"], ZONES["dmz"]),
        (1148, "Services internes", "filtrés par OPNsense", ["Employés : mail, fichiers,", "ERP, chat, Git…", "Admins : + bastion, SIEM, PBS"], VERT),
    ]
    for x, t, sous, lignes, acc in etapes:
        s.carte(x, 220, 300, 170, t, sous, lignes, acc)
    s.chemin("M356,260 C390,260 390,260 420,260", VIOLET, 1.6, fleche=True)
    s.texte(388, 248, "contrôle", 11, VIOLET, MONO, 500, "middle")
    s.chemin("M720,260 C750,260 750,260 784,260", VIOLET, 1.6, fleche=True)
    s.texte(752, 248, "contrôle", 11, VIOLET, MONO, 500, "middle")
    s.chemin("M206,390 C206,470 934,470 934,390", BLEU, 2.2, fleche=True, bleue=True)
    s.texte(570, 492, "TUNNEL WIREGUARD DIRECT (CHIFFRÉ DE BOUT EN BOUT)", 12, BLEU, MONO, 500, "middle", 2)
    s.ligne(1084, 305, 1148, 305, VERT, 1.6, fleche=True)
    s.texte(56, 570, "Les consoles critiques (hyperviseur, pare-feu, AD, Keycloak) ne sont pas joignables depuis le VPN : rebond obligatoire par le bastion.", 13, TXT3)
    s.ecrire("03-acces-distant.svg")


# ---------------------------------------------------------------- 4. Sauvegarde et reprise
def sauvegarde():
    s = Svg(1600, 900, "Sauvegarde et plan de reprise",
            "Sauvegarde quotidienne de toutes les VM · rétention 3 j / 2 sem. / 1 mois · restauration testée · reprise par niveaux")
    s.carte(56, 200, 300, 150, "Proxmox VE", "vzdump · mode snapshot", ["Toutes les VM serveurs", "Tous les jours à 01:30"], BLEU)
    s.carte(420, 200, 300, 150, "Proxmox Backup Server", "DATA-PBS-01", ["Dédupliqué, vérifiable", "Rétention 3 / 2 / 1"], ZONES["data"])
    s.carte(784, 200, 330, 150, "Sauvegardes applicatives", "dans les VM", ["GLPI : mysqldump quotidien", "GitLab : gitlab-backup + secrets", "NAS : instantanés ZFS 14 j"], VERT)
    s.ligne(356, 275, 420, 275, BLEU, 1.8, fleche=True, bleue=True)
    s.boite(1160, 200, 384, 150, SURF, ROUGE, 12, pointille=True)
    s.texte(1180, 232, "Reste à faire : règle 3-2-1", 17, TXT, TITRE, 700)
    for i, t in enumerate(["Copie hors site (PBS distant)", "Disque hors ligne", "Second hyperviseur"]):
        s.texte(1180, 262 + i * 24, "· " + t, 13, TXT2)
    # Niveaux de reprise
    s.texte(56, 420, "ORDRE DE REPRISE (UN NIVEAU NE DÉMARRE QUE SI LE PRÉCÉDENT FONCTIONNE)", 12, TXT3, MONO, 500, esp=2)
    niveaux = [("0", "Hyperviseur", "stockages"), ("1", "Pare-feu", "routage, DNS, DHCP"), ("2", "Active Directory", "AD-02 puis AD-01"),
               ("3", "PKI · SGBD · PBS", "socle de données"), ("4", "SSO · Proxy · NAS", "accès aux applis"), ("5", "Applications", "ERP, mail, fichiers…"),
               ("6", "Accès & supervision", "bastion, VPN, Zabbix, SIEM"), ("7", "Postes", "admin, Windows, Linux")]
    for i, (n, t, sous) in enumerate(niveaux):
        x = 56 + i * 188
        s.boite(x, 450, 172, 130, SURF, TRAIT_FORT, 12)
        s.texte(x + 18, 492, n, 30, "url(#deg)", TITRE, 700)
        s.texte(x + 18, 528, t, 14, TXT, TEXTE, 600)
        s.texte(x + 18, 552, sous, 12, TXT3, TEXTE)
        if i < len(niveaux) - 1:
            s.ligne(x + 172, 515, x + 188, 515, TXT3, 1.2, fleche=True)
    # Scénarios
    s.texte(56, 650, "SCÉNARIOS DU PRA", 12, TXT3, MONO, 500, esp=2)
    scen = [("Perte d'une VM", "Instantané ou restauration PBS", "RTO 1 h"), ("Perte d'un DC", "Le 2e DC prend le relais", "sans coupure"),
            ("Perte du pare-feu", "Restauration de config.xml", "RTO 1 h"), ("Perte de l'hyperviseur", "Réinstallation + IaC + PBS", "RTO 1 à 2 j")]
    for i, (t, a, r) in enumerate(scen):
        x = 56 + i * 376
        s.boite(x, 672, 360, 110, SURF, TRAIT_FORT, 12)
        s.texte(x + 20, 706, t, 16, TXT, TITRE, 700)
        s.texte(x + 20, 732, a, 13, TXT2)
        s.pastille(x + 20, 762, r, BLEU)
    s.texte(56, 840, "Test réel : restauration de CORE-PKI-01 en VM isolée en 80 s ; bascule AD validée en arrêtant le contrôleur principal.", 13, TXT3)
    s.ecrire("04-sauvegarde-reprise.svg")


# ---------------------------------------------------------------- 5. Infrastructure as Code
def iac():
    s = Svg(1600, 760, "Infrastructure as Code",
            "Reconstruire tout ou partie du SI : Terraform crée les VM, Ansible les configure, les sauvegardes rendent les données")
    s.carte(56, 210, 300, 170, "Dépôt Git", "code + paramètres", ["Terraform, Ansible, thèmes", "Aucun secret, même chiffré"], BLEU)
    s.carte(56, 420, 300, 150, "Dépôt de secrets", "privé · ansible-vault", ["Un seul fichier chiffré", "Mot de passe hors du SI"], VIOLET)
    s.carte(470, 210, 320, 170, "Terraform", "fournisseur bpg/proxmox", ["Toutes les VM : CPU, RAM,", "disques, VLAN, démarrage,", "cloud-init"], ZONES["metier"])
    s.carte(470, 420, 320, 170, "Ansible", "rôles par service", ["Socle durci commun", "Configurations des services", "Annuaire AD (OU, groupes, GPO)"], ZONES["dmz"])
    s.carte(904, 210, 300, 170, "Proxmox VE", "VM recréées", ["Clone des modèles", "Ubuntu 24.04 / Debian 12"], BLEU)
    s.carte(904, 420, 300, 170, "Serveurs configurés", "à l'identique", ["Idempotent : 2e passage", "sans changement"], VERT)
    s.carte(1288, 300, 256, 190, "Données", "Proxmox Backup Server", ["Bases, mails, fichiers,", "coffres, clés privées :", "restaurés, jamais codés"], ZONES["data"])
    s.ligne(356, 295, 470, 295, TXT2, 1.4, fleche=True)
    s.ligne(356, 495, 470, 495, VIOLET, 1.4, fleche=True)
    s.ligne(790, 295, 904, 295, TXT2, 1.4, fleche=True)
    s.ligne(790, 505, 904, 505, TXT2, 1.4, fleche=True)
    s.ligne(1054, 380, 1054, 420, TXT3, 1.2, fleche=True)
    s.ligne(1288, 440, 1204, 495, ZONES["data"], 1.4, fleche=True)
    s.texte(56, 650, "Validé sur une VM jetable : la VM est recréée par Terraform, configurée par Ansible, et l'intranet est servi à l'identique.", 13, TXT2)
    s.texte(56, 676, "En cours : mode « déploiement vierge » (nouveau serveur, secrets générés) en plus du mode « restauration » (mêmes secrets + sauvegardes).", 13, TXT3)
    s.ecrire("05-infrastructure-as-code.svg")


if __name__ == "__main__":
    vue_ensemble()
    identite()
    acces_distant()
    sauvegarde()
    iac()
