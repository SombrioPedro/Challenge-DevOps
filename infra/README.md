# Infraestrutura (Terraform)

```
infra/
├── bootstrap/        # roda 1x, à mão: bucket do state, ECR, papel do GitHub (OIDC)
├── modules/app/      # DynamoDB, Lambda (+ alias live), API Gateway HTTP, S3 + CloudFront
└── envs/
    ├── homolog/      # state: s3://<bucket>/homolog.tfstate
    └── prod/         # state: s3://<bucket>/prod.tfstate
```

## Conta da AWS

Conta **compartilhada** do curso (`794196173640`, us-east-1). Consequências:

- Todo recurso começa com `pedros-tasks-`, e o papel do GitHub só alcança recursos com esse nome.
- O provedor OIDC do GitHub (`token.actions.githubusercontent.com`) já existia na conta e é
  só **referenciado** (`data`), nunca criado ou apagado por este projeto.
- Sem alerta de orçamento: ele mediria o gasto da turma inteira, não só o deste projeto.
  O custo é acompanhado pelas tags `Project=pedros-tasks` no Cost Explorer.

## Bootstrap (uma vez, pelo CloudShell)

No console da AWS, abra o **CloudShell** (canto inferior esquerdo) e rode:

```bash
# Terraform (o CloudShell não traz; fica na sua pasta pessoal, que é persistente)
mkdir -p ~/bin && cd /tmp
curl -sLO https://releases.hashicorp.com/terraform/1.17.2/terraform_1.17.2_linux_amd64.zip
unzip -oq terraform_1.17.2_linux_amd64.zip -d ~/bin && export PATH=~/bin:$PATH
terraform version

# Código
cd ~ && git clone https://github.com/SombrioPedro/Challenge-DevOps.git && cd Challenge-DevOps/infra/bootstrap

terraform init
terraform apply        # revise o plano antes de digitar "yes"

# Guarda o state do bootstrap no próprio bucket que ele criou
aws s3 cp terraform.tfstate "s3://$(terraform output -raw tfstate_bucket)/bootstrap.tfstate"
terraform output
```

Os outputs viram variáveis do repositório no GitHub
(**Settings → Secrets and variables → Actions → Variables**):

| Variável do GitHub   | Output                   |
| -------------------- | ------------------------ |
| `AWS_ROLE_ARN`       | `github_deploy_role_arn` |
| `TFSTATE_BUCKET`     | `tfstate_bucket`         |
| `ECR_REPOSITORY_URL` | `ecr_repository_url`     |

Nenhum desses valores é segredo: o acesso só funciona a partir deste repositório (OIDC).

## Ambientes

Depois do bootstrap, homolog e prod são criados e atualizados **pela pipeline**:
ela gera a imagem, envia ao ECR e roda o `terraform apply` com essa imagem.
O Terraform ignora a imagem depois da criação (`ignore_changes = [image_uri]`): quem troca a
versão no ar é o deploy, e um `apply` não desfaz o último deploy.

## Exceções de segurança aceitas (Trivy)

| Regra                      | Onde            | Motivo                                                       |
| -------------------------- | --------------- | ------------------------------------------------------------ |
| AWS-0011 (sem WAF)         | CloudFront      | ~US$ 5/mês; proteção atual é o throttling do API Gateway     |
| AWS-0132 (sem KMS próprio) | buckets S3      | SSE-S3 já criptografa; KMS próprio custa US$ 1/mês por chave |
| AWS-0057 (curingas no IAM) | papel do GitHub | `servico:*` só sobre recursos `pedros-tasks-*`               |

Cada exceção está marcada no código com `#trivy:ignore:<regra>` e a justificativa ao lado.

## Riscos conhecidos

- API Gateway e CloudFront não aceitam restrição por nome (os IDs são gerados), então o papel
  do GitHub alcança esses dois serviços na conta toda.
- A pipeline pode editar a política dos papéis `*-api` das Lambdas. Próximo passo: um
  _permissions boundary_ para limitar o máximo que esses papéis podem receber.
- Sem domínio próprio: o endereço é o `*.cloudfront.net` gerado.
