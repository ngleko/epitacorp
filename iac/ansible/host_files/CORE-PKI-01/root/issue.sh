set -e
CN=$1; shift; SANS=""; for s in "$@"; do SANS="$SANS --san $s"; done
D=/root/issued; mkdir -p $D; chmod 700 $D
step ca certificate "$CN" $D/$CN.crt $D/$CN.key --provisioner servers-1y --provisioner-password-file /etc/step-ca/servers-provisioner.pass --ca-url https://10.0.20.12 --root /etc/step-ca/certs/root_ca.crt --not-after 8760h $SANS --force >/dev/null 2>&1
step certificate inspect $D/$CN.crt --short
