provider "aws" {
  region  = var.region
  profile = var.aws_profile # perfil del TFM en ~/.aws; nunca "default"

  # Etiquetas que se añaden a todos los recursos: permiten identificar y costear lo del TFM
  default_tags {
    tags = {
      Project   = "tfm"
      ManagedBy = "terraform"
      Stack     = "bootstrap"
    }
  }
}
