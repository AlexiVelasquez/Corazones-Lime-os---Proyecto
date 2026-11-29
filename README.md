# Corazones Limeños — Proyecto Calidad

Aplicación Angular que convierte las pantallas de referencia de Stitch en una experiencia funcional para donantes, albergues y administradores.

## Ejecutar

```bash
npm install
npm start
```

Abre `http://localhost:4200/`.

Incluye el widget **Incluweb** en modo local de demostración, accesible desde
el botón verde de la esquina inferior izquierda. Funciona también en la versión
portable, sin API de Incluweb. Consulta [la integración y actualización del
widget](docs/INCLUWEB.md).

El servidor de desarrollo está configurado en `angular.json` con
`host: 0.0.0.0` y `port: 4200`. Esto fuerza la escucha mediante IPv4 en todas
las interfaces. Desde otra computadora o Kali se debe usar la IPv4 de Windows,
por ejemplo `http://10.242.146.148:4200/`; `0.0.0.0` no se escribe en el
navegador.

## Ejecutar sin instalar Angular ni usar internet

El repositorio incluye una versión compilada en `portable/`. En cualquier
computadora Windows:

1. Descarga o copia el repositorio.
2. Abre la carpeta `portable`.
3. Haz doble clic en `iniciar.bat`.

El sistema abrirá `http://127.0.0.1:8080/` y funcionará sin Angular CLI,
Node.js ni `npm install`. Las funciones locales siguen disponibles sin
internet; los mapas de Google requieren conexión para cargar la cartografía.
Debe copiarse la carpeta `portable` completa; no se debe abrir
`app/index.html` directamente.

También se puede ejecutar `INICIAR_SIN_INSTALAR.bat`, ubicado en la raíz del
repositorio. No ejecutes `npm ci` en una computadora sin internet.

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

Al ejecutar la versión portable sin MySQL, los datos de demostración se
guardan en `localStorage`. Con `INICIAR_CON_BASE_DE_DATOS.bat` o
`INICIAR_PARA_ZAP.bat`, la aplicación utiliza la API PHP y MySQL. No se envían
correos reales.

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

La aplicación se abre en `http://127.0.0.1:8080/` y la API PHP en
`http://127.0.0.1:8081/api.php`. Cuando la conexión está activa aparece el
indicador **MySQL conectado**. Si MySQL está apagado, el frontend conserva el
modo local para que la demostración siga funcionando.

Las instrucciones detalladas están en `database/IMPORTAR_EN_WORKBENCH.md`.

## OWASP ZAP en Windows y Kali Linux

### Práctica de inicio de sesión en Windows

La [guía de ZAP para Windows](docs/PRACTICA-ZAP-WINDOWS-LOGIN.md) incluye los
pasos, el informe y las evidencias reales del transporte HTTP de la contraseña
y del límite de intentos con Fuzzer. El bloqueo aparece en el intento total 9,
pero una sesión nueva permite volver a intentar con la misma cuenta.

En el equipo donde se preparó el laboratorio, ejecuta
[`INICIAR_LABORATORIO_ZAP.bat`](INICIAR_LABORATORIO_ZAP.bat). Utiliza el PHP
portable y la base de demostración existentes en `tmp/zap-lab/`, MySQL aislado
en `127.0.0.1:13306`, frontend en 8080 y API en 8081. Configura el proxy de ZAP
en **8090**. Conserva `tmp/zap-lab/`: está excluido de Git y el iniciador no
descarga dependencias ni crea o importa bases de datos.

### Kali Linux en VirtualBox

Para exponer la aplicación únicamente durante la práctica de seguridad,
inicia MySQL y ejecuta `INICIAR_PARA_ZAP.bat`. Con el adaptador de Kali en modo
NAT, abre `http://10.0.2.2:8080/` desde Kali y usa esa misma dirección como
objetivo en ZAP. La guía completa está en `docs/OWASP-ZAP-KALI.md`.

La presentación [`Analisis_OWASP_ZAP_Corazones_Limenos.pptx`](docs/Analisis_OWASP_ZAP_Corazones_Limenos.pptx)
explica las alertas, los códigos OWASP/WSTG/CWE/WASC y el plan de remediación.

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
