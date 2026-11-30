# Despliegue de Corazones Limeños en Railway

Este despliegue publica Angular y la API PHP bajo el mismo dominio HTTPS y usa
un servicio MySQL privado. De esta manera funcionan correctamente las cookies
`Secure`, `HttpOnly` y `SameSite=Strict`, el token CSRF y la ruta `/api.php`.

## Archivos preparados

- `Dockerfile`: compila Angular y crea el servidor Apache con PHP.
- `deploy/apache-vhost.conf`: sirve la SPA y conserva `/api.php`.
- `deploy/railway-entrypoint.sh`: configura el puerto e inicializa una base vacía.
- `backend/health.php`: valida que PHP pueda conectarse a MySQL.
- `.railway/railway.ts`: definición opcional de infraestructura como código.
- `.env.railway.example`: referencias que se pueden copiar al panel.

## Opción recomendada desde el panel

1. Sube estos cambios a la rama `main` de GitHub.
2. En Railway selecciona **New Project > Deploy from GitHub repo** y elige
   `AlexiVelasquez/Corazones-Lime-os---Proyecto`.
3. Dentro del proyecto pulsa **New > Database > Add MySQL**. Conserva el nombre
   del servicio como `MySQL` y no habilites acceso público para la base.
4. En el servicio web abre **Variables > Raw Editor** y pega:

```text
DB_HOST=${{MySQL.MYSQLHOST}}
DB_PORT=${{MySQL.MYSQLPORT}}
DB_NAME=${{MySQL.MYSQLDATABASE}}
DB_USER=${{MySQL.MYSQLUSER}}
DB_PASSWORD=${{MySQL.MYSQLPASSWORD}}
DB_AUTO_INIT=1
TRUST_PROXY_HTTPS=1
```

5. Aplica los cambios. Railway detectará automáticamente el `Dockerfile`.
6. En **Settings > Networking** genera un dominio público para el servicio web.
7. En **Settings > Healthcheck** usa `/health.php` y un tiempo de 180 segundos.
8. Mantén una sola réplica mientras las sesiones se almacenen en archivos PHP.

En el primer arranque, si no existe la tabla `usuarios`, el contenedor importa
`database/corazones_limenos.sql` dentro de la base asignada por Railway. En los
siguientes despliegues detecta la tabla y conserva los datos existentes.

## Alternativa mediante Railway CLI

La definición `.railway/railway.ts` crea el servicio web, MySQL y las referencias
de variables. Después de instalar y autenticar Railway CLI:

```powershell
railway login
railway config plan
railway config apply
```

Revisa siempre el plan antes de aplicarlo, especialmente si el proyecto de
Railway ya contiene una base de datos.

## Comprobaciones posteriores

1. Abre `https://TU-DOMINIO/health.php`. Debe responder:

```json
{"ok":true,"database":"connected"}
```

2. Abre `https://TU-DOMINIO/ingresar`.
3. Inicia sesión con `admin@calidad.pe` y `12345678`.
4. Confirma en el navegador que la cookie `corazones_session` tenga los atributos
   `Secure`, `HttpOnly` y `SameSite=Strict`.
5. Verifica que tres contraseñas incorrectas produzcan HTTP 429.

## Seguridad y recuperación

- No copies contraseñas de MySQL al repositorio; usa referencias de Railway.
- Mantén MySQL en red privada. El navegador nunca debe conectarse directamente.
- No vuelvas a ejecutar manualmente el SQL inicial sobre una base con datos:
  contiene sentencias `DROP TABLE` destinadas a instalaciones nuevas.
- Antes de una demostración importante, descarga un respaldo de MySQL.
- Si el crédito de prueba termina, Railway detendrá los servicios; exporta la
  base o cambia de plan antes del vencimiento.
