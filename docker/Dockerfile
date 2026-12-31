ARG BASE_TAG=8.4-fpm-alpine
FROM php:${BASE_TAG} AS base

LABEL maintainer="MonkeysCloud <dev@monkeys.cloud>" \
      org.opencontainers.image.title="MonkeysLegion" \
      org.opencontainers.image.description="Nginx + PHP-FPM runtime for MonkeysLegion apps" \
      org.opencontainers.image.url="https://github.com/MonkeysCloud/monkeyslegion" \
      org.opencontainers.image.source="https://github.com/MonkeysCloud/MonkeysLegion-Docker" \
      org.opencontainers.image.licenses="MIT"

# -------- system packages ----------
RUN apk add --no-cache --virtual build-deps $PHPIZE_DEPS \
    && apk add --no-cache nginx bash curl git mysql-client libpq icu-dev jpeg-dev libpng-dev oniguruma-dev libxml2-dev zlib-dev unzip tzdata supervisor
# -------- PHP extensions ----------
RUN docker-php-ext-install pdo pdo_mysql mbstring intl opcache bcmath exif gd xml \
    && pecl install redis-6.3.0 \
    && docker-php-ext-enable redis \
    && rm -rf /tmp/pear

# -------- Composer ----------
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

COPY LICENSE /usr/local/share/licenses/monkeyslegion-docker/LICENSE

WORKDIR /var/www/html

# -------- Nginx ----------
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/php-fpm-env.conf /usr/local/etc/php-fpm.d/zzz-monkeyslegion.conf

# Ensure nginx can write logs and PID files
RUN mkdir -p /var/log/nginx /var/run \
    && chown -R www-data:www-data /var/log/nginx /var/run

# -------- Healthcheck ----------
COPY docker/healthcheck.sh /usr/local/bin/healthcheck
COPY docker/setup-app.sh /usr/local/bin/setup-monkeyslegion-app
RUN chmod +x /usr/local/bin/healthcheck

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD /usr/local/bin/healthcheck || exit 1

# -------- Supervisor (single PID) ----------
COPY --chown=root:root docker/supervisord.conf /etc/supervisord.conf

EXPOSE 80
# Run as root so nginx can bind to :80
USER root

ENTRYPOINT ["/usr/bin/supervisord","-c","/etc/supervisord.conf"]
