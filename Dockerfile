# arcanum-devicehub — the device registry and the live WebSocket hub, self-hosted (SELF_HOSTING.md).
# The same code as the Cloudflare Worker, bundled for Node (npm run build:node).
# The bundle is plain JavaScript: built once, on the build machine's own
# platform; only the image below is per architecture (amd64, arm64).
FROM --platform=$BUILDPLATFORM node:24-alpine@sha256:116b800c3754b440ee0aa3ed2f20f5bf3d99a554bfd9adeea09ea8017f6e85f5 AS build
WORKDIR /src
# An empty /data for the image below (it has no mkdir).
RUN mkdir -p /data
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build:node

# The image that runs: distroless — Node 24 on Debian, nothing else (no
# shell, no package manager: less to patch). Node is its entrypoint. As uid
# 1000, like the Alpine image before (the installer runs it so; existing data
# volumes belong to it).
FROM gcr.io/distroless/nodejs24-debian13@sha256:51e7a46572a894c9c7be64145d557fc3f9ae167d52b86aa9dcf8daea99d06e55
LABEL org.opencontainers.image.source="https://github.com/arcanum-pos/arcanum-devicehub" \
      org.opencontainers.image.licenses="AGPL-3.0-or-later" \
      org.opencontainers.image.description="arcanum devicehub — the device registry and the live WebSocket hub"
WORKDIR /app
ENV NODE_ENV=production PORT=8080
COPY --from=build --chown=1000:1000 /data /data
COPY --from=build /src/dist/node.mjs ./dist/node.mjs
USER 1000:1000
EXPOSE 8080
CMD ["dist/node.mjs"]
