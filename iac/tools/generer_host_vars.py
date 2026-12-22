#!/usr/bin/env python3
"""Construit ansible/host_vars/<VM>/fichiers.yml : la liste des fichiers de configuration
de chaque serveur (relevés dans ansible/host_files/<VM>/) avec leur propriétaire, groupe et droits réels.

Usage : python3 generer_host_vars.py <dossier des .tsv produits par « capturer_configs.py --droits »>
"""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
ANSIBLE = os.path.join(ICI, "..", "ansible")


def main():
    droits_dir = sys.argv[1]
    base = os.path.join(ANSIBLE, "host_files")
    for hote in sorted(os.listdir(base)):
        droits = {}
        tsv = os.path.join(droits_dir, hote + ".tsv")
        if os.path.exists(tsv):
            for ligne in open(tsv, encoding="utf-8"):
                p = ligne.rstrip("\n").split("\t")
                if len(p) == 4:
                    droits[p[0]] = p[1:]
        fichiers = []
        racine = os.path.join(base, hote)
        for d, _, noms in os.walk(racine):
            for n in noms:
                local = os.path.join(d, n)
                chemin = "/" + os.path.relpath(local, racine)
                user, groupe, mode = droits.get(chemin, ["root", "root", "644"])
                secret = b"{{ vault_" in open(local, "rb").read()  # modèle Jinja alimenté par le coffre
                fichiers.append((chemin, user, groupe, mode.zfill(4), secret))
        fichiers.sort()
        sortie = os.path.join(ANSIBLE, "host_vars", hote)
        os.makedirs(sortie, exist_ok=True)
        with open(os.path.join(sortie, "fichiers.yml"), "w", encoding="utf-8") as f:
            f.write("---\n# GÉNÉRÉ par iac/tools/generer_host_vars.py — fichiers de configuration relevés sur la VM.\n")
            f.write("# secret: true = modèle Jinja ({{ vault_* }}) rendu avec le coffre (epitacorp-secrets).\n")
            f.write("fichiers_config:\n")
            for chemin, user, groupe, mode, secret in fichiers:
                f.write(f"  - {{ path: \"{chemin}\", owner: {user}, group: {groupe}, mode: \"{mode}\""
                        + (", secret: true" if secret else "") + " }\n")
        print(f"{hote:16} {len(fichiers)} fichiers")


if __name__ == "__main__":
    main()
