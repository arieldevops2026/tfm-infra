#!/usr/bin/env bash
# Abre un túnel de SSM desde tu equipo hasta una herramienta del laboratorio en AWS.
# Ninguna instancia tiene puertos abiertos a Internet: el túnel pasa por AWS Systems Manager.
#
# Uso:  ./tunel.sh grafana      -> http://localhost:18080/grafana
#       ./tunel.sh prometheus   -> http://localhost:9090
#       ./tunel.sh argocd       -> https://localhost:8443
# El túnel queda abierto hasta Ctrl+C. Se pueden abrir varios a la vez, cada uno en su terminal.
#
# Los puertos locales evitan los que suelen estar ocupados (8080 de Jenkins, 9000 de SonarQube).
# Se pueden cambiar con PUERTO_LOCAL=... ./tunel.sh grafana
set -euo pipefail

HERRAMIENTA="${1:-}"
AQUI="$(cd "$(dirname "$0")" && pwd)"
ID="$(terraform -chdir="$AQUI/../terraform/lab" output -raw k3s_instance_id)"

# IP interna (ClusterIP) de un Service de Kubernetes: la instancia puede alcanzarla directamente
cluster_ip() {
  "$AQUI/remoto.sh" k3s "kubectl -n $1 get svc $2 -o jsonpath='{.spec.clusterIP}'" | tr -d '\r\n '
}

case "$HERRAMIENTA" in
  grafana)
    # Grafana se sirve a través de Traefik, que escucha en el puerto 80 de la instancia
    LOCAL="${PUERTO_LOCAL:-18080}"
    echo "Grafana en http://localhost:${LOCAL}/grafana  (Ctrl+C para cerrar)"
    exec aws ssm start-session --profile tfm --region us-east-1 --target "$ID" \
      --document-name AWS-StartPortForwardingSession \
      --parameters "portNumber=80,localPortNumber=${LOCAL}"
    ;;
  prometheus) NS=observability; SVC=prometheus;    REMOTO=9090; LOCAL="${PUERTO_LOCAL:-9090}"; URL="http://localhost:${LOCAL}" ;;
  argocd)     NS=argocd;        SVC=argocd-server; REMOTO=443;  LOCAL="${PUERTO_LOCAL:-8443}"; URL="https://localhost:${LOCAL}" ;;
  *)
    echo "Uso: $0 grafana|prometheus|argocd" >&2
    exit 2
    ;;
esac

IP="$(cluster_ip "$NS" "$SVC")"
if [ -z "$IP" ]; then
  echo "No se encontró el Service $SVC en el namespace $NS" >&2
  exit 1
fi
echo "$HERRAMIENTA en $URL  (Ctrl+C para cerrar)"
exec aws ssm start-session --profile tfm --region us-east-1 --target "$ID" \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "host=${IP},portNumber=${REMOTO},localPortNumber=${LOCAL}"
