# Las dos instancias del laboratorio.

# Ubuntu 24.04 oficial de Canonical (trae el agente de SSM instalado)
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# --- Instancia del clúster: K3s y toda la plataforma ----------------------------
resource "aws_instance" "k3s" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.k3s_instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.k3s.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_ssm.name

  # Los mismos scripts que usa la VM de Vagrant (ver user_data/k3s.sh.tftpl)
  user_data = templatefile("${path.module}/user_data/k3s.sh.tftpl", {
    install_k3s_b64       = filebase64("${path.module}/../../vagrant/scripts/install-k3s.sh")
    bootstrap_b64         = filebase64("${path.module}/../../vagrant/scripts/bootstrap.sh")
    cambiar_escenario_b64 = filebase64("${path.module}/../../vagrant/scripts/cambiar-escenario.sh")
  })
  # Si cambian los scripts, se recrea la instancia: así siempre refleja el código
  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = var.k3s_root_volume_gb
    encrypted   = true
  }

  # IMDSv2 obligatorio: protege las credenciales del rol frente a ataques SSRF
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  tags = { Name = "tfm-k3s" }

  # Una AMI más nueva de Ubuntu no debe recrear la instancia en cada apply
  lifecycle {
    ignore_changes = [ami]
  }
}

# --- Instancia generadora de carga ----------------------------------------------
resource "aws_instance" "loadgen" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.loadgen_instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.loadgen.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_ssm.name

  # Instala el generador de tráfico apuntando a la IP privada del clúster.
  # Si el clúster se recrea (cambia su IP), también se recrea el generador.
  user_data = templatefile("${path.module}/user_data/loadgen.sh.tftpl", {
    generar_trafico_b64 = filebase64("${path.module}/../../vagrant/scripts/generar-trafico.sh")
    carga_js_b64        = filebase64("${path.module}/../../carga/carga.js")
    k6_version          = var.k6_version
    k6_deb_sha256       = var.k6_deb_sha256
    k3s_private_ip      = aws_instance.k3s.private_ip
  })
  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  tags = { Name = "tfm-loadgen" }

  lifecycle {
    ignore_changes = [ami]
  }
}
