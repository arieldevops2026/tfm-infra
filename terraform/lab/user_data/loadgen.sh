#!/bin/bash
# user_data del generador de carga. Por ahora solo fija el nombre: la herramienta de carga
# (k6 o hey) se añadirá al automatizar los experimentos.
set -euo pipefail
exec > >(tee -a /var/log/tfm-user-data.log) 2>&1

hostnamectl set-hostname tfm-loadgen
echo "user_data terminado"
