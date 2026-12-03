# syntax=docker/dockerfile:1

# ---- Estágio 1: só as dependências de produção ----
FROM node:26-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# ---- Estágio auxiliar: AWS Lambda Web Adapter ----
# Extensão que traduz os eventos da Lambda em requisições HTTP comuns para o Express.
# Fora da Lambda ela fica inerte: a mesma imagem roda no docker compose e na AWS.
FROM public.ecr.aws/awsguru/aws-lambda-adapter:1.1.0 AS lambda-adapter

# ---- Estágio final: imagem enxuta ----
FROM node:26-alpine

# Versão e commit ficam gravados na imagem: a mesma imagem promovida de homolog
# para prod continua dizendo exatamente o que ela é.
ARG APP_VERSION=dev
ARG GIT_COMMIT=local

# 8080 é a porta que o Lambda Web Adapter espera por padrão; na Lambda, ele só
# repassa tráfego depois que /health responder.
ENV NODE_ENV=production \
    PORT=8080 \
    AWS_LWA_READINESS_CHECK_PATH=/health \
    APP_VERSION=${APP_VERSION} \
    GIT_COMMIT=${GIT_COMMIT}

COPY --from=lambda-adapter /lambda-adapter /opt/extensions/lambda-adapter

WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Nunca rodar como root. 1000 é o UID do usuário "node" da imagem oficial;
# o número funciona mesmo onde o nome "node" não existe (ex.: Kubernetes com runAsNonRoot).
USER 1000:1000
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --retries=3 \
  CMD ["wget", "-qO-", "http://localhost:8080/health"]

CMD ["node", "src/server.js"]
