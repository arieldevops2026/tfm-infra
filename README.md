# tfm-infra

Infraestructura del TFM *Diseño y evaluación de una plataforma GitOps con entrega progresiva gobernada por SLO y telemetría OpenTelemetry para microservicios en Kubernetes* (UNIR, Máster en DevOps).

Crea el clúster y lo deja listo para que Argo CD despliegue todo lo demás desde [`tfm-gitops`](https://github.com/arieldevops2026/tfm-gitops).

## Estructura

```text
vagrant/
├── Vagrantfile               # VM local: Ubuntu 24.04, 4 vCPU, 8 GiB (igual que una c6i.xlarge), IP 192.168.56.20
└── scripts/
    ├── install-k3s.sh        # K3s de un nodo con versión fijada (incluye Traefik)
    ├── bootstrap.sh          # Argo CD, Argo Rollouts, Secret de Grafana y Applications
    ├── cambiar-escenario.sh  # cambia ms-orders entre los escenarios B0, B1 y B2
    └── generar-trafico.sh    # tráfico continuo contra ms-orders
terraform/
├── iam/                      # política IAM del usuario tfm-terraform (mínimo privilegio)
├── bootstrap/                # bucket S3 + clave KMS del estado (se aplica una sola vez)
└── lab/                      # VPC, security groups, rol SSM, EC2 K3s (c6i.xlarge) y generador (t3.micro)
aws/
├── remoto.sh                 # ejecuta una orden en una instancia por SSM (sin SSH)
└── tunel.sh                  # túneles por SSM a Grafana, Prometheus y Argo CD
carga/
└── carga.js                  # carga de k6 a tasa constante contra ms-orders
```

`install-k3s.sh`, `bootstrap.sh` y `cambiar-escenario.sh` no dependen de Vagrant: la EC2 usa los mismos.

## Levantar el laboratorio local

Requisitos: VirtualBox 7.2.8 o superior (soporta el kernel 7.0) y Vagrant.

La carpeta `tfm-infra` debe estar junto a los demás repositorios (`tfm-gitops`, `tfm-ms-*`), porque la VM monta la carpeta que los contiene en `/tfm`.

```bash
cd vagrant
vagrant up
```

Tarda varios minutos: instala K3s, Argo CD y Argo Rollouts, y Argo CD descarga y despliega los microservicios y la observabilidad. Al final imprime las contraseñas de Grafana y de Argo CD.

| Qué | Dónde |
|---|---|
| ms-orders | `http://192.168.56.20/api/v1/orders/create` |
| Grafana | `http://192.168.56.20/grafana` (usuario `admin`) |
| Argo CD | `https://192.168.56.20:8080` (usuario `admin`), con port-forward abierto: `vagrant ssh -c "kubectl -n argocd port-forward --address 0.0.0.0 svc/argocd-server 8080:443"` |

Las contraseñas se pueden volver a leer:

```bash
vagrant ssh -c "kubectl -n observability get secret grafana-admin -o jsonpath='{.data.password}' | base64 -d; echo"
vagrant ssh -c "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
```

## Uso diario

```bash
vagrant halt      # apagar antes de apagar el equipo
vagrant up        # volver a encender (no reinstala nada)
vagrant destroy   # borrar la VM; el siguiente "vagrant up" la recrea desde cero
```

Los datos de Prometheus, Tempo, Loki y Grafana son efímeros: se pierden al reiniciar la VM.

## Escenarios y tráfico

```bash
cd vagrant/scripts
./generar-trafico.sh 20        # 20 peticiones/s (Ctrl+C para parar)
./cambiar-escenario.sh b1      # b0, b1 o b2
```

`cambiar-escenario.sh` se puede ejecutar desde el equipo: entra solo en la VM. Solo actúa si la máquina se llama `tfm-k3s`, para no usar nunca otro clúster por error. Cambiar de escenario corta `ms-orders` unos segundos: se hace entre experimentos, no durante uno.

## Laboratorio en AWS

Requisitos: perfil `tfm` en `~/.aws` (usuario IAM `tfm-terraform` con `terraform/iam/tfm-terraform-policy.json`), Terraform 1.10 o superior y `session-manager-plugin`.

**Una sola vez**, el bootstrap crea el bucket S3 y la clave KMS donde se guarda el estado del laboratorio (versionado, cifrado, sin acceso público, solo HTTPS). Su propio estado queda en local y no se sube a Git:

```bash
cd terraform/bootstrap
terraform apply
```

**En cada sesión de trabajo**, el laboratorio se crea y se destruye. Su estado vive en el bucket, con bloqueo (`use_lockfile`), así que destruirlo no borra el estado ni el bucket:

```bash
cd terraform/lab
terraform plan -out=lab.tfplan
terraform apply lab.tfplan      # ~1 min; la instalación dentro de la EC2 tarda ~3 min más
terraform destroy               # al terminar cada sesión: la EC2 cobra mientras existe
```

Ninguna instancia acepta conexiones desde Internet. Todo se hace por AWS Systems Manager:

```bash
cd aws
./remoto.sh k3s 'kubectl -n argocd get applications'     # orden en el clúster
./remoto.sh k3s 'cambiar-escenario b0'                   # b0, b1 o b2
./remoto.sh loadgen 'setsid nohup carga 20 15m > /tmp/carga.log 2>&1 < /dev/null &'   # carga en segundo plano

./tunel.sh grafana      # http://localhost:18080/grafana
./tunel.sh prometheus   # http://localhost:9090
./tunel.sh argocd       # https://localhost:8443
```

`carga RATE DURACIÓN` usa k6 a tasa constante y guarda su resumen (latencias del cliente, peticiones fallidas) en `/opt/tfm/resultados/` del generador.

Contraseñas (cambian en cada `apply`):

```bash
./remoto.sh k3s "kubectl -n observability get secret grafana-admin -o jsonpath='{.data.password}' | base64 -d; echo"
./remoto.sh k3s "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
```

## Versiones fijadas

| Componente | Versión | Dónde se fija |
|---|---|---|
| K3s | v1.36.6+k3s1 | `install-k3s.sh` |
| Argo CD | v3.6.2 | `bootstrap.sh` |
| Argo Rollouts | v1.10.2 | `bootstrap.sh` |
| Proveedor AWS de Terraform | ~> 6.74 | `terraform/*/versions.tf` y `.terraform.lock.hcl` |
| k6 | 2.4.0 (con SHA-256) | `terraform/lab/variables.tf` |
