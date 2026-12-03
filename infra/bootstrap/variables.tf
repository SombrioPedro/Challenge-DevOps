variable "github_repo" {
  description = <<-EOT
    Repositório autorizado a assumir o papel de deploy, no formato que o GitHub envia no
    campo "sub" do token OIDC: dono@ID/repositório@ID. Os IDs numéricos nunca se repetem:
    um repositório apagado e recriado com o mesmo nome NÃO herda o acesso.
    (Formato confirmado no CloudTrail da conta.)
  EOT
  type        = string
  default     = "SombrioPedro@118392184/Challenge-DevOps@1478595079"
}
