# Dashboard só em produção: cada dashboard acima da cota grátis da conta custa ~US$ 3/mês,
# e a conta é compartilhada com a turma.
locals {
  widget = { view = "timeSeries", region = "us-east-1", period = 60 }
}

resource "aws_cloudwatch_dashboard" "main" {
  count          = var.env == "prod" ? 1 : 0
  dashboard_name = local.name
  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric", x = 0, y = 0, width = 12, height = 6
        properties = merge(local.widget, {
          title = "Requisições na API", stat = "Sum"
          metrics = [
            ["AWS/ApiGateway", "Count", "ApiId", local.api_id, { label = "total" }],
            ["AWS/ApiGateway", "4xx", "ApiId", local.api_id, { label = "4xx" }],
            ["AWS/ApiGateway", "5xx", "ApiId", local.api_id, { label = "5xx" }],
          ]
        })
      },
      {
        type = "metric", x = 12, y = 0, width = 12, height = 6
        properties = merge(local.widget, {
          title = "Latência da Lambda (ms)"
          metrics = [
            ["AWS/Lambda", "Duration", "FunctionName", local.fn, { stat = "p50", label = "p50" }],
            ["AWS/Lambda", "Duration", "FunctionName", local.fn, { stat = "p95", label = "p95" }],
            ["AWS/Lambda", "Duration", "FunctionName", local.fn, { stat = "p99", label = "p99" }],
          ]
        })
      },
      {
        type = "metric", x = 0, y = 6, width = 12, height = 6
        properties = merge(local.widget, {
          title = "Saúde da Lambda", stat = "Sum"
          metrics = [
            ["AWS/Lambda", "Invocations", "FunctionName", local.fn, { label = "invocações" }],
            ["AWS/Lambda", "Errors", "FunctionName", local.fn, { label = "erros" }],
            ["AWS/Lambda", "Throttles", "FunctionName", local.fn, { label = "throttles" }],
          ]
        })
      },
      {
        type = "metric", x = 12, y = 6, width = 12, height = 6
        properties = merge(local.widget, {
          title = "Negócio: tarefas", stat = "Sum"
          metrics = [
            ["PedrosTasks", "TasksCreated", "Env", var.env, { label = "criadas" }],
            ["PedrosTasks", "TasksCompleted", "Env", var.env, { label = "concluídas" }],
          ]
        })
      },
      {
        type = "alarm", x = 0, y = 12, width = 24, height = 3
        properties = {
          title  = "Alarmes"
          alarms = concat([for a in aws_cloudwatch_metric_alarm.this : a.arn], [aws_cloudwatch_metric_alarm.latency.arn])
        }
      },
    ]
  })
}
