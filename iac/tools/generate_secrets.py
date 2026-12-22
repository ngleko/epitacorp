#!/usr/bin/env python3
"""Génère un coffre de secrets NEUF pour un déploiement vierge (mode « fresh »).

Lit ansible/vault.example.yml (règles de génération) et files/ad/annuaire.json (les employés), puis écrit
dans le dossier de sortie :
  ansible/vault.yml        le coffre, chiffré avec ansible-vault (mot de passe : --vault-password-file)
  remise/<sam>.txt         une fiche de remise par employé : identifiant, mot de passe initial unique,
                           marche à suivre (changement imposé à la 1re connexion SSO, puis TOTP)
  remise/index.csv         la liste des fiches (sam, nom, service, adresse), SANS les mots de passe
  A_FOURNIR.txt            les valeurs qui ne s'inventent pas (ex. mot de passe root du nouvel hôte)

Usage :
  python3 tools/generate_secrets.py --output ../epitacorp-secrets-neuf [--vault-password-file F] [--force]
Si le fichier de mot de passe n'existe pas, un mot de passe aléatoire y est écrit (droits 600).
"""
import argparse
import base64
import json
import os
import re
import secrets
import string
import subprocess
import sys
import tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
ANSIBLE = os.path.normpath(os.path.join(ICI, "..", "ansible"))
ALNUM = string.ascii_letters + string.digits


def alea(n, alphabet=ALNUM):
    return "".join(secrets.choice(alphabet) for _ in range(n))


def sha512crypt(mdp):
    r = subprocess.run(["openssl", "passwd", "-6", "-stdin"], input=mdp, capture_output=True, text=True, check=True)
    return r.stdout.strip()


def lire_modele():
    """Lit les paires « clé: "<règle>" » du modèle (format simple, une variable par ligne)."""
    regles = {}
    for ligne in open(os.path.join(ANSIBLE, "vault.example.yml"), encoding="utf-8"):
        m = re.match(r'^(vault_\w+):\s*"<([^>]+)>"', ligne)
        if m:
            regles[m.group(1)] = m.group(2)
    return regles


def ecrire_prive(chemin, texte):
    os.makedirs(os.path.dirname(chemin), mode=0o700, exist_ok=True)
    fd = os.open(chemin, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(texte)


def fiche(u, mdp, domaine):
    return f"""EpitaCorp — fiche de remise du compte (strictement personnelle)

Nom              : {u.get('affichage') or u['sam']}
Service          : {u.get('service') or '-'}
Identifiant      : {u['sam']}   ({u.get('upn') or u['sam'] + '@' + domaine})
Mot de passe initial (usage unique) : {mdp}

1. Ouvrez l'intranet : https://intranet.{domaine}
2. Choisissez une application et connectez-vous avec l'identifiant ci-dessus et ce mot de passe.
3. Le portail SSO vous demande aussitôt un NOUVEAU mot de passe : il remplace celui-ci partout
   (messagerie, partages, poste de travail…).
4. Enrôlez ensuite la double authentification : scannez le QR code avec une application TOTP
   (FreeOTP, Google Authenticator, Aegis…) et saisissez le code à 6 chiffres.

Détruisez cette fiche après la première connexion. Support : helpdesk@{domaine.replace('.local', '.fr')}
"""


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--output", required=True, help="dossier de sortie (hors du dépôt public)")
    p.add_argument("--vault-password-file", default=os.path.expanduser("~/.epitacorp-vault-pass"))
    p.add_argument("--force", action="store_true", help="écraser un coffre existant")
    a = p.parse_args()

    sortie = os.path.abspath(a.output)
    coffre = os.path.join(sortie, "ansible", "vault.yml")
    if os.path.exists(coffre) and not a.force:
        sys.exit(f"{coffre} existe déjà (--force pour le remplacer).")
    depot = os.path.normpath(os.path.join(ICI, ".."))
    if os.path.commonpath([sortie, depot]) == depot:
        sys.exit("Refus : le dossier de sortie est dans le dépôt de l'IaC. Choisissez un dossier privé.")

    if not os.path.exists(a.vault_password_file):
        ecrire_prive(a.vault_password_file, alea(48) + "\n")
        print(f"Nouveau mot de passe du coffre : {a.vault_password_file} (600). À conserver en lieu sûr.")

    annuaire = json.load(open(os.path.join(ANSIBLE, "files", "ad", "annuaire.json"), encoding="utf-8"))
    regles = lire_modele()
    valeurs, a_fournir, derives = {}, [], []

    for nom, regle in regles.items():
        genre, _, arg = regle.partition(":")
        if genre == "generate":
            sorte, _, n = arg.partition(":")
            n = int(n)
            valeurs[nom] = {"alnum": lambda: alea(n), "hex": lambda: secrets.token_hex(n // 2 + 1)[:n],
                            "sk": lambda: "sk-" + secrets.token_hex(n // 2 + 1)[:n],
                            "base32": lambda: base64.b32encode(secrets.token_bytes(n)).decode()[:n]}[sorte]()
        elif genre in ("same", "sha512crypt"):
            derives.append((nom, genre, arg))
        elif genre == "provide":
            valeurs[nom] = f"<provide:{arg}>"
            a_fournir.append(f"{nom} : {arg}")
        elif regle == "employees":
            pass
        else:
            sys.exit(f"Règle inconnue pour {nom} : {regle}")

    for nom, genre, arg in derives:
        if genre == "same":
            valeurs[nom] = valeurs[arg]
        else:
            h = sha512crypt(valeurs[arg])
            fichiers = sorted(f for f in os.listdir(os.path.join(depot, "terraform", "cloud-init")) if f.endswith(".yaml"))
            valeurs[nom] = {f: h for f in fichiers}

    domaine = annuaire.get("domaine", "epitacorp.local")
    initiaux, index = {}, ["sam;nom;service;adresse"]
    for u in annuaire["utilisateurs"]:
        if u["sam"].startswith("svc-") or not u.get("actif", True):
            continue
        initiaux[u["sam"]] = alea(16)
        ecrire_prive(os.path.join(sortie, "remise", u["sam"] + ".txt"), fiche(u, initiaux[u["sam"]], domaine))
        index.append(";".join([u["sam"], u.get("affichage") or "", u.get("service") or "", u.get("mail") or ""]))
    valeurs["vault_mdp_initiaux"] = initiaux
    ecrire_prive(os.path.join(sortie, "remise", "index.csv"), "\n".join(index) + "\n")

    with tempfile.NamedTemporaryFile("w", delete=False, dir=sortie, prefix=".vault-", suffix=".yml") as t:
        os.chmod(t.name, 0o600)
        t.write("---\n# EpitaCorp — coffre NEUF (mode « fresh »), généré par tools/generate_secrets.py.\n")
        for k in sorted(valeurs):
            t.write(f"{k}: {json.dumps(valeurs[k], ensure_ascii=False)}\n")
    os.makedirs(os.path.dirname(coffre), mode=0o700, exist_ok=True)
    try:
        subprocess.run(["ansible-vault", "encrypt", "--vault-password-file", a.vault_password_file,
                        "--output", coffre, t.name], check=True, capture_output=True, stdin=subprocess.DEVNULL)
    finally:
        os.remove(t.name)
    ecrire_prive(os.path.join(sortie, "A_FOURNIR.txt"),
                 "Valeurs à saisir avec « ansible-vault edit ansible/vault.yml » :\n" + "\n".join(a_fournir) + "\n")

    print(f"Coffre chiffré   : {coffre} ({len(valeurs)} variables)")
    print(f"Fiches de remise : {os.path.join(sortie, 'remise')} ({len(initiaux)} employés, droits 600)")
    print(f"À fournir        : {len(a_fournir)} valeur(s), voir {os.path.join(sortie, 'A_FOURNIR.txt')}")


if __name__ == "__main__":
    main()
