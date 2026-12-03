# Infraestrutura (Terraform)

```
infra/
├── bootstrap/        # roda 1x, à mão: bucket do state, ECR, OIDC do GitHub, alerta de custo
├── modules/app/      # DynamoDB, Lambda (+ alias live), API Gateway HTTP, S3 + CloudFront
└── envs/
    ├── homolog/      # state: s3://<bucket>/homolog.tfstate
    └── prod/         # state: s3://<bucket>/prod.tfstate
```

## Primeira subida (uma vez só)

Pré-requisito: `aws configure` com um usuário da sua conta (região `us-east-1`).

```bash
# 1. Bootstrap (state local, de propósito)
cd infra/bootstrap
terraform init
terraform apply -var="alert_email=SEU_EMAIL"
# Anote os outputs: tfstate_bucket, ecr_repository_url, github_deploy_role_arn
# Confirme o e-mail de inscrição que a AWS envia para o alerta de orçamento.

# 2. Primeira imagem no ECR (a Lambda precisa de uma imagem para ser criada)
aws ecr get-login-password | docker login --username AWS --password-stdin <ecr_repository_url sem /pedros-tasks-backend>
docker build -t <ecr_repository_url>:bootstrap apps/backend-node
docker push <ecr_repository_url>:bootstrap

# 3. Ambiente
cd infra/envs/homolog
terraform init -backend-config="bucket=<tfstate_bucket>"
terraform apply -var="image_uri=<ecr_repository_url>:bootstrap"
```

Depois disso, quem atualiza a imagem da Lambda e os arquivos do site é a pipeline.
O Terraform ignora a imagem de propósito (`ignore_changes = [image_uri]`), para um
`apply` não desfazer o último deploy.

## Exceções de segurança aceitas (Trivy)

| Regra                      | Onde       | Motivo                                                       |
| -------------------------- | ---------- | ------------------------------------------------------------ |
| AWS-0011 (sem WAF)         | CloudFront | ~US$ 5/mês; proteção atual é o throttling do API Gateway     |
| AWS-0132 (sem KMS próprio) | buckets S3 | SSE-S3 já criptografa; KMS próprio custa US$ 1/mês por chave |

Cada exceção está marcada no código com `#trivy:ignore:<regra>` e a justificativa ao lado.

## Atalhos conhecidos

- Papel do GitHub com `AdministratorAccess` (o Terraform cria IAM, CloudFront etc.).
  Restringir quando a infraestrutura estabilizar.
- Sem domínio próprio: o endereço é o `*.cloudfront.net` gerado.
