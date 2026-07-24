# =============================================================================
# STAGE 1: Dependency Installation
# =============================================================================
# Debian-based (glibc) instead of Alpine (musl). Next.js 16 / Turbopack rely on
# prebuilt native binaries (@next/swc); on Alpine/musl the Turbopack production
# build fails during "Collecting page data" with "createContext is not a
# function", while it builds fine on glibc. node:*-slim is the recommended base
# for Next.js apps with native dependencies.
FROM node:22.13.0-slim AS deps
WORKDIR /app

# Copy lock files first for efficient caching
COPY package.json package-lock.json* ./
# The committed lock file is a stub; remove it and install fresh from package.json.
# next is pinned to an exact version in package.json for a reproducible build.
RUN rm -f package-lock.json && npm install

# =============================================================================
# STAGE 2: Build Application
# =============================================================================
FROM node:22.13.0-slim AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Set environment variables for build
ENV NEXT_TELEMETRY_DISABLED=1
ENV NODE_ENV=production

# Next.js 15 standalone output is defined in next.config.mjs
RUN npm run build

# =============================================================================
# STAGE 3: Production Runtime
# =============================================================================
FROM node:22.13.0-slim AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

# Security: Create a non-root user (Debian shadow-utils syntax)
RUN groupadd --system --gid 1001 nodejs && \
    useradd --system --uid 1001 --gid nodejs nextjs

# Copy essential files from builder
COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

# Permissions hardening
USER nextjs

EXPOSE 3000

# The standalone output includes its own minimal server.js
CMD ["node", "server.js"]
