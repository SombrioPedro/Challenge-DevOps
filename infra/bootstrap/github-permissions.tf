# O que a pipeline pode fazer na conta. A conta é COMPARTILHADA com a turma, então tudo
# fica preso a recursos com nome "pedros-tasks-*": o repositório não alcança o que é dos colegas.
# Os curingas por serviço (ex.: "dynamodb:*") valem só para esses recursos.
#trivy:ignore:AWS-0057
data "aws_iam_policy_document" "github_deploy" {
  statement {
    sid       = "Identidade"
    actions   = ["sts:GetCallerIdentity"]
    resources = ["*"]
  }

  statement {
    sid       = "StateDoTerraform"
    actions   = ["s3:ListBucket", "s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [aws_s3_bucket.tfstate.arn, "${aws_s3_bucket.tfstate.arn}/*"]
  }

  statement {
    sid = "BucketsDoSite"
    actions = [
      "s3:CreateBucket", "s3:DeleteBucket", "s3:DeleteBucketPolicy",
      "s3:Get*", "s3:List*", "s3:Put*", "s3:DeleteObject", "s3:DeleteObjectVersion",
    ]
    resources = ["arn:aws:s3:::${local.prefix}-*-web-*", "arn:aws:s3:::${local.prefix}-*-web-*/*"]
  }

  statement {
    sid       = "DynamoDB"
    actions   = ["dynamodb:*"]
    resources = ["arn:aws:dynamodb:${local.region}:${local.account}:table/${local.prefix}-*"]
  }

  statement {
    sid       = "Lambda"
    actions   = ["lambda:*"]
    resources = ["arn:aws:lambda:${local.region}:${local.account}:function:${local.prefix}-*"]
  }

  statement {
    sid       = "ImagensNoECR"
    actions   = ["ecr:*"]
    resources = [aws_ecr_repository.backend.arn]
  }

  statement {
    sid       = "LoginNoECR"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid       = "Logs"
    actions   = ["logs:*"]
    resources = ["arn:aws:logs:${local.region}:${local.account}:log-group:/aws/lambda/${local.prefix}-*"]
  }

  statement {
    sid       = "LogsListar"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }

  # Papéis das Lambdas: só os que terminam em "-api" (o próprio papel do GitHub,
  # "pedros-tasks-github-deploy", fica de fora: a pipeline não pode se dar mais permissão).
  statement {
    sid = "PapeisDasLambdas"
    actions = [
      "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:TagRole", "iam:UntagRole",
      "iam:UpdateAssumeRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole", "iam:PutRolePolicy", "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
    ]
    resources = ["arn:aws:iam::${local.account}:role/${local.prefix}-*-api"]
  }

  # Política gerenciada: só a de logs básicos da Lambda pode ser anexada.
  statement {
    sid       = "PoliticaGerenciadaDasLambdas"
    actions   = ["iam:AttachRolePolicy", "iam:DetachRolePolicy"]
    resources = ["arn:aws:iam::${local.account}:role/${local.prefix}-*-api"]
    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"
      values   = ["arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"]
    }
  }

  statement {
    sid       = "EntregarPapelParaLambda"
    actions   = ["iam:PassRole"]
    resources = ["arn:aws:iam::${local.account}:role/${local.prefix}-*-api"]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }

  # API Gateway e CloudFront identificam recursos por ID gerado (não por nome),
  # então não dá para prender ao prefixo. Risco aceito e documentado no README.
  statement {
    sid     = "ApiGateway"
    actions = ["apigateway:*"]
    resources = [
      "arn:aws:apigateway:${local.region}::/apis",
      "arn:aws:apigateway:${local.region}::/apis/*",
      "arn:aws:apigateway:${local.region}::/tags/*",
    ]
  }

  statement {
    sid       = "CloudFront"
    actions   = ["cloudfront:*"]
    resources = ["*"]
  }

  # Observabilidade: alarmes, dashboard e tópico de alertas, só com o prefixo do projeto.
  statement {
    sid = "AlarmesEDashboard"
    actions = [
      "cloudwatch:PutMetricAlarm", "cloudwatch:DeleteAlarms", "cloudwatch:DescribeAlarms",
      "cloudwatch:TagResource", "cloudwatch:UntagResource", "cloudwatch:ListTagsForResource",
      "cloudwatch:PutDashboard", "cloudwatch:GetDashboard", "cloudwatch:DeleteDashboards",
    ]
    resources = [
      "arn:aws:cloudwatch:${local.region}:${local.account}:alarm:${local.prefix}-*",
      "arn:aws:cloudwatch::${local.account}:dashboard/${local.prefix}-*",
    ]
  }

  statement {
    sid       = "AlarmesListar"
    actions   = ["cloudwatch:DescribeAlarms"]
    resources = ["*"]
  }

  statement {
    sid       = "TopicoDeAlertas"
    actions   = ["sns:*"]
    resources = ["arn:aws:sns:${local.region}:${local.account}:${local.prefix}-*"]
  }
}
