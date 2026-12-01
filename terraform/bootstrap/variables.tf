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

variable "noncurrent_version_days" {
  description = "Días que se conservan las versiones antiguas del estado antes de borrarse"
  type        = number
  default     = 90
}
