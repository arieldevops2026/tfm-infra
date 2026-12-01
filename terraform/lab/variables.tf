variable "region" {
  description = "Región de AWS del laboratorio"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Perfil de ~/.aws con las credenciales del usuario tfm-terraform"
  type        = string
  default     = "tfm"
}

variable "vpc_cidr" {
  description = "Rango de direcciones privadas de la VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Rango de la subred donde viven las dos instancias"
  type        = string
  default     = "10.20.1.0/24"
}

variable "k3s_instance_type" {
  description = "Tipo de la instancia del clúster: CPU fija, sin créditos (ver capítulo 3)"
  type        = string
  default     = "c6i.xlarge"
}

variable "loadgen_instance_type" {
  description = "Tipo de la instancia generadora de carga: aquí la variabilidad de CPU no afecta a lo medido"
  type        = string
  default     = "t3.micro"
}

variable "k3s_root_volume_gb" {
  description = "Tamaño del disco de la instancia del clúster (imágenes, datos de observabilidad)"
  type        = number
  default     = 30
}

variable "k6_version" {
  description = "Versión de k6 que se instala en el generador de carga"
  type        = string
  default     = "2.4.0"
}

variable "k6_deb_sha256" {
  description = "SHA-256 oficial del paquete .deb de k6 (k6-v<versión>-checksums.txt)"
  type        = string
  default     = "25f2817218a45f3d9182e3302b09fb0fc1c138811b1314b36549121f1c79b84f"
}
