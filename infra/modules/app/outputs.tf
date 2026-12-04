# Usados pela pipeline de deploy (pegos com `terraform output -raw <nome>`).
output "url" {
  description = "Endereço público da aplicação."
  value       = "https://${aws_cloudfront_distribution.main.domain_name}"
}

output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.main.id
}

output "web_bucket" {
  value = aws_s3_bucket.web.bucket
}

output "lambda_function_name" {
  value = aws_lambda_function.api.function_name
}

output "lambda_alias" {
  value = aws_lambda_alias.live.name
}

output "dynamodb_table" {
  value = aws_dynamodb_table.tasks.name
}

output "dashboard_url" {
  value = var.env == "prod" ? "https://us-east-1.console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards/dashboard/${local.name}" : null
}
