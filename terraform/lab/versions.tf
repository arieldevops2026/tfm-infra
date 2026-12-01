terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.74"
    }
  }

  # El estado se guarda en el bucket creado por terraform/bootstrap.
  # Aquí no se pueden usar variables: los valores deben ser literales.
  backend "s3" {
    bucket       = "tfm-tfstate-893721683450"
    key          = "lab/terraform.tfstate"
    region       = "us-east-1"
    profile      = "tfm"
    encrypt      = true
    kms_key_id   = "alias/tfm-tfstate"
    use_lockfile = true # bloqueo del estado con un archivo .tflock en el propio bucket (sin DynamoDB)
  }
}
