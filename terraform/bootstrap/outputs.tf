# Valores que necesitará terraform/lab para configurar su backend S3
output "state_bucket" {
  description = "Bucket S3 donde se guarda el estado de Terraform"
  value       = aws_s3_bucket.tfstate.bucket
}

output "kms_key_arn" {
  description = "ARN de la clave KMS que cifra el estado"
  value       = aws_kms_key.tfstate.arn
}

output "region" {
  value = var.region
}
