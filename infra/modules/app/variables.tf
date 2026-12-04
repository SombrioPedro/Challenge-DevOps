variable "env" {
  description = "Nome do ambiente (homolog ou prod)."
  type        = string

  validation {
    condition     = contains(["homolog", "prod"], var.env)
    error_message = "env deve ser homolog ou prod."
  }
}

variable "image_uri" {
  description = "Imagem do backend no ECR usada na CRIAÇÃO da Lambda. Depois, quem troca a imagem é a pipeline."
  type        = string
}

variable "alert_email" {
  description = "E-mail que recebe os alarmes. Vazio = alarmes sem assinatura de e-mail."
  type        = string
  default     = ""
}

locals {
  name = "pedros-tasks-${var.env}"
}
