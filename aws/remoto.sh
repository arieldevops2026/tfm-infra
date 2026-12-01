#!/usr/bin/env bash
# Ejecuta una orden en una instancia del laboratorio en AWS por SSM, sin terminal interactiva,
# y muestra su salida. No necesita SSH ni puertos abiertos.
#
# Uso:  ./remoto.sh k3s     'kubectl -n tfm get pods'
#       ./remoto.sh loadgen 'carga 20 1m'
set -euo pipefail

DESTINO="${1:-}"
ORDEN="${2:-}"
if [ -z "$DESTINO" ] || [ -z "$ORDEN" ]; then
  echo "Uso: $0 k3s|loadgen '<orden>'" >&2
  exit 2
fi

LAB_DIR="$(cd "$(dirname "$0")/../terraform/lab" && pwd)"
case "$DESTINO" in
  k3s)     ID="$(terraform -chdir="$LAB_DIR" output -raw k3s_instance_id)" ;;
  loadgen) ID="$(terraform -chdir="$LAB_DIR" output -raw loadgen_instance_id)" ;;
  *) echo "Destino desconocido: $DESTINO (usa k3s o loadgen)" >&2; exit 2 ;;
esac

# El documento de SSM ejecuta la orden sin shell: se envuelve en "bash -c" para poder usar
# tuberías y ";". Se codifica en JSON para que comillas y espacios lleguen intactos.
PARAMS="$(python3 -c 'import json,shlex,sys; print(json.dumps({"command":["bash -c " + shlex.quote(sys.argv[1])]}))' "$ORDEN")"

aws ssm start-session --profile tfm --region us-east-1 --target "$ID" \
  --document-name AWS-StartNonInteractiveCommand --parameters "$PARAMS" \
  | sed -e '/^Starting session with SessionId/d' -e '/^Exiting session with sessionId/d' -e '/^$/d'
