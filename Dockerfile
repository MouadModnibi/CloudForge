# Stage 1: Build the Vite application
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

RUN npm run build


# Stage 2: Serve the production build with Nginx
FROM nginx:alpine

RUN apk add --no-cache --upgrade \
    'busybox>=1.37.0-r34' \
    'busybox-binsh>=1.37.0-r34' \
    'ssl_client>=1.37.0-r34' \
    'zlib>=1.4-r0'

COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
