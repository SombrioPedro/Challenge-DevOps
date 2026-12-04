# ---------- Papel da Lambda: logs + acesso só à própria tabela ----------
data "aws_iam_policy_document" "lambda_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${local.name}-api"
  assume_role_policy = data.aws_iam_policy_document.lambda_trust.json
}

resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "aws_iam_policy_document" "lambda_dynamodb" {
  statement {
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:Scan",
    ]
    resources = [aws_dynamodb_table.tasks.arn]
  }

  # Envio dos traces ao X-Ray (estas ações não aceitam restrição por recurso).
  statement {
    actions   = ["xray:PutTraceSegments", "xray:PutTelemetryRecords"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  name   = "dynamodb-tasks"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda_dynamodb.json
}

# Grupo de logs criado pelo Terraform para controlar a retenção
# (sem isso, a Lambda cria um que guarda tudo para sempre).
resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${local.name}-api"
  retention_in_days = 14
}

# ---------- A função ----------
resource "aws_lambda_function" "api" {
  function_name = "${local.name}-api"
  role          = aws_iam_role.lambda.arn
  package_type  = "Image"
  image_uri     = var.image_uri
  architectures = ["x86_64"] # mesma arquitetura em que o GitHub Actions gera a imagem
  memory_size   = 512
  timeout       = 10
  publish       = true # cada mudança vira uma versão numerada (base do rollback)

  # X-Ray: cada invocação vira um trace (tempo de inicialização, execução e erros).
  tracing_config {
    mode = "Active"
  }

  environment {
    variables = {
      APP_ENV    = var.env
      TABLE_NAME = aws_dynamodb_table.tasks.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.lambda_logs]

  # O Terraform cuida da ESTRUTURA; a pipeline cuida de QUAL imagem está no ar.
  # Sem isto, o próximo `terraform apply` desfaria o último deploy.
  lifecycle {
    ignore_changes = [image_uri]
  }
}

# Alias "live": é ele que o API Gateway chama. Deploy e rollback = mover o alias
# para outra versão (em segundos, sem rebuild).
resource "aws_lambda_alias" "live" {
  name             = "live"
  function_name    = aws_lambda_function.api.function_name
  function_version = aws_lambda_function.api.version

  lifecycle {
    ignore_changes = [function_version, routing_config]
  }
}
