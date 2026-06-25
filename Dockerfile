# ---------- Stage 1: deps + build ----------
FROM node:22-alpine AS builder

# Enable pnpm via corepack (ships with Node, no extra install needed)
RUN corepack enable

WORKDIR /app

# Copy only manifest files first — this layer gets cached by Docker
# as long as these files don't change, so re-builds after editing
# app code skip the (slow) install step entirely.
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./

RUN pnpm install --frozen-lockfile

# Now copy the rest of the source and build
COPY . .
RUN pnpm run build

# ---------- Stage 2: runtime ----------
# Nuxt's build output (.output) is a self-contained Node server.
# We don't need pnpm, node_modules, or source files at runtime —
# just Node itself and the .output folder. This is why the final
# image is small.
FROM node:22-alpine AS runner

WORKDIR /app

# Run as a non-root user (alpine's node image ships one by default)
USER node

COPY --from=builder --chown=node:node /app/.output ./.output

ENV NODE_ENV=production
ENV PORT=3000
ENV HOST=0.0.0.0

EXPOSE 3000

CMD ["node", ".output/server/index.mjs"]
