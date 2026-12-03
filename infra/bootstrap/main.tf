# Stack de bootstrap: roda UMA vez, à mão, com as credenciais do Pedro.
# Cria o que os outros stacks precisam para existir. O state dele fica local de
# propósito (este stack cria o bucket onde os outros guardam o state).

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Project   = "pedros-tasks"
      Stack     = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  prefix  = "pedros-tasks"
  region  = "us-east-1"
  account = data.aws_caller_identity.current.account_id
}

# ---------- State remoto dos ambientes ----------
resource "aws_s3_bucket" "tfstate" {
  bucket = "${local.prefix}-tfstate-${data.aws_caller_identity.current.account_id}"
}

# Versionado: cada apply guarda uma versão do state, e dá para voltar se corromper.
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Aceito: SSE-S3 já criptografa em repouso; KMS próprio custaria US$ 1/mês. Revisitar se houver segredos no state.
#trivy:ignore:AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
