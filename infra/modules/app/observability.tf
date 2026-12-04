# ---------- Alarmes: o que acorda alguém ----------
# Sem criptografia KMS: os alarmes do CloudWatch não conseguem publicar num tópico
# criptografado com a chave gerenciada da AWS, só com uma chave própria (US$ 1/mês).
#trivy:ignore:AWS-0095
resource "aws_sns_topic" "alerts" {
  name = "${local.name}-alertas"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email" # a AWS manda um e-mail de confirmação antes de valer
  endpoint  = var.alert_email
}

locals {
  fn     = aws_lambda_function.api.function_name
  api_id = aws_apigatewayv2_api.http.id
  alarms = {
    # nome = [namespace, métrica, dimensões, estatística, limite, pontos que violam / janela, descrição]
    lambda-erros = ["AWS/Lambda", "Errors", tomap({ FunctionName = local.fn }), "Sum", 1, 1, 1,
    "A Lambda lançou erro (exceção ou timeout) no último minuto."]
    api-5xx = ["AWS/ApiGateway", "5xx", tomap({ ApiId = local.api_id }), "Sum", 5, 1, 1,
    "5 ou mais respostas 5xx da API em um minuto."]
    lambda-throttles = ["AWS/Lambda", "Throttles", tomap({ FunctionName = local.fn }), "Sum", 1, 1, 1,
    "A Lambda recusou invocações por limite de concorrência."]
  }
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.alarms

  alarm_name          = "${local.name}-${each.key}"
  alarm_description   = each.value[7]
  namespace           = each.value[0]
  metric_name         = each.value[1]
  dimensions          = each.value[2]
  statistic           = each.value[3]
  threshold           = each.value[4]
  comparison_operator = "GreaterThanOrEqualToThreshold"
  period              = 60
  datapoints_to_alarm = each.value[5]
  evaluation_periods  = each.value[6]
  treat_missing_data  = "notBreaching" # sem tráfego não é problema
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

# Latência: p95 acima de 1 s em 3 dos últimos 5 minutos (usa percentil, não média:
# a média esconde os usuários que esperaram muito).
resource "aws_cloudwatch_metric_alarm" "latency" {
  alarm_name          = "${local.name}-lambda-latencia-p95"
  alarm_description   = "p95 da duração da Lambda acima de 1 s."
  namespace           = "AWS/Lambda"
  metric_name         = "Duration"
  dimensions          = { FunctionName = local.fn }
  extended_statistic  = "p95"
  threshold           = 1000
  comparison_operator = "GreaterThanThreshold"
  period              = 60
  datapoints_to_alarm = 3
  evaluation_periods  = 5
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}
