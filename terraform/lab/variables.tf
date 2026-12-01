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
