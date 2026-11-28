# ---------- Etapa 1: instalar dependencias ----------
# Se usa la imagen oficial de Node solo para tener npm disponible.
FROM node:22-alpine AS deps
WORKDIR /app

# Copiar solo los manifiestos para aprovechar la caché de capas:
# si el código cambia pero las dependencias no, no se reinstala nada.
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

# ---------- Etapa 2: imagen final de ejecución ----------
# Alpine puro + el binario de Node.js (sin npm, yarn ni corepack),
# lo que reduce mucho el tamaño final de la imagen.
FROM alpine:3.22

RUN apk add --no-cache nodejs \
    && addgroup -S app \
    && adduser -S app -G app

WORKDIR /app

# Copiar únicamente lo necesario para ejecutar la aplicación
COPY --from=deps /app/node_modules ./node_modules
COPY package.json index.js ./

ENV NODE_ENV=production \
    PORT=3000
EXPOSE 3000

# Ejecutar como usuario sin privilegios
USER app

CMD ["node", "index.js"]
