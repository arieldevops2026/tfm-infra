# Versiones fijadas para que el resultado sea reproducible.
terraform {
  # use_lockfile (bloqueo del estado en S3 sin DynamoDB) requiere Terraform 1.10 o superior
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.74"
    }
  }

  # El bootstrap guarda su estado en local (terraform.tfstate, ignorado por Git):
  # no puede usar el bucket S3 porque es justo lo que crea.
}
