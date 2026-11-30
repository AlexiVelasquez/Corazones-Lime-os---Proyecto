# Corazones Limeños — Proyecto Calidad

Aplicación Angular que convierte las pantallas de referencia de Stitch en una experiencia funcional para donantes, albergues y administradores.

## Ejecutar con HTTPS

1. Requiere Node.js, PHP con PDO MySQL y MySQL. No es necesario instalar Angular para usar la compilación portable.
2. Ejecuta **ABRIR_PAGINA_HTTPS.bat**. En el primer arranque genera un certificado exclusivo para localhost y registra su confianza en el usuario actual de Windows. Si Windows muestra la confirmación para instalar ese certificado, comprueba que sea el de localhost generado por este proyecto. No omitas advertencias del navegador.
3. El iniciador comprueba la página y la conexión de la API con MySQL antes de abrir **https://localhost:8443/ingresar**. El servidor queda en segundo plano y continúa aunque se cierre la ventana del iniciador. Si ya está iniciado, reutiliza el mismo proceso. **INICIAR_HTTPS.bat** también utiliza este flujo.

Si algo falla, la ventana muestra el error y permanece abierta. Los registros del servidor están en `tmp/https/servidor.log` y `tmp/https/servidor-error.log`. El iniciador no detiene programas ajenos que ocupen el puerto. Tras reiniciar Windows, vuelve a ejecutar el `.bat`.

La web y la API usan el mismo origen HTTPS; la API está en /api.php. PHP escucha únicamente en loopback, puerto 18081, detrás del servidor HTTPS. El proxy identifica sus peticiones con un secreto aleatorio por ejecución; un encabezado enviado por el cliente no basta para saltarse HTTPS.

El certificado y la clave privada quedan en tmp/https, excluido de Git. La clave está en un PFX cifrado y su contraseña se guarda protegida por Windows DPAPI para el usuario actual. El certificado vence en un año; no se debe copiar su clave a otros equipos. Para retirar la confianza, elimina de Certificados del usuario actual > Entidades de certificación raíz de confianza el certificado con la huella que muestra CONFIGURAR_HTTPS.bat.

Los iniciadores anteriores también conducen al acceso HTTPS. Las cuentas requieren el backend: ya no existe inicio de sesión ni registro local si MySQL está desconectado. El iniciador usa XAMPP/PHP de PATH, o el PHP y MySQL de demostración preparados en tmp/zap-lab. No descarga ni importa bases de datos. Los mapas requieren internet.

### Compartir el proyecto con compañeros

Para ejecutar una copia local en cada computadora Windows:

1. Clonar el repositorio completo, incluyendo `portable/app`, `tools` y `backend`.
2. Instalar Node.js y PHP con PDO MySQL (por ejemplo, mediante XAMPP), e iniciar MySQL. Con XAMPP no hace falta iniciar Apache: este proyecto levanta su propio servidor PHP.
3. En una base de desarrollo nueva, importar `database/corazones_limenos.sql`. **Ese archivo elimina y recrea las tablas: no importarlo sobre una base con datos que se quieran conservar.** Para bases existentes, revisar las migraciones necesarias por separado.
4. Copiar `backend/config.local.php.example` como `backend/config.local.php` y ajustar los datos de conexión a su MySQL. Ese archivo no se sube a Git.
5. Ejecutar `ABRIR_PAGINA_HTTPS.bat` con su usuario habitual de Windows. Cada usuario/equipo genera y confía en su propio certificado de localhost.

No compartir `tmp/https`, archivos PFX ni claves privadas. La contraseña del PFX está protegida por Windows para el usuario y equipo que la generaron. La carpeta `tmp` está excluida de Git. Subir el repositorio no comparte la base de datos ni instala certificados en otras computadoras.

`localhost` siempre significa la computadora de quien abre la URL. Este iniciador escucha solo en esa computadora; no sirve para que otros accedan a tu equipo por IP. Para que todos usen la misma instancia y los mismos datos, se necesita desplegar frontend, backend PHP y MySQL con HTTPS público. En ese caso los usuarios acceden mediante un enlace y no instalan el certificado local.

### Limpiar las credenciales del origen HTTP anterior

Cierra el servidor HTTP antiguo antes de iniciar HTTPS. Abre una vez http://127.0.0.1:8080/ y, si lo utilizabas, http://localhost:8080/ en cada navegador/perfil: la página de transición borra calidad.v1.accounts y calidad.v1.session de ese origen y abre HTTPS. Las entradas antiguas de http://localhost:4200 se eliminan al cargar el frontend actualizado allí. HTTPS no puede borrar el almacenamiento de otro origen por las reglas del navegador.

### Desarrollo

npm start sirve una vista previa HTTP en el puerto 4200; el cliente bloquea el envío de credenciales desde HTTP. Para probar autenticación, ejecuta npm run build:portable y usa el iniciador HTTPS.

Incluweb está disponible en la esquina inferior derecha.

### Error `EBADENGINE` o `Exit handler never called`

Si la terminal muestra Node `24.13.1` y npm `11.8.0`, esa instalación no es
compatible con las dependencias actuales de Angular CLI. Para desarrollar con
Node y npm se requiere una de estas versiones de Node:

- Node 22.22.2 o una versión 22 posterior compatible.
- Node 24.15.0 o posterior.
- Node 26 o posterior.

En las computadoras con firewall usa `INICIAR_SIN_INSTALAR.bat`. Esta ejecución
no instala paquetes y no modifica la instalación de Node de la computadora.

Cuando se modifique el código fuente, la versión portable se actualiza desde
una computadora de desarrollo con:

```bash
npm run build:portable
```

## Usuarios de demostración

| Rol | Correo | Contraseña |
|---|---|---|
| Donante | `donante@calidad.pe` | `12345678` |
| Hogar de la Esperanza | `albergue@calidad.pe` | `12345678` |
| Patitas Felices | `patitas@calidad.pe` | `12345678` |
| Renacer - Adulto Mayor | `renacer@calidad.pe` | `12345678` |
| Administrador | `admin@calidad.pe` | `12345678` |

En `/ingresar` escribe el correo de la cuenta que quieras probar y la contraseña indicada.

## Registro y roles

La ruta `/registro` permite crear cuentas de **donante** y **albergue**. Las
cuentas administrativas no tienen registro público: se asignan internamente.
Los albergues nuevos quedan en estado **Pendiente** y pueden acceder a su panel,
pero no publicar necesidades hasta que un administrador los apruebe.

Cada panel y cada operación de la API valida la sesión y el rol del usuario.
La matriz completa de permisos y el flujo de aprobación se encuentran en
[`docs/ROLES-Y-REGISTRO.md`](docs/ROLES-Y-REGISTRO.md).

## Funcionalidad incluida

- Landing page, directorio filtrable, contacto y preguntas frecuentes.
- Donación en tres pasos con validación, punto de entrega o recojo a domicilio.
- Panel del donante con seguimiento e insignias.
- Panel del albergue para publicar necesidades y confirmar recepciones.
- Panel administrativo con necesidades prioritarias, historial de albergues,
  detalle de donaciones, filtros, asignación de rutas y exportación CSV.
- Creación de nuevas cuentas administrativas protegida por sesión y rol admin.
- Perfil, preferencias, foto y cambio de contraseña.
- Registro de cuentas con validación de datos, contraseña segura y aprobación
  administrativa de albergues.
- Protección de rutas y permisos en el servidor para donantes, albergues y
  administradores.
- Límite de tres intentos fallidos de inicio de sesión con orientación al
  registro de una cuenta.
- Mapas reales por albergue, sede y punto de recojo, con accesos directos para
  abrir la ubicación o calcular la ruta en Google Maps.

Las preferencias y borradores pueden guardarse localmente. Las contraseñas y la identidad de sesión no se guardan en localStorage. La sesión procede de una cookie Secure, HttpOnly y SameSite=Strict del backend. No se envían correos reales.

## Pruebas unitarias

```bash
npm run test:unit
```

Las reglas del negocio y sus casos están en `src/app/business-rules.ts` y `src/app/business-rules.spec.ts`. La documentación IEEE 829 se encuentra en `docs/pruebas-unitarias-ieee829.md`.

La revisión para la evaluación T2 incluye 61 pruebas automatizadas, pruebas de
guards, login y CSRF, más una matriz de pruebas funcionales. Las evidencias se
encuentran en [`docs/VALIDACION-RUBRICA-T2.md`](docs/VALIDACION-RUBRICA-T2.md),
[`docs/PRUEBAS-SISTEMA-T2.md`](docs/PRUEBAS-SISTEMA-T2.md) y
[`docs/DIAGRAMAS-SISTEMA-T2.md`](docs/DIAGRAMAS-SISTEMA-T2.md). La ficha de
coevaluación está lista para completar en
[`docs/COEVALUACION.md`](docs/COEVALUACION.md).

## MySQL y MySQL Workbench

La base de datos se encuentra en `database/corazones_limenos.sql`. Incluye
**22 tablas relacionadas** para usuarios y roles, albergues, campañas,
donaciones y sus artículos, necesidades, puntos de recojo, rutas, voluntarios,
seguimiento, insignias, notificaciones, aliados y auditoría. También incorpora
datos completos de demostración.

1. Inicia el servicio MySQL.
2. En MySQL Workbench selecciona **File > Open SQL Script**.
3. Abre `database/corazones_limenos.sql` y ejecuta todo el script.
4. Si tu usuario `root` tiene contraseña, copia
   `backend/config.local.php.example` como `backend/config.local.php` y coloca
   ahí tus credenciales.
5. Ejecuta `INICIAR_CON_BASE_DE_DATOS.bat`.

La aplicación y la API se abren en https://localhost:8443. Si MySQL está apagado, el acceso y las escrituras se rechazan; no se simula un inicio de sesión local.

Las instrucciones detalladas están en `database/IMPORTAR_EN_WORKBENCH.md`.

## OWASP ZAP

Los iniciadores ZAP ahora abren la misma versión HTTPS local. Las evidencias HTTP antiguas corresponden a la versión anterior. El acceso desde Kali/otra máquina requiere configurar un nombre de servidor, un certificado válido para ese nombre y la exposición de red de forma explícita; el iniciador local no escucha en todas las interfaces. Un proxy de inspección autorizado puede ver el contenido si su certificado está confiado en el navegador: eso no equivale a capturar TLS pasivamente.

## Seguridad y permisos

Las rutas privadas están protegidas por sesión y rol. El flujo `/donar` solo
acepta donantes; los paneles de donante, albergue y administrador no se pueden
intercambiar escribiendo otra URL. La API vuelve a comprobar cada permiso, la
propiedad del registro y las transiciones de estado, por lo que modificar el
frontend tampoco permite saltar la autorización.

La API incorpora token CSRF, caducidad de sesión por inactividad, rotación de
sesión, límites de intentos, CORS restringido, validación de tamaño/formato y
respuestas sin detalles internos. Los servidores Angular y portable incluyen
CSP y protección contra clickjacking. Para una base ya importada, ejecuta una
vez `database/migrations/002_security_hardening.sql`; las contraseñas antiguas
se migran automáticamente a `password_hash` al iniciar sesión.

Los mapas solo aceptan coordenadas válidas y vuelven al centro de Lima si la
base contiene una ubicación incompleta. Para una base importada antes de esta
mejora, ejecuta una vez `database/migrations/003_google_maps_locations.sql`.

Si la base ya estaba importada antes del cambio de claves de demostración,
ejecuta una vez `database/migrations/004_test_accounts_password.sql` para que
las cinco cuentas de prueba utilicen `12345678`.

La matriz completa y las instrucciones de prueba están en
[`docs/SEGURIDAD-Y-ROLES.md`](docs/SEGURIDAD-Y-ROLES.md).
