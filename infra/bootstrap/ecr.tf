# Um repositório de imagens para todos os ambientes: a MESMA imagem (mesma tag/commit)
# é promovida de homolog para prod.
resource "aws_ecr_repository" "backend" {
  name = "${local.prefix}-backend"

  # Imutável: uma tag publicada nunca muda de conteúdo (rollback confiável).
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

# Guarda só as 20 imagens mais recentes (custo de armazenamento sob controle).
resource "aws_ecr_lifecycle_policy" "backend" {
  repository = aws_ecr_repository.backend.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Manter as 20 imagens mais recentes"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 20
      }
      action = { type = "expire" }
    }]
  })
}
