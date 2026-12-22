#!/usr/bin/env bash
# EpitaCorp — point d'entrée de l'Infrastructure as Code (Terraform + Ansible).
#
#   ./deploy.sh generate-secrets --output DIR            coffre NEUF + fiches de remise (mode fresh)
#   ./deploy.sh --mode restore --scope SCOPE [options]   reconstruire à l'identique (secrets actuels + PBS)
#   ./deploy.sh --mode fresh   --scope SCOPE [options]   déployer une entreprise neuve sur un nouveau serveur
#
# SCOPE : all | zone:<dmz|core|metier|ia|data|users|windows> | vm:<NOM-VM>   (noms de ansible/inventory/hosts.yml)
# Options :
#   --secrets DIR      dossier des secrets (défaut : ../epitacorp-secrets) ; contient ansible/vault.yml
#   --check            simulation : terraform plan + ansible --check --diff, rien n'est modifié
#   --skip-terraform   ne pas toucher aux VM (configuration seulement)
#   --yes              ne pas demander de confirmation
# Variables d'environnement : PROXMOX_VE_ENDPOINT (https://<hôte>:8006/), PROXMOX_SSH (alias SSH de l'hôte,
#   défaut root@<hôte de l'endpoint>), ANSIBLE_VAULT_PASSWORD_FILE (défaut ~/.epitacorp-vault-pass).
set -euo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
MODE="" SCOPE="" SECRETS="$ICI/../epitacorp-secrets" CHECK=0 SKIP_TF=0 YES=0
export ANSIBLE_VAULT_PASSWORD_FILE="${ANSIBLE_VAULT_PASSWORD_FILE:-$HOME/.epitacorp-vault-pass}"

die() { echo "Erreur : $*" >&2; exit 1; }
usage() { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

if [[ "${1:-}" == "generate-secrets" ]]; then
  shift; exec python3 "$ICI/tools/generate_secrets.py" "$@"
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="$2"; shift 2 ;;
    --scope) SCOPE="$2"; shift 2 ;;
    --secrets) SECRETS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    --skip-terraform) SKIP_TF=1; shift ;;
    --yes) YES=1; shift ;;
    -h|--help) usage ;;
    *) echo "Option inconnue : $1" >&2; usage 1 ;;
  esac
done
[[ "$MODE" == "restore" || "$MODE" == "fresh" ]] || die "--mode restore|fresh obligatoire"
[[ -n "$SCOPE" ]] || die "--scope all|zone:<nom>|vm:<nom> obligatoire"
VAULT="$SECRETS/ansible/vault.yml"
[[ -f "$VAULT" ]] || die "coffre absent : $VAULT (mode fresh : lancer d'abord ./deploy.sh generate-secrets --output $SECRETS)"
[[ -f "$ANSIBLE_VAULT_PASSWORD_FILE" ]] || die "mot de passe du coffre absent : $ANSIBLE_VAULT_PASSWORD_FILE"

# --- Périmètre : liste des VM (noms d'inventaire) ----------------------------------------------
cd "$ICI/ansible"
case "$SCOPE" in
  all)      LIMIT="all:!proxmox" ;;
  zone:*)   LIMIT="${SCOPE#zone:}" ;;
  vm:*)     LIMIT="${SCOPE#vm:}" ;;
  *) die "scope invalide : $SCOPE" ;;
esac
mapfile -t VMS < <(ansible-inventory --graph "$LIMIT" 2>/dev/null | sed -n 's/^.*--\([A-Z][A-Z0-9-]*\)$/\1/p' | sort -u)
[[ "${SCOPE}" == "all" ]] && VMS+=("GW-OPNSENSE-01")
[[ ${#VMS[@]} -gt 0 ]] || die "aucune VM pour le périmètre $SCOPE"
echo "Mode : $MODE   Périmètre : $SCOPE   VM : ${VMS[*]}"
[[ $CHECK -eq 1 ]] && echo "(simulation : aucune modification)"

# Lecture d'une valeur du coffre (jamais affichée).
coffre() { ansible-vault view "$VAULT" </dev/null 2>/dev/null | python3 -c "import sys,yaml,json; v=yaml.safe_load(sys.stdin).get('$1'); print(json.dumps(v) if isinstance(v,(dict,list)) else (v or ''))"; }
if grep -q "<provide:" <(ansible-vault view "$VAULT" </dev/null 2>/dev/null); then
  echo "Attention : des valeurs restent « <provide:…> » dans le coffre (voir A_FOURNIR.txt) ; les fichiers qui en dépendent seront sautés."
fi
if [[ $YES -eq 0 && $CHECK -eq 0 ]]; then
  read -r -p "Continuer ? [o/N] " r; [[ "$r" =~ ^[oOyY]$ ]] || exit 1
fi

# --- 1. Machines virtuelles ---------------------------------------------------------------------
HOTE_URL="${PROXMOX_VE_ENDPOINT:-}"
if [[ $SKIP_TF -eq 0 ]]; then
  [[ -n "$HOTE_URL" ]] || die "PROXMOX_VE_ENDPOINT non défini (ex. https://192.0.2.10:8006/)"
  HOTE="$(echo "$HOTE_URL" | sed -E 's#^https?://([^:/]+).*#\1#')"
  SSH_PVE="${PROXMOX_SSH:-root@$HOTE}"
  export PROXMOX_VE_USERNAME="${PROXMOX_VE_USERNAME:-root@pam}"
  export PROXMOX_VE_PASSWORD="${PROXMOX_VE_PASSWORD:-$(coffre vault_proxmox_root_password)}"
  export PROXMOX_VE_SSH_PASSWORD="$PROXMOX_VE_PASSWORD"
  export TF_VAR_proxmox_ssh_address="$HOTE" TF_VAR_reconstruction=true
  if [[ "$MODE" == "fresh" ]]; then
    export TF_VAR_vierge=true          # modèles construits par Terraform, rien d'existant importé
  elif ! ssh "$SSH_PVE" "qm status 9000 && qm status 9001" >/dev/null 2>&1; then
    export TF_VAR_construire_modeles=true   # modèles perdus : Terraform les reconstruit
  fi
  export TF_VAR_cloudinit_passwd_hashes="$(coffre vault_cloudinit_passwd_hashes)"

  if [[ "$MODE" == "restore" ]]; then
    # Restauration : chaque VM absente est restaurée depuis sa dernière sauvegarde PBS (stockage pbs-data).
    for vm in "${VMS[@]}"; do
      id="$(grep -A2 "\"$vm\" = {" "$ICI/terraform/vms.tf" | sed -n 's/.*vm_id *= *\([0-9]*\).*/\1/p' | head -1)"
      [[ -n "$id" ]] || continue
      if ssh "$SSH_PVE" "qm status $id" >/dev/null 2>&1; then echo "$vm ($id) : présente"; continue; fi
      vol="$(ssh "$SSH_PVE" "pvesm list pbs-data --vmid $id 2>/dev/null | awk 'NR>1{print \$1}' | sort | tail -1")"
      if [[ -z "$vol" ]]; then echo "$vm ($id) : aucune sauvegarde PBS, recréée par Terraform"; continue; fi
      echo "$vm ($id) : restauration de $vol"
      [[ $CHECK -eq 1 ]] || ssh "$SSH_PVE" "qmrestore '$vol' $id --storage \${STOCKAGE:-nvme-data} && qm start $id"
    done
  fi

  cd "$ICI/terraform"
  terraform init -input=false >/dev/null
  CIBLES=(); for vm in "${VMS[@]}"; do CIBLES+=("-target=proxmox_virtual_environment_vm.vm[\"$vm\"]"); done
  CIBLES+=("-target=proxmox_virtual_environment_file.cloud_init" "-target=proxmox_virtual_environment_vm.modele")
  if [[ $CHECK -eq 1 ]]; then terraform plan -input=false "${CIBLES[@]}"
  else terraform apply -input=false "${CIBLES[@]}" $([[ $YES -eq 1 ]] && echo -auto-approve); fi
  cd "$ICI/ansible"
fi

# --- 2. Configuration -------------------------------------------------------------------------
OPTS=(-e "@$VAULT"); [[ $CHECK -eq 1 ]] && OPTS+=(--check --diff)
if [[ "$MODE" == "fresh" ]]; then
  # Contenu neuf : annuaire AD depuis files/ad/annuaire.json (mots de passe initiaux uniques), royaume Keycloak.
  if printf '%s\n' "${VMS[@]}" | grep -q '^CORE-AD-'; then
    ansible-playbook playbooks/windows_ad.yml --limit "$LIMIT" "${OPTS[@]}"
  fi
  ansible-playbook playbooks/fresh_init.yml --limit "$LIMIT" "${OPTS[@]}"
fi
ansible-playbook playbooks/site.yml --limit "$LIMIT:&linux" "${OPTS[@]}"

echo
echo "Terminé ($MODE, $SCOPE)."
if [[ "$MODE" == "restore" ]]; then
  echo "Données : les VM restaurées depuis PBS ont leurs données. Pour une VM recréée vide, voir les notes « étape manuelle » ci-dessus."
else
  echo "Fiches de remise des employés : $SECRETS/remise/ (une par personne, à distribuer puis détruire)."
fi
