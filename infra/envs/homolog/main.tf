terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # O nome do bucket (tem o ID da conta) entra no `terraform init`:
  #   terraform init -backend-config="bucket=<output tfstate_bucket do bootstrap>"
  backend "s3" {
    key          = "homolog.tfstate"
    region       = "us-east-1"
    use_lockfile = true # lock nativo no S3 (Terraform >= 1.10), sem tabela no DynamoDB
    encrypt      = true
  }
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Project   = "pedros-tasks"
      Env       = "homolog"
      ManagedBy = "terraform"
    }
  }
}

variable "image_uri" {
  type = string
}

variable "alert_email" {
  type    = string
  default = ""
}

module "app" {
  source      = "../../modules/app"
  env         = "homolog"
  image_uri   = var.image_uri
  alert_email = var.alert_email
}

output "app" {
  value = module.app
}
