# Backend PHP

Este módulo contiene la API, las reglas del servidor y la conexión con MySQL.
No contiene vistas ni código de Angular.

## Contenido

- `api.php`: endpoints HTTP y autorización por sesión y rol.
- `domain_rules.php`: reglas puras y validaciones del negocio.
- `database_session_handler.php`: sesiones persistentes en MySQL para evitar
  pérdida de autenticación al reiniciar el contenedor.
- `persistent_login_attempt_store.php`: límite de acceso persistente por
  correo e IP; borrar cookies no reinicia los intentos.
- `config.php`: conexión PDO con MySQL.
- `config.local.php.example`: plantilla de credenciales locales.
- `tests`: pruebas unitarias del backend.

## Configuración de MySQL

Si MySQL utiliza contraseña, copia `config.local.php.example` como
`config.local.php` y completa las credenciales. Este archivo está ignorado por
Git para evitar publicar contraseñas.

## Ejecución independiente

Desde la raíz del repositorio:

```powershell
npm run start:backend
```

También se puede usar PHP directamente:

```powershell
C:\xampp\php\php.exe -S 127.0.0.1:8081 -t backend
```

La comprobación de salud está disponible en:

```text
http://127.0.0.1:8081/api.php?action=health
```

## Pruebas

```powershell
npm run test:backend
```

