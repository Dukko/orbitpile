# Stage 1: Build the Vite React frontend
FROM node:22-alpine AS builder
WORKDIR /app/web
COPY web/package.json web/package-lock.json* ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
COPY web/index.html web/tsconfig.json web/vite.config.ts ./
COPY web/public ./public
COPY web/src ./src
RUN npm run build

# Stage 2: Zero-dependency Node runtime serving static files and BookOrbit proxy
FROM node:22-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=8080
ENV HOST=0.0.0.0

COPY --chown=node:node VERSION ./VERSION
COPY --chown=node:node web/server.mjs ./web/server.mjs
COPY --from=builder --chown=node:node /app/web/dist ./web/dist

USER node
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/api/health || exit 1

CMD ["node", "web/server.mjs"]
