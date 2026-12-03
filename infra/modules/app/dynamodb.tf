resource "aws_dynamodb_table" "tasks" {
  name         = "${local.name}-tasks"
  billing_mode = "PAY_PER_REQUEST" # paga por requisição: custo ~zero com pouco uso
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  # Backup contínuo (restaura para qualquer segundo dos últimos 35 dias).
  point_in_time_recovery {
    enabled = true
  }

  # Em produção, um `terraform destroy` acidental não apaga os dados.
  deletion_protection_enabled = var.env == "prod"
}
