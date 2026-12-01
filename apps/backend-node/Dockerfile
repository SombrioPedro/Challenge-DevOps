# syntax=docker/dockerfile:1

# ---- Estágio 1: só as dependências de produção ----
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# ---- Estágio 2: imagem final, enxuta ----
FROM node:22-alpine

# Versão e commit ficam gravados na imagem: a mesma imagem promovida de homolog
# para prod continua dizendo exatamente o que ela é.
ARG APP_VERSION=dev
ARG GIT_COMMIT=local

# 8080 é a porta que o AWS Lambda Web Adapter espera por padrão.
ENV NODE_ENV=production \
    PORT=8080 \
    APP_VERSION=${APP_VERSION} \
    GIT_COMMIT=${GIT_COMMIT}

WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Nunca rodar como root.
# DEPOIS
# Nunca rodar como root. 1000 é o UID do usuário "node" da imagem oficial;
# o número funciona mesmo onde o nome "node" não existe (ex.: Kubernetes com runAsNonRoot).
USER 1000:1000
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --retries=3 \
  CMD ["wget", "-qO-", "http://localhost:8080/health"]

CMD ["node", "src/server.js"]
