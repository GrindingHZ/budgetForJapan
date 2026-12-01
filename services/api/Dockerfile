# BoLui API image (spec 15.1, 15.5). Targets:
#   dev  - watch mode, runs migrations on start (docker compose bind-mounts the source on /app)
#   prod - node dist/main.js; jobs: node dist/jobs/<name>.js; migrations: node dist/database/migrate.js

FROM node:22-alpine AS base
WORKDIR /app
# wget comes with busybox; kept explicit for the compose healthcheck.
RUN apk add --no-cache wget
COPY package.json package-lock.json ./

FROM base AS deps
RUN npm ci && sha1sum package-lock.json | cut -d' ' -f1 > node_modules/.lock-hash

FROM deps AS dev
ENV NODE_ENV=development
COPY . .
EXPOSE 3000
# The compose node_modules volume outlives image rebuilds, so reinstall when the lockfile changed.
CMD ["sh", "-c", "h=$(sha1sum package-lock.json | cut -d' ' -f1); [ \"$(cat node_modules/.lock-hash 2>/dev/null)\" = \"$h\" ] || { npm ci && echo $h > node_modules/.lock-hash; }; npm run migration:run && npm run start:dev"]

FROM deps AS build
COPY . .
RUN npm run build && npm prune --omit=dev

FROM base AS prod
ENV NODE_ENV=production
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
USER node
EXPOSE 3000
CMD ["node", "dist/main.js"]
