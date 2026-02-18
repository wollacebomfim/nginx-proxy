FROM nginx:latest

# Remove default config
RUN rm -f /etc/nginx/conf.d/default.conf

# Create cache directory for nginx
RUN mkdir -p /var/cache/nginx/static_cache

# Install certbot for SSL management
RUN apt-get update && apt-get install -y --no-install-recommends \
    certbot python3-certbot-nginx curl \
    && rm -rf /var/lib/apt/lists/*

# Copy nginx configuration templates
COPY conf.d/ /etc/nginx/conf.d/

# Create volumes mountpoints
RUN mkdir -p /var/www/certbot /etc/letsencryptdocker 

# Health check - verify nginx is running
HEALTHCHECK --interval=30s --timeout=10s --retries=5 \
    CMD nginx -t && curl -f http://localhost/ || exit 1

# Default command
CMD ["nginx", "-g", "daemon off;"]
