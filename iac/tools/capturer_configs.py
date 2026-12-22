#!/usr/bin/env python3
"""Relève les fichiers de configuration réels des serveurs Linux EpitaCorp.

Passe par l'hôte Proxmox et l'agent invité (« qm guest exec »), donc sans SSH vers les VM.
Les fichiers sont rangés dans <sortie>/<NOM-VM>/<chemin absolu>.

Usage :
    export SSH_ASKPASS=... SSH_ASKPASS_REQUIRE=force   # mot de passe root de l'hôte
    python3 capturer_configs.py <sortie> [NOM-VM ...]   # contenu des fichiers
    python3 capturer_configs.py --droits <sortie>       # propriétaire/groupe/droits (fichiers .tsv)
    python3 capturer_configs.py --liens <host_vars> [NOM-VM ...]  # liens symboliques -> host_vars/<VM>/liens.yml

Les clés privées (*.key, *.pem de clé, client.keys, config.json NetBird…) ne sont JAMAIS relevées :
elles restent sur les serveurs et se restaurent depuis les sauvegardes PBS.
"""
import base64
import json
import os
import subprocess
import sys
import tarfile
import io

HOTE = os.environ.get("PROXMOX_SSH", "root@pve")  # alias SSH de l'hôte Proxmox (voir ~/.ssh/config)

COMMUN = [
    "/etc/netplan",
    "/etc/apt/apt.conf.d/01proxy-epitacorp",
    "/etc/apt/sources.list.d",
    "/etc/ssh/sshd_config.d",
    "/etc/chrony/sources.d",
    "/etc/ufw/user.rules",
    "/etc/ufw/user6.rules",
    "/etc/fail2ban/jail.d",
    "/usr/local/share/ca-certificates",
    "/etc/zabbix/zabbix_agent2.conf",
    "/etc/zabbix/zabbix_agentd.conf",
    "/var/ossec/etc/ossec.conf",
    "/etc/hosts",
    "/etc/cloud/templates/hosts.debian.tmpl",
    "/etc/docker/daemon.json",
    "/etc/glpi-agent",
]

SPECIFIQUE = {
    "DMZ-PROXY-01": [110, ["/etc/nginx/nginx.conf", "/etc/nginx/sites-available", "/etc/nginx/conf.d"]],
    "DMZ-BASTION-01": [111, ["/home/epitacorp/guacamole/docker-compose.yml", "/home/epitacorp/guacamole/ldap.env", "/home/epitacorp/guacamole/init", "/home/epitacorp/guacamole/guacamole-home", "/etc/nginx/sites-available", "/etc/nginx/conf.d"]],
    "DMZ-VPN-01": [113, ["/etc/sysctl.d", "/etc/systemd/system/netbird.service.d"]],
    "CORE-PKI-01": [212, ["/etc/step-ca/config.json", "/etc/step-ca/certs/root_ca.crt", "/etc/step-ca/certs/intermediate_ca.crt", "/etc/step-ca/templates", "/root/issue.sh", "/etc/systemd/system/step-ca.service"]],
    "CORE-MON-01": [213, ["/etc/zabbix/zabbix_server.conf", "/etc/zabbix/web", "/etc/nginx/conf.d",
                          "/etc/nginx/sites-available", "/etc/apt-cacher-ng", "/etc/snmp/snmpd.conf", "/etc/ldap/ldap.conf",
                          "/usr/share/zabbix/local", "/opt/uptime-kuma/upload"]],
    "CORE-IAM-01": [215, ["/opt/keycloak/docker-compose.yml", "/opt/keycloak/.env", "/opt/keycloak/themes", "/etc/nginx/sites-available", "/etc/nginx/conf.d"]],
    "METIER-MAIL-01": [310, ["/etc/postfix/main.cf", "/etc/postfix/master.cf", "/etc/postfix/ldap", "/etc/postfix/ldap-lists.cf", "/etc/postfix/ldap-mailbox.cf",
                             "/etc/dovecot/dovecot.conf", "/etc/dovecot/conf.d", "/etc/dovecot/dovecot-ldap.conf.ext",
                             "/etc/roundcube/config.inc.php", "/etc/roundcube/epitacorp.inc.php", "/var/lib/roundcube/plugins/epitacorp",
                             "/etc/nginx/sites-available", "/etc/php/8.3/fpm/pool.d"]],
    "METIER-SMB-01": [311, ["/etc/samba/smb.conf", "/etc/krb5.conf", "/etc/sssd/sssd.conf"]],
    "METIER-WEB-01": [312, ["/etc/nginx/sites-available", "/var/www/intranet"]],
    "METIER-ERP-01": [313, ["/etc/odoo/odoo.conf", "/etc/odoo19.conf", "/etc/nginx/sites-available"]],
    "METIER-CHAT-01": [314, ["/opt/matrix/synapse/homeserver.yaml", "/opt/matrix/synapse/log.config",
                             "/opt/matrix/docker-compose.yml", "/opt/matrix/element/config.json", "/var/www/chat",
                             "/opt/matrix/synapse/matrix.epitacorp.local.log.config", "/opt/matrix/synapse/oidc-keycloak.yaml",
                             "/etc/nginx/sites-available", "/etc/matrix-synapse"]],
    "METIER-GLPI-01": [315, ["/etc/oauth2-proxy", "/etc/nginx/sites-available", "/etc/glpi",
                             "/etc/php/8.3/fpm/pool.d", "/etc/systemd/system/oauth2-proxy-glpi.service",
                             "/etc/mysql/mariadb.conf.d", "/opt/glpi-config"]],
    "METIER-VAULT-01": [316, ["/opt/vaultwarden/docker-compose.yml", "/opt/vaultwarden/vaultwarden.env",
                              "/opt/vaultwarden/data/templates", "/etc/nginx/sites-available"]],
    "IA-UI-01": [320, ["/opt/llm-stack/docker-compose.yml", "/opt/llm-stack/litellm", "/opt/llm-stack/open-webui/.env",
                       "/opt/llm-stack/.env", "/etc/nginx/sites-available"]],
    "IA-OLLAMA-01": [350, ["/etc/systemd/system/ollama.service.d", "/etc/systemd/system/ollama.service"]],
    "DATA-SGBD-01": [410, ["/etc/postgresql/16/main/postgresql.conf", "/etc/postgresql/16/main/pg_hba.conf",
                           "/etc/postgresql/16/main/conf.d"]],
    "DATA-PBS-01": [411, ["/etc/proxmox-backup/datastore.cfg", "/etc/proxmox-backup/domains.cfg",
                          "/etc/proxmox-backup/acl.cfg", "/etc/proxmox-backup/user.cfg",
                          "/etc/proxmox-backup/prune.cfg", "/etc/proxmox-backup/verification.cfg"]],
    "DATA-SIEM-01": [412, ["/var/ossec/etc/ossec.conf", "/etc/wazuh-indexer/opensearch-security/config.yml",
                           "/etc/wazuh-indexer/opensearch-security/roles_mapping.yml",
                           "/etc/wazuh-indexer/opensearch.yml", "/etc/wazuh-dashboard/opensearch_dashboards.yml"]],
    "USERS-LNX-01": [511, ["/etc/sssd/sssd.conf", "/etc/krb5.conf", "/etc/pam.d/common-session",
                           "/etc/sudoers.d", "/etc/realmd.conf"]],
    # Ajouté le 22/12/2026 (retour à la marque EpitaCorp) : la forge Git n'était pas relevée.
    "METIER-GIT-01": [317, ["/etc/gitlab/gitlab.rb"]],
}

EXCLUS = r"--exclude=*.avant-* --exclude=*.orig --exclude=*.bak --exclude=oauth.pem --exclude=*.key --exclude=*-key.pem --exclude=*.p12 --exclude=client.keys --exclude=*.db --exclude=*.sqlite* --exclude=secrets --exclude=*.jks"


def relever(nom, vmid, chemins):
    script = (
        "cd / && ls -d " + " ".join(p.lstrip("/") for p in chemins) + " 2>/dev/null"
        " | xargs -r tar czf - " + EXCLUS + " 2>/dev/null | base64 -w0"
    )
    r = subprocess.run(["ssh", HOTE, f"qm guest exec {vmid} --timeout 60 -- bash -c '{script}'"],
                       capture_output=True, text=True, timeout=120)
    if r.returncode != 0:
        return f"échec ssh/qm : {r.stderr.strip()[:200]}"
    try:
        d = json.loads(r.stdout)
    except json.JSONDecodeError:
        return "réponse illisible (agent absent ?)"
    data = d.get("out-data", "")
    if d.get("out-truncated"):
        return "sortie tronquée"
    if not data:
        return "aucun fichier"
    return base64.b64decode(data)


def releve_droits(vmid, chemins):
    """Propriétaire, groupe et droits de chaque fichier (une ligne « chemin<TAB>user<TAB>groupe<TAB>mode »)."""
    script = ("find " + " ".join(chemins) + " -type f 2>/dev/null | xargs -r stat -c '%n|%U|%G|%a'")
    r = subprocess.run(["ssh", HOTE, f"qm guest exec {vmid} --timeout 60 -- bash -c \"{script}\""],
                       capture_output=True, text=True, timeout=120)
    try:
        return json.loads(r.stdout).get("out-data", "")
    except json.JSONDecodeError:
        return ""


def releve_liens(vmid, chemins):
    """Liens symboliques sous les chemins relevés (ex. /etc/nginx/sites-enabled/intranet), avec leur cible."""
    script = ("find " + " ".join(chemins) + " -type l 2>/dev/null | xargs -r stat -c '%N'")
    r = subprocess.run(["ssh", HOTE, f"qm guest exec {vmid} --timeout 60 -- bash -c \"{script}\""],
                       capture_output=True, text=True, timeout=120)
    try:
        d = json.loads(r.stdout)
    except json.JSONDecodeError:
        return None
    liens = []
    for ligne in d.get("out-data", "").splitlines():
        # format de stat %N : 'chemin' -> 'cible'
        if " -> " in ligne:
            a, b = ligne.split(" -> ", 1)
            liens.append((a.strip("'\""), b.strip("'\"")))
    return liens


def main():
    if sys.argv[1] == "--liens":
        # Ajouté le 11/12/2026 (test IaC) : les liens étaient ignorés à l'extraction, si bien que les
        # sites nginx activés (sites-enabled) n'étaient pas recréés. Écrit host_vars/<VM>/liens.yml.
        racine = sys.argv[2]
        choix = set(sys.argv[3:])
        for nom, (vmid, chemins) in SPECIFIQUE.items():
            if choix and nom not in choix:
                continue
            liens = releve_liens(vmid, COMMUN + chemins + ["/etc/nginx/sites-enabled"])
            if liens is None:
                print(f"{nom:16} réponse illisible (agent absent ?) : liens.yml inchangé")
                continue
            os.makedirs(os.path.join(racine, nom), exist_ok=True)
            with open(os.path.join(racine, nom, "liens.yml"), "w") as f:
                f.write("---\n# GÉNÉRÉ par iac/tools/capturer_configs.py --liens : liens symboliques relevés sur la VM.\n")
                f.write("liens_config:\n" if liens else "liens_config: []\n")
                for a, b in sorted(liens):
                    f.write(f'  - {{ path: "{a}", cible: "{b}" }}\n')
            print(f"{nom:16} {len(liens)} liens")
        return
    if sys.argv[1] == "--droits":
        sortie = sys.argv[2]
        os.makedirs(sortie, exist_ok=True)
        for nom, (vmid, chemins) in SPECIFIQUE.items():
            txt = releve_droits(vmid, COMMUN + chemins)
            open(os.path.join(sortie, nom + ".tsv"), "w").write(txt.replace("|", "\t"))
            print(f"{nom:16} {len(txt.splitlines())} fichiers")
        return
    sortie = sys.argv[1]
    choix = set(sys.argv[2:])
    for nom, spec in SPECIFIQUE.items():
        if choix and nom not in choix:
            continue
        vmid, chemins = spec
        res = relever(nom, vmid, COMMUN + chemins)
        if isinstance(res, str):
            print(f"{nom:16} {res}")
            continue
        dest = os.path.join(sortie, nom)
        with tarfile.open(fileobj=io.BytesIO(res), mode="r:gz") as t:
            membres = [m for m in t.getmembers() if m.isfile() or m.isdir()]
            t.extractall(dest, members=membres, filter="data")
        print(f"{nom:16} {sum(1 for m in membres if m.isfile())} fichiers")


if __name__ == "__main__":
    main()
