# Stage 1: Build the React/Node.js production bundle
FROM node:22-alpine AS builder
WORKDIR /app

# Install dependencies first to leverage Docker layer caching
COPY package*.json ./
RUN npm ci

# Copy application source and production environment config
COPY public ./public
COPY src ./src
COPY .env.production ./
RUN npm run build

# Stage 2: Serve static build assets using lightweight Nginx
FROM nginx:1.25-alpine

# Create dedicated non-root system user and group
RUN addgroup -S pharma && adduser -S pharma -G pharma

# Copy compiled static files and custom Nginx routing config
COPY --from=builder /app/build /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Grant permissions required for Nginx to run as non-root
RUN chown -R pharma:pharma /usr/share/nginx/html /var/cache/nginx /var/log/nginx /etc/nginx/conf.d && \
    touch /var/run/nginx.pid && \
    chown -R pharma:pharma /var/run/nginx.pid

# Switch to non-root user
USER pharma

# Expose unprivileged port 8080 (non-root users cannot bind to port 80)
EXPOSE 8080

# Run Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]

