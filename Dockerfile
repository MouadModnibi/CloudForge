# Stage 1: Build the Vite application
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY index.html vite.config.mjs ./
COPY src ./src

RUN npm run build


# Stage 2: Serve the production build with Nginx
FROM nginx:alpine

RUN apk add --no-cache --upgrade \
    'busybox>=1.37.0-r34' \
    'busybox-binsh>=1.37.0-r34' \
    'ssl_client>=1.37.0-r34' \
    'zlib>=1.4-r0'

COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template

ENV STATUS_UPSTREAM=127.0.0.1:8081 DEPLOYMENT_UPSTREAM=127.0.0.1:8082

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
