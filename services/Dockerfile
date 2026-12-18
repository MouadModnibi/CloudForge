FROM node:22-alpine

RUN apk upgrade --no-cache

ARG SERVICE
ARG RELEASE_VERSION=dev
ARG RELEASE_SHA=local
ENV RELEASE_VERSION=${RELEASE_VERSION} RELEASE_SHA=${RELEASE_SHA}

WORKDIR /app
COPY services/${SERVICE}/server.mjs ./server.mjs
USER node

EXPOSE 8080
CMD ["node", "server.mjs"]
