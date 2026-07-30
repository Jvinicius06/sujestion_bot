# Stage 1: Build
FROM node:22-alpine AS builder

WORKDIR /app

# Copiar package files
COPY package*.json ./
COPY tsconfig.json ./

# Instalar dependências
# --ignore-scripts: o npm dispara node-gyp automaticamente para o better-sqlite3
# (o pacote tem binding.gyp), mas o binário musl já vem pronto em prebuilds/.
# Sem a flag, o node-gyp falha na Alpine por falta de Python.
RUN npm ci --ignore-scripts

# Copiar código fonte
COPY src ./src

# Compilar TypeScript
RUN npm run build

# Stage 2: Production
FROM node:22-alpine

WORKDIR /app

# Instalar apenas dependências de produção
COPY package*.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# Copiar código compilado do stage anterior
COPY --from=builder /app/dist ./dist

# Criar diretório para o banco de dados
RUN mkdir -p /app/data

# Criar usuário não-root para segurança
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001 && \
    chown -R nodejs:nodejs /app

# Mudar para usuário não-root
USER nodejs

# Variáveis de ambiente (serão sobrescritas pelo .env ou docker-compose)
ENV NODE_ENV=production

# Expor porta (opcional, bots Discord não precisam de portas)
# EXPOSE 3000

# Comando de inicialização
CMD ["node", "dist/index.js"]
