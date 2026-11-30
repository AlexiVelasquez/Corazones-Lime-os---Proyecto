# Verificación de requerimientos y seguridad

Fecha de revisión: 29 de noviembre de 2026

## Resultado general

El sistema compila correctamente y las pruebas automatizadas ejecutadas no
presentan fallos: **71 pruebas del frontend**, **30 pruebas unitarias del
backend**, **2 pruebas de integración de autenticación persistente** y una
prueba HTTP completa de autenticación/autorización.

| Indicación del profesor | Estado | Evidencia técnica |
|---|---|---|
| Requerimientos funcionales | Cumple en las funciones automatizadas | Registro, inicio/cierre de sesión, donaciones, necesidades, administración, mapas, perfiles y transiciones por rol están cubiertos por 71 pruebas. |
| Requerimientos no funcionales | Cumple en seguridad, compilación y tamaño | Build de producción correcto: 441.38 kB sin comprimir y 109.00 kB estimados por transferencia. `npm audit`: 0 vulnerabilidades. |
| Pérdida de autenticación | Corregido | Las sesiones se almacenan en `sesiones_php`, expiran a los 30 minutos, rotan su identificador y sobreviven a reinicios de Railway. |
| Pérdida de control de acceso | Corregido y verificado | Angular protege rutas; PHP vuelve a validar sesión, rol, propietario del recurso y transiciones permitidas. Un cambio manual de URL no concede permisos. |
| Alertas rojas/naranjas de ZAP | Endurecimiento aplicado | CSP, anti-clickjacking, `nosniff`, no caché, HSTS, cookies seguras, CSRF, métodos limitados, TRACE desactivado y versión del servidor reducida. Debe ejecutarse el escaneo final sobre la URL pública para confirmar el resultado del entorno desplegado. |
| Transporte seguro | Corregido | El frontend no envía solicitudes si no está en HTTPS; Apache redirige HTTP a HTTPS; la API rechaza transporte inseguro; Railway termina TLS y HSTS queda activo. |
| Límite de intentos | Corregido y verificado | El backend registra fallos en `intentos_login` por correo normalizado + IP. Los fallos 1 y 2 devuelven 401; al alcanzar el tercero devuelve 429 durante 10 minutos. Borrar cookies no evade el bloqueo. |

## Controles implementados

### Autenticación

- Contraseñas almacenadas mediante `password_hash`; los hashes SHA-256 antiguos
  se migran al iniciar sesión correctamente.
- Cookie `Secure`, `HttpOnly` y `SameSite=Strict`.
- Sesión persistente en MySQL con expiración de 30 minutos.
- Rotación del identificador al autenticar y cada 10 minutos.
- Token CSRF requerido en todas las operaciones POST.
- Respuesta genérica ante credenciales incorrectas para no revelar usuarios.
- Tres fallos máximos por correo/IP dentro de una ventana de 10 minutos.

### Control de acceso

- Las rutas privadas tienen `canActivate` y validación por área/rol.
- Las páginas públicas impiden el retorno mientras exista una sesión activa y
  solicitan cerrar sesión primero.
- El backend usa `require_role`; no confía en el rol ni en el identificador que
  envía el navegador.
- Donantes solo crean donaciones a su nombre.
- Albergues solo administran sus necesidades y recepciones.
- Solo administradores aprueban albergues, asignan rutas o crean otros
  administradores.

### Transporte y cabeceras para ZAP

- Redirección permanente HTTP → HTTPS (308), excepto el healthcheck interno.
- HSTS por un año en respuestas HTTPS.
- CSP con origen propio y listas explícitas para Google Maps.
- `X-Frame-Options: DENY` y `frame-ancestors 'none'`.
- `X-Content-Type-Options: nosniff`.
- `Referrer-Policy: no-referrer`.
- `Permissions-Policy` sin cámara, micrófono ni geolocalización.
- HTML y PHP con `no-store`; no se conserva una vista autenticada en caché.
- `TRACE` desactivado, listado de directorios desactivado y métodos no
  permitidos respondidos con 405.
- `X-Powered-By` eliminado y firma detallada de Apache desactivada.

La contraseña se observa en texto dentro de ZAP porque ZAP actúa como proxy de
prueba y descifra localmente la sesión TLS con su certificado. Esto **no
significa que viaje en texto claro por la red**. No debe aplicarse un hash en
JavaScript como sustituto de TLS; el transporte correcto es HTTPS y el hash de
almacenamiento se calcula únicamente en el backend.

## Pruebas ejecutadas

```text
Frontend:    6 archivos aprobados, 71 pruebas aprobadas
Backend:     30 aprobadas, 0 fallidas
Integración: AUTH-INT-001 y AUTH-INT-002 aprobadas
HTTP real:    401, 401, 429; login donante 200; acción admin como donante 403
Build:       correcto
npm audit:   0 vulnerabilidades
```

Comandos para repetir la verificación:

```powershell
npm install
npm run test:unit -- --watch=false
npm run build
C:\xampp\php\php.exe backend\tests\backend_unit_tests.php
```

## Validación final en OWASP ZAP

Después de publicar en Railway:

1. Abrir la URL `https://TU-DOMINIO/ingresar` mediante **Exploración manual**.
2. Iniciar y cerrar sesión con cada rol, y recorrer sus paneles.
3. Confirmar en la petición de login que la URL comienza con `https://`.
4. Enviar dos contraseñas incorrectas: debe responder **401**.
5. Enviar la tercera incorrecta: debe responder **429** con
   `LOGIN_LIMIT_REACHED` y `Retry-After: 600`.
6. Intentar `/panel/admin` con donante: la interfaz redirige y cualquier llamada
   administrativa directa responde **403**.
7. Ejecutar Spider/AJAX Spider y luego **Active Scan** únicamente contra el
   dominio propio.
8. Exportar el reporte. No se debe afirmar “cero alertas” hasta revisar el
   escaneo de la URL desplegada, pues TLS y algunas cabeceras dependen del
   proveedor.
