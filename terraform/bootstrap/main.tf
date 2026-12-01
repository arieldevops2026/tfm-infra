# Bootstrap: crea el lugar donde Terraform guardará el estado del laboratorio.
# Se aplica una sola vez. El resto de la infraestructura (terraform/lab) usará este bucket.

# Datos de la cuenta en uso: el nombre del bucket incluye el ID de la cuenta
# porque los nombres de bucket son únicos en todo AWS.
data "aws_caller_identity" "current" {}

locals {
  bucket_name = "tfm-tfstate-${data.aws_caller_identity.current.account_id}"
}

# --- Clave KMS propia para cifrar el estado ---------------------------------
# El estado de Terraform puede contener datos sensibles (IDs, IPs, a veces secretos).
resource "aws_kms_key" "tfstate" {
  description             = "Cifrado del estado de Terraform del TFM"
  enable_key_rotation     = true # AWS rota el material de la clave cada año
  deletion_window_in_days = 7    # si se borra, se puede recuperar durante 7 días
}

resource "aws_kms_alias" "tfstate" {
  name          = "alias/tfm-tfstate"
  target_key_id = aws_kms_key.tfstate.key_id
}

# --- Bucket S3 del estado -----------------------------------------------------
resource "aws_s3_bucket" "tfstate" {
  bucket = local.bucket_name

  # Impide que un "terraform destroy" borre el estado por error
  lifecycle {
    prevent_destroy = true
  }
}

# Versionado: cada cambio del estado guarda una versión nueva y permite volver atrás
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Cifrado por defecto con la clave KMS anterior
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tfstate.arn
    }
    bucket_key_enabled = true # reduce las llamadas a KMS y su coste
  }
}

# Bloqueo total de acceso público
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Sin ACL: los permisos se controlan solo con IAM y la política del bucket
resource "aws_s3_bucket_ownership_controls" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Rechaza cualquier acceso que no use HTTPS
resource "aws_s3_bucket_policy" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "SoloHttps"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.tfstate.arn, "${aws_s3_bucket.tfstate.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })

  depends_on = [aws_s3_bucket_public_access_block.tfstate]
}

# Borra las versiones antiguas del estado pasado un tiempo, para no acumular coste
resource "aws_s3_bucket_lifecycle_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    id     = "expira-versiones-antiguas"
    status = "Enabled"
    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.tfstate]
}
