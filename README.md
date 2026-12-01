# Tarefas: do código à nuvem

![CI](https://github.com/SEU_USUARIO/SEU_REPO/actions/workflows/ci.yml/badge.svg)

Aplicação de lista de tarefas (React + Node.js) com a API rodando em **AWS Lambda**,
infraestrutura como código (Terraform), pipeline de CI/CD e observabilidade.

## Arquitetura

```mermaid
flowchart LR
    U[Navegador] --> CF[CloudFront]
    CF -- "/*" --> S3[(S3 - build do React)]
    CF -- "/api/*, /health" --> APIGW[API Gateway HTTP]
    APIGW --> L[Lambda - imagem Docker]
    L --> DDB[(DynamoDB)]
    GH[GitHub Actions] -- OIDC --> AWS[Terraform / ECR / Lambda]
```

> Status: base do repositório pronta (CI, Docker, ambiente local). Infra AWS em construção.

## Rodando localmente

Pré-requisitos: Docker (com Compose) e, para desenvolvimento sem Docker, Node.js 22.

```bash
docker compose up --build
```

| URL                          | O quê                                      |
| ---------------------------- | ------------------------------------------ |
| http://localhost:8080        | Aplicação (nginx imitando o CloudFront)    |
| http://localhost:8080/health | Saúde + versão/commit/ambiente em execução |
| http://localhost:3000        | API direto, sem passar pelo nginx          |

### Sem Docker

```bash
# terminal 1
cd apps/backend-node && npm ci && npm start

# terminal 2 (o Vite repassa /api e /health para a porta 3000)
cd apps/frontend-react && npm ci && npm run dev
```

## Estrutura

```
apps/
  backend-node/     API Express (vai rodar na Lambda)
  frontend-react/   SPA React + Vite
.github/            CI, Dependabot e template de PR
```

## Pipeline (CI)

Em todo PR e push na `main`: formatação (Prettier), lint (ESLint), testes,
build do front, lint dos Dockerfiles (hadolint) e um teste de integração que sobe
o `docker compose` e faz requisições reais passando pelo nginx.

## Convenções

- Commits e títulos de PR seguem [Conventional Commits](https://www.conventionalcommits.org/pt-br/).
- Recursos AWS: `pedros-tasks-<ambiente>-<recurso>`.
