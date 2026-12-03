variable "alert_email" {
  description = "E-mail que recebe os alertas de orçamento."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Limite mensal de gasto, em dólares."
  type        = string
  default     = "5"
}

variable "github_repo" {
  description = "Repositório (dono/nome) autorizado a assumir o papel de deploy."
  type        = string
  default     = "SombrioPedro/Challenge-DevOps"
}
