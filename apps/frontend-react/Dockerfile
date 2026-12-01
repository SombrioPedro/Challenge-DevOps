# syntax=docker/dockerfile:1
# Imagem para rodar o front LOCALMENTE (docker compose). Em produção o build
# vai para o S3 + CloudFront; o nginx aqui imita o roteamento do CloudFront.

# ---- Estágio 1: build ----
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# ---- Estágio 2: servir os estáticos ----
# Variante "unprivileged": roda sem root e escuta na 8080.
FROM nginxinc/nginx-unprivileged:1.31-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 8080
