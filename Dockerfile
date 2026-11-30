FROM node:22-bookworm-slim AS frontend-build

WORKDIR /app

COPY package.json package-lock.json angular.json tsconfig.json tsconfig.app.json tsconfig.spec.json ./
RUN npm ci

COPY frontend ./frontend
RUN npm run build


FROM php:8.3-apache-bookworm AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends default-mysql-client \
    && docker-php-ext-install pdo_mysql \
    && a2enmod headers rewrite \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

COPY --from=frontend-build /app/dist/Proyectocalidad/browser/ /var/www/html/
COPY backend/api.php backend/config.php backend/domain_rules.php backend/database_session_handler.php backend/persistent_login_attempt_store.php backend/health.php /var/www/html/
COPY database/corazones_limenos.sql /opt/corazones/database/corazones_limenos.sql
COPY database/migrations /opt/corazones/database/migrations
COPY deploy/apache-vhost.conf /etc/apache2/sites-available/000-default.conf.template
COPY deploy/ports.conf /etc/apache2/ports.conf.template
COPY deploy/php-production.ini /usr/local/etc/php/conf.d/zz-corazones-production.ini
COPY deploy/railway-entrypoint.sh /usr/local/bin/railway-entrypoint

RUN chmod +x /usr/local/bin/railway-entrypoint \
    && chown -R www-data:www-data /var/www/html

ENV PORT=8080 \
    DB_AUTO_INIT=1 \
    TRUST_PROXY_HTTPS=1

EXPOSE 8080

ENTRYPOINT ["railway-entrypoint"]
CMD ["apache2-foreground"]
