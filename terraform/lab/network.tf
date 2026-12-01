# Red del laboratorio: una VPC con una sola subred pública.
#
# Las instancias tienen IP pública solo para SALIR a internet (descargar K3s, imágenes de
# ghcr.io y hablar con SSM). No se abre ningún puerto de entrada desde internet: lo impiden
# los security groups (security.tf). Se evita un NAT Gateway porque costaría más que la
# propia instancia del clúster.

# Zona de disponibilidad donde existen los dos tipos de instancia
data "aws_ec2_instance_type_offerings" "k3s" {
  location_type = "availability-zone"
  filter {
    name   = "instance-type"
    values = [var.k3s_instance_type]
  }
}

data "aws_ec2_instance_type_offerings" "loadgen" {
  location_type = "availability-zone"
  filter {
    name   = "instance-type"
    values = [var.loadgen_instance_type]
  }
}

locals {
  # Primera zona (orden alfabético) que ofrece ambos tipos: resultado estable entre ejecuciones
  az = sort(setintersection(
    data.aws_ec2_instance_type_offerings.k3s.locations,
    data.aws_ec2_instance_type_offerings.loadgen.locations,
  ))[0]
}

resource "aws_vpc" "lab" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "tfm-vpc" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "tfm-igw" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = local.az
  map_public_ip_on_launch = true
  tags                    = { Name = "tfm-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }

  tags = { Name = "tfm-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
