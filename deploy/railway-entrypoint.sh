#!/bin/sh
set -eu

PORT="${PORT:-8080}"
case "$PORT" in
  ''|*[!0-9]*) echo "PORT debe ser numérico." >&2; exit 1 ;;
esac

sed "s/__PORT__/${PORT}/g" /etc/apache2/ports.conf.template > /etc/apache2/ports.conf
sed "s/__PORT__/${PORT}/g" /etc/apache2/sites-available/000-default.conf.template > /etc/apache2/sites-available/000-default.conf

# Railway expone estas variables en el servicio MySQL. También se aceptan los
# nombres DB_* para conservar compatibilidad con otros proveedores.
export DB_HOST="${DB_HOST:-${MYSQLHOST:-}}"
export DB_PORT="${DB_PORT:-${MYSQLPORT:-3306}}"
export DB_NAME="${DB_NAME:-${MYSQLDATABASE:-corazones_limenos}}"
export DB_USER="${DB_USER:-${MYSQLUSER:-root}}"
export DB_PASSWORD="${DB_PASSWORD:-${MYSQLPASSWORD:-}}"

if [ "${DB_AUTO_INIT:-1}" = "1" ]; then
  if [ -z "$DB_HOST" ] || [ -z "$DB_NAME" ] || [ -z "$DB_USER" ]; then
    echo "Faltan las variables de conexión a MySQL." >&2
    exit 1
  fi

  echo "Esperando la conexión privada con MySQL..."
  ready=0
  attempt=1
  while [ "$attempt" -le 30 ]; do
    if MYSQL_PWD="$DB_PASSWORD" mysqladmin \
      --host="$DB_HOST" --port="$DB_PORT" --user="$DB_USER" \
      --connect-timeout=3 ping --silent >/dev/null 2>&1; then
      ready=1
      break
    fi
    attempt=$((attempt + 1))
    sleep 2
  done

  if [ "$ready" -ne 1 ]; then
    echo "MySQL no respondió dentro del tiempo esperado." >&2
    exit 1
  fi

  users_table="$(MYSQL_PWD="$DB_PASSWORD" mysql \
    --default-character-set=utf8mb4 \
    --host="$DB_HOST" --port="$DB_PORT" --user="$DB_USER" "$DB_NAME" \
    --batch --skip-column-names \
    --execute="SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'usuarios';")"

  if [ "$users_table" = "0" ]; then
    echo "Base vacía detectada. Importando el esquema inicial..."
    awk 'BEGIN { copy = 0 } /^SET FOREIGN_KEY_CHECKS = 0;/ { copy = 1 } copy { print }' \
      /opt/corazones/database/corazones_limenos.sql \
      | MYSQL_PWD="$DB_PASSWORD" mysql \
          --default-character-set=utf8mb4 \
          --host="$DB_HOST" --port="$DB_PORT" --user="$DB_USER" "$DB_NAME"
    echo "Esquema inicial importado correctamente."
  else
    echo "La base ya está inicializada; no se reemplazaron datos."
  fi

  echo "Aplicando migraciones de seguridad idempotentes..."
  MYSQL_PWD="$DB_PASSWORD" mysql \
    --default-character-set=utf8mb4 \
    --host="$DB_HOST" --port="$DB_PORT" --user="$DB_USER" "$DB_NAME" \
    < /opt/corazones/database/migrations/005_persistent_authentication.sql

  echo "Corrigiendo la codificación de textos heredados..."
  MYSQL_PWD="$DB_PASSWORD" mysql \
    --default-character-set=utf8mb4 \
    --host="$DB_HOST" --port="$DB_PORT" --user="$DB_USER" "$DB_NAME" \
    < /opt/corazones/database/migrations/006_repair_utf8_text.sql
fi

exec "$@"
