#!/usr/bin/env python3
"""Génère iac/terraform/vms.tf à partir des « qm config » réels de l'hôte Proxmox.

Usage :
    ssh root@<proxmox> 'for v in $(qm list | awk "NR>1{print \\$1}"); do echo "##### $v"; qm config $v; done' > qmconf.txt
    python3 qmconf_vers_terraform.py qmconf.txt > ../terraform/vms.tf

Le fichier produit décrit chaque VM (matériel, disques, réseau, cloud-init) tel qu'il existe.
On le régénère après tout changement fait à la main dans Proxmox, puis on vérifie avec
« terraform plan » qu'il n'y a aucun écart.
"""
import re
import sys
import urllib.parse

EXCLUS = {"35000", "36000", "360", "9000", "9001"}  # hors projet ; modèles 9000/9001 : terraform/templates.tf


def nettoyer(texte):
    """Notes Proxmox publiées dans le dépôt : sans nom de serveur public ni mention d'auteur.
    (Terraform ignore la description des VM existantes : voir lifecycle dans main.tf.)"""
    texte = re.sub(r"\s*Serveur NetBird: [^ ]+\.", "", texte)
    texte = re.sub(r" par [A-Z][a-z]+( pour [A-Z][a-z]+)?", "", texte)
    texte = re.sub(r"\s*(Cree|Recree) le \d\d/\d\d/\d{4}( \(clone \d+\))?\.?", "", texte)
    texte = re.sub(r" \(remplacera [^)]*\)", "", texte)
    texte = texte.replace("Second controleur de domaine epitacorp.local (redondance", "Controleur de domaine secondaire epitacorp.local (redondance")
    texte = re.sub(r"^Second controleur de domaine epitacorp.local\.", "Controleur de domaine principal epitacorp.local (FSMO).", texte)
    return texte.strip()


def lire(chemin):
    vms, cur = {}, None
    for ligne in open(chemin, encoding="utf-8"):
        ligne = ligne.rstrip("\n")
        m = re.match(r"^##### (\S+)$", ligne)
        if m:
            cur = m.group(1)
            vms[cur] = {}
            continue
        if cur and cur.isdigit() and ": " in ligne and not ligne.startswith(" "):
            k, v = ligne.split(": ", 1)
            vms[cur][k] = v
    return {k: v for k, v in vms.items() if k.isdigit() and k not in EXCLUS}


def opts(s):
    """'nvme-data:vm-1-disk-0,discard=on,size=20G' -> ('nvme-data:vm-1-disk-0', {...})"""
    parts = s.split(",")
    tete, reste = parts[0], {}
    for p in parts[1:]:
        if "=" in p:
            a, b = p.split("=", 1)
            reste[a] = b
        else:
            reste[p] = True
    return tete, reste


def taille_go(s):
    m = re.match(r"(\d+)([GMK])", s)
    n, u = int(m.group(1)), m.group(2)
    return {"G": n, "M": max(1, n // 1024), "K": 1}[u]


def q(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


def hcl(v, ind=4):
    sp = " " * ind
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return q(v)
    if isinstance(v, list):
        if not v:
            return "[]"
        if all(not isinstance(x, (dict, list)) for x in v):
            return "[" + ", ".join(hcl(x) for x in v) + "]"
        return "[\n" + ",\n".join(sp + "  " + hcl(x, ind + 2) for x in v) + "\n" + sp + "]"
    if isinstance(v, dict):
        if not v:
            return "{}"
        w = max(len(k) for k in v)
        lignes = [f"{sp}  {k.ljust(w)} = {hcl(x, ind + 2)}" for k, x in v.items()]
        return "{\n" + "\n".join(lignes) + "\n" + sp + "}"
    if v is None:
        return "null"
    raise TypeError(v)


def vm(vid, c):
    d = {"vm_id": int(vid)}
    d["description"] = nettoyer(urllib.parse.unquote(c.get("description", ""))) or None
    d["template"] = c.get("template") == "1"
    d["on_boot"] = c.get("onboot") == "1"
    d["startup_order"] = int(c["startup"].split("=")[1]) if "startup" in c else None
    d["agent"] = c.get("agent", "0").startswith("1")
    d["cores"] = int(c.get("cores", "1"))
    d["sockets"] = int(c.get("sockets", "1"))
    d["cpu_type"] = c.get("cpu", "x86-64-v2-AES")
    d["memory"] = int(c["memory"])
    d["os_type"] = c.get("ostype", "other")
    d["bios"] = c.get("bios", "seabios")
    d["machine"] = c.get("machine")
    d["scsi_hardware"] = c.get("scsihw", "lsi")  # absent = valeur par défaut de Proxmox
    d["smbios_uuid"] = dict(x.split("=", 1) for x in c["smbios1"].split(",")).get("uuid") if "smbios1" in c else None
    d["serial_console"] = c.get("serial0") == "socket"
    d["vga_serial"] = c.get("vga") == "serial0"
    d["boot_order"] = c.get("boot", "order=scsi0").split("=", 1)[1].split(";")
    disques = []
    for k in sorted(c):
        if re.match(r"^(scsi|sata|virtio)\d+$", k):
            vol, o = opts(c[k])
            disques.append({
                "interface": k,
                "datastore_id": vol.split(":")[0],
                "size": taille_go(o["size"]),
                "iothread": o.get("iothread") == "1",
                "discard": "on" if o.get("discard") == "on" else "ignore",
                "serial": o.get("serial"),
            })
    d["disks"] = disques
    if "efidisk0" in c:
        vol, o = opts(c["efidisk0"])
        d["efi"] = {"datastore_id": vol.split(":")[0], "pre_enrolled_keys": o.get("pre-enrolled-keys") == "1"}
    else:
        d["efi"] = None
    d["tpm"] = opts(c["tpmstate0"])[0].split(":")[0] if "tpmstate0" in c else None
    reseau = []
    for k in sorted(c):
        if re.match(r"^net\d+$", k):
            modele, o = opts(c[k])
            m, _, mac = modele.partition("=")
            reseau.append({
                "bridge": o["bridge"],
                "vlan_id": int(o["tag"]) if "tag" in o else None,
                "mac_address": mac or None,
                "firewall": o.get("firewall") == "1",
                "trunks": o.get("trunks"),
                "disconnected": o.get("link_down") == "1",
            })
    d["networks"] = reseau
    cdroms = []
    for k in sorted(c):
        if re.match(r"^ide\d+$", k) and "media=cdrom" in c[k] and "cloudinit" not in c[k]:
            vol, _ = opts(c[k])
            cdroms.append({"interface": k, "file_id": vol})
    d["cdroms"] = cdroms
    ci = None
    for k in sorted(c):
        if re.match(r"^ide\d+$", k) and "cloudinit" in c[k]:
            vol, _ = opts(c[k])
            ci = {"interface": k, "datastore_id": vol.split(":")[0]}
    if ci:
        if "ipconfig0" in c:
            o = dict(x.split("=", 1) for x in c["ipconfig0"].split(","))
            ci["ipv4_address"] = o.get("ip")
            ci["ipv4_gateway"] = o.get("gw")
        else:
            ci["ipv4_address"] = ci["ipv4_gateway"] = None
        ci["dns_servers"] = c["nameserver"].split() if "nameserver" in c else []
        ci["dns_domain"] = c.get("searchdomain")
        ci["user_data_file_id"] = c["cicustom"].split("=", 1)[1] if "cicustom" in c else None
        ci["username"] = c.get("ciuser")
        ci["ssh_keys"] = [k for k in urllib.parse.unquote(c.get("sshkeys", "")).split("\n") if k]
    d["cloud_init"] = ci
    return {k: v for k, v in d.items()}


def main():
    vms = lire(sys.argv[1])
    print("# GÉNÉRÉ par iac/tools/qmconf_vers_terraform.py à partir des « qm config » réels.")
    print("# Ne pas modifier à la main : changer la VM, régénérer, puis vérifier avec « terraform plan ».")
    print("locals {")
    print("  vms = {")
    for vid in sorted(vms, key=int):
        c = vms[vid]
        print(f"    {q(c['name'])} = {hcl(vm(vid, c), 4)}")
    print("  }")
    print("}")


if __name__ == "__main__":
    main()
