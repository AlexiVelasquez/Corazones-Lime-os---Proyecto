# Práctica de ZAP en Windows para el inicio de sesión

Esta guía desarrolla los dos puntos de la consigna para **Corazones Limeños**: documentar el transporte de la contraseña del frontend al backend y comprobar el límite de intentos mediante **Fuzzer**. Se utiliza únicamente el proyecto local y su cuenta de demostración.

**Estado de este documento:** se revisó el código y se ejecutó el Fuzzer de ZAP 2.17.0 en Windows el **16 de noviembre de 2026, de 20:36:50 a 20:36:55, hora de Lima**. La serie terminó con **12 mensajes enviados, 0 errores y 100 % de progreso**. Hubo 7 respuestas 401 y 5 respuestas 429, además de la solicitud inicial de las 20:33:13 con 401. Una comprobación posterior confirmó que una sesión nueva permite volver a evaluar credenciales de la misma cuenta mientras la sesión original sigue bloqueada. Las evidencias reales están en `docs/zap/evidencias/`.

**Origen de las solicitudes:** la solicitud inicial del Fuzzer se generó con un script que envió `GET bootstrap` y un `POST login` a través del proxy de ZAP, con el formato utilizado por el frontend. Después, a las **20:43:54, hora de Lima**, se comprobó además el formulario real desde Chrome lanzado mediante **Manual Explore**: con MySQL conectado, el envío de `donante@calidad.pe` y la clave ficticia `ZapNavegador01!` produjo un POST HTTP a la API y recibió 401. Las capturas `05-frontend-login.png` y `06-peticion-desde-frontend.png` documentan esta segunda comprobación. Los apartados 2 y 3 permiten repetirla desde el navegador.

## 1 Preparar el proyecto

En este equipo quedó preparado un laboratorio aislado con **PHP 8.4.27**, **MySQL 9.7** y la base de demostración `corazones_limenos`, con 22 tablas y 5 usuarios. PHP y los datos del laboratorio se encuentran en `tmp/zap-lab/`. ZAP 2.17 presenta nombres en español o inglés según el idioma instalado.

1. Para volver a abrir este entorno, ejecuta `INICIAR_LABORATORIO_ZAP.bat` desde la raíz del proyecto. El script verifica los servicios existentes y arranca los que falten. Los procesos quedan activos al cerrar la ventana del iniciador.
2. Conserva `tmp/zap-lab/`: contiene el PHP portable, su configuración y la base ya creada. El iniciador no descarga dependencias ni inicializa o importa bases.
3. Este laboratorio usa MySQL solo en `127.0.0.1:13306`. No necesita el MySQL de XAMPP ni modifica una instancia habitual del puerto 3306. Rechaza `backend/config.local.php` porque ese archivo prevalecería sobre la conexión aislada; no lo crea ni lo modifica.
4. Si un puerto está ocupado por un proceso que no puede identificar como parte del laboratorio, el iniciador informa el conflicto y no termina ese proceso.
5. Verifica estas direcciones:

| Componente | Dirección |
|---|---|
| Formulario de ingreso | `http://127.0.0.1:8080/ingresar` |
| Comprobación de API y base | `http://127.0.0.1:8081/api.php?action=health` |
| Solicitud que se probará | `POST http://127.0.0.1:8081/api.php?action=login` |
| Proxy de ZAP | `127.0.0.1:8090` |
| MySQL del laboratorio | `127.0.0.1:13306` |

La comprobación de API respondió **200** con `{"ok":true,"database":"corazones_limenos"}` durante la preparación. La página visible por sí sola no basta: el proyecto tiene un modo local de demostración que puede funcionar sin backend. Para esta consigna necesitas capturar un POST real a la API.

El iniciador se verificó reiniciando los procesos PHP y frontend propios del laboratorio y ejecutándolo de nuevo para comprobar que reutiliza los servicios ya activos. La API y la página respondieron correctamente en ambas situaciones.

Si preparas otra computadora con XAMPP, el proyecto también incluye `INICIAR_CON_BASE_DE_DATOS.bat` y `database/IMPORTAR_EN_WORKBENCH.md`. El SQL completo elimina y recrea tablas: no lo vuelvas a importar sobre una base con información que quieras conservar. Los archivos de `tmp/` no se distribuyen mediante Git.

## 2 Configurar ZAP sin conflicto de puertos

1. Abre ZAP. Guarda la sesión de trabajo con un nombre reconocible, por ejemplo `Practica_Login_Corazones`.
2. Entra a **Herramientas / Tools → Opciones / Options → Red / Network → Servidores locales y proxies / Local Servers/Proxies**. Los textos pueden variar ligeramente con la traducción.
3. Configura el proxy principal con dirección `127.0.0.1` y puerto **8090**. Guarda los cambios. El puerto 8080 está reservado para el frontend.
4. Ve a **Inicio rápido / Quick Start → Exploración manual / Manual Explore**.
5. Escribe `http://127.0.0.1:8080/ingresar`, selecciona un navegador disponible y pulsa **Lanzar navegador / Launch Browser**. Usa ese navegador para toda la captura.
6. En **Historial / History**, comprueba que aparecen las solicitudes a los puertos 8080 y 8081. Una solicitud `GET` a `api.php?action=bootstrap` debe obtener la cookie de sesión y el token CSRF.

El navegador lanzado desde Manual Explore ya utiliza el proxy de ZAP. Si cambias el puerto del proxy después de lanzarlo, ciérralo y vuelve a lanzarlo. [Documentación oficial de exploración manual](https://www.zaproxy.org/docs/desktop/addons/quick-start/).

No hace falta ejecutar un escaneo activo general para estos dos ejercicios. La captura manual y el Fuzzer del login permiten reunir la evidencia específica.

## 3 Capturar la contraseña en tránsito

1. Comienza con un navegador de prueba sin una sesión anterior del proyecto. No realices otros intentos antes de esta captura.
2. En el formulario escribe el correo de demostración `donante@calidad.pe` y la contraseña deliberadamente incorrecta `ZAP_Incorrecta_00!`.
3. Pulsa **Iniciar sesión** una sola vez. La respuesta esperada es **401**, con el mensaje `Correo o contraseña incorrectos.`.
4. En el historial de ZAP selecciona exactamente **POST** `http://127.0.0.1:8081/api.php?action=login`. No selecciones la petición `OPTIONS` de CORS ni un archivo JavaScript.
5. Abre **Petición / Request** y revisa encabezados y cuerpo. Debe verse el equivalente a este ejemplo ilustrativo:

```http
POST /api.php?action=login HTTP/1.1
Host: 127.0.0.1:8081
Content-Type: application/json
Cookie: corazones_session=<valor de esta sesión>
X-CSRF-Token: <token de esta misma sesión>

{"email":"donante@calidad.pe","password":"ZAP_Incorrecta_00!"}
```

6. Guarda una captura que muestre **la URL con `http://` y el cuerpo que contiene `password`**. Guarda otra con el código y cuerpo de la respuesta 401. Usa solo credenciales ficticias; oculta cookie y token en las copias que compartas.

**Interpretación:** el arranque actual sirve la aplicación y la API por HTTP. En esta configuración no hay TLS para proteger la contraseña en tránsito. Que el campo de la pantalla aparezca con puntos o que la base guarde un hash no cifra el tráfico.

**Distinción esencial:** ver una contraseña en ZAP también es posible cuando ZAP intercepta HTTPS con un certificado de confianza. Por eso, la contraseña legible dentro del proxy no demuestra por sí sola una falla TLS: en esta práctica se debe documentar además el esquema **HTTP** del endpoint. La prueba sobre `127.0.0.1` es local y no demuestra que alguien en otra computadora haya capturado tráfico.

## 4 Ejecutar el Fuzzer sobre la contraseña

Mantén la misma solicitud capturada y la misma sesión durante toda esta prueba. El intento fallido del apartado anterior **ya cuenta como intento 1**.

1. En **Petición / Request**, selecciona únicamente `ZAP_Incorrecta_00!` dentro del valor `password`, sin seleccionar las comillas.
2. Haz clic derecho y elige **Fuzz…**. Alternativamente, usa **Ataque / Attack → Fuzz…** sobre la solicitud del historial.
3. En la ventana de Fuzzer, verifica que solo el valor de la contraseña sea la ubicación marcada.
4. Pulsa **Añadir / Add…** para configurar las cargas. Elige **File** y selecciona `docs/zap/contrasenas-prueba.txt`; también puedes usar **Strings** y pegar sus 12 líneas. Confirma la lista de cargas y vuelve al cuadro principal.
5. En **Opciones / Options**, configura **1 hilo** y **500 milisegundos** de espera entre solicitudes. Conserva el orden del archivo y evita reintentos automáticos que alteren el conteo, si tu versión ofrece esa opción.
6. Mantén sin cambios el correo, la cookie `corazones_session`, `X-CSRF-Token`, `Content-Type` y la estructura JSON. No actives autenticación forzada ni un procesador que cambie la sesión durante esta serie.
7. Pulsa **Iniciar Fuzzer / Start Fuzzer** y espera a que terminen las 12 solicitudes.
8. En la pestaña **Fuzzer**, revisa los códigos HTTP y abre las respuestas para leer el mensaje. No deduzcas el bloqueo solo por el tamaño de la respuesta.

Los valores preparados son claves ficticias distintas de `Demo123!`, la clave de la cuenta de demostración original. Si cambiaste la contraseña de esa cuenta, confirma que ninguna carga coincida con ella. Un inicio exitoso reinicia el contador y cambia la sesión/token, por lo que invalida esta serie de intentos fallidos.

El cuadro de Fuzzer permite seleccionar la ubicación, añadir cargas y consultar cada respuesta. Las cargas pueden proceder de un archivo o de cadenas pegadas manualmente. [Fuzzer](https://www.zaproxy.org/docs/desktop/addons/fuzzer/dialogue/), [cargas](https://www.zaproxy.org/docs/desktop/addons/fuzzer/payloads/) y [opciones](https://www.zaproxy.org/docs/desktop/addons/fuzzer/options/).

## 5 Registrar e interpretar los resultados

El código invoca `rate_limit('login', 8, 600)`: acepta hasta 8 intentos en una ventana móvil de 600 segundos **por sesión**. En la ejecución se utilizó una sesión inicialmente limpia, un único intento capturado y los 12 envíos consecutivos del Fuzzer dentro de esa ventana. La captura `03-resultados-fuzzer.png` muestra tanto la fila original como los 12 envíos.

| Solicitud | Intento total | Resultado esperado | Resultado observado |
|---|---:|---|---|
| Captura inicial | 1 | 401, credenciales incorrectas | 401 Unauthorized |
| Fuzzer 1 a 7 | 2 a 8 | 401, credenciales incorrectas | 7 respuestas 401 Unauthorized |
| Fuzzer 8 | 9 | 429, demasiados intentos | 429 Too Many Requests |
| Fuzzer 9 a 12 | 10 a 13 | 429, demasiados intentos | 4 respuestas 429 Too Many Requests |

La captura de opciones confirma **1 hilo y 500 ms** entre solicitudes. El cuadro conserva 3 reintentos posibles ante error de E/S; el resultado final indica 0 errores. La tabla muestra el cambio a 429 exactamente en el intento total 9, contando la petición original.

La captura `04-respuesta-429.png` confirmó el código **HTTP 429**, el mensaje de demasiados intentos y esta cabecera:

```http
Retry-After: 600
```

```json
{"error":"Demasiados intentos. Espera unos minutos antes de volver a intentar."}
```

**Recuperación tras la espera: pendiente de ejecución.** Para verificarla, espera 10 minutos después de finalizar la serie y reenvía una clave incorrecta con la misma sesión y su token válido. Se espera nuevamente 401. Registra la hora y el resultado real. El código anuncia siempre 600 segundos en `Retry-After`; el tiempo hasta que venza el intento más antiguo puede ser menor.

| Respuesta observada | Qué significa para esta prueba |
|---|---|
| 401 | La API rechazó las credenciales; por sí sola no indica bloqueo |
| 429 y mensaje de demasiados intentos | Actuó el limitador de solicitudes |
| 403 y `CSRF_INVALID` | Cookie/token ausentes o incompatibles; no valida el límite de intentos |
| 500 | Falló el servidor o la conexión/configuración; resolver antes de concluir |
| 200 | Puede haber autenticación correcta; revisar cuerpo y reiniciar una serie controlada |
| Sin POST a la API | Posible modo local o tráfico fuera del proxy; evidencia insuficiente |

Si obtienes 429 antes de lo esperado, comprueba si ya había intentos en esa sesión. Si no aparece 429, revisa cookie, token, número real de peticiones, tiempos y versión del código. Un 403 nunca debe presentarse como prueba de bloqueo por intentos.

## 6 Limitación del contador por sesión

El contador se guarda en `$_SESSION['rate_limits']['login']`. El código no lo vincula a una cuenta ni a un origen en un almacenamiento compartido. Por ello, una sesión nueva empieza con otro contador. Esta limitación se confirmó dinámicamente el **16 de noviembre de 2026 a las 20:39:35, hora de Lima**, mediante dos POST de prueba a través del proxy de ZAP:

| Condición | Respuesta observada |
|---|---|
| Sesión original con su token válido, misma cuenta y clave incorrecta | 429 y `Retry-After: 600` |
| Sesión nueva creada por `GET bootstrap` sin cookie anterior, con su propio token, misma cuenta y clave incorrecta | 401, `Correo o contraseña incorrectos.` |

El registro `comprobacion-sesiones.json` conserva solicitudes y respuestas sin exponer tokens ni cookies. No hubo una respuesta 403 que pudiera confundirse con el limitador. El resultado demuestra que el bloqueo de la sesión original no impide que otra sesión vuelva a intentar autenticar la misma cuenta; el 401 de la nueva sesión sigue siendo un rechazo de la contraseña, no un acceso exitoso.

Como comprobación adicional y limitada al laboratorio, después del bloqueo abre otra sesión de navegador de prueba, carga el formulario para obtener su propio bootstrap/token y realiza **un solo intento incorrecto** con la misma cuenta. Según el código se espera 401, mientras la sesión anterior conserva el bloqueo. Documenta el resultado real sin exponer los identificadores de sesión completos.

La conclusión confirmada es: **el límite funciona dentro de una misma sesión, pero puede eludirse obteniendo una sesión nueva y no protege suficientemente la cuenta frente a intentos repetidos entre sesiones**. La comprobación adicional de dos solicitudes está separada de la serie principal del Fuzzer.

## 7 Texto del informe basado en la revisión de código

### Objetivo y alcance

Se revisó el flujo de autenticación del proyecto Corazones Limeños para identificar cómo se transporta la contraseña desde Angular hasta la API PHP y cómo se limita la repetición de intentos. Se comprobó el código del formulario `/ingresar` y se ejecutó una prueba dinámica sobre la acción `login` en el entorno local HTTP mediante ZAP 2.17.0 para Windows y una cuenta de demostración. La solicitud inicial del Fuzzer fue generada por un script a través del proxy, con el formato utilizado por el frontend; las solicitudes repetidas se ejecutaron desde el Fuzzer gráfico. En una comprobación posterior se envió también el formulario real desde Chrome lanzado por ZAP y se capturó su POST a la API.

### Hallazgo sobre transporte de credenciales

El frontend construye la dirección de la API usando el protocolo de la página y envía los campos `email` y `password` mediante un POST JSON. El iniciador del proyecto utiliza HTTP en los puertos 8080 y 8081. En esta configuración, las credenciales carecen de cifrado TLS durante el transporte. Si se desplegara de esa forma a través de una red, un actor con acceso al trayecto de comunicación podría observarlas. La captura `01-peticion-http.png` muestra la solicitud de prueba usada como entrada al Fuzzer. La captura posterior `06-peticion-desde-frontend.png` demuestra directamente el envío desde Chrome: muestra el origen `http://127.0.0.1:8080`, el destino `http://127.0.0.1:8081/api.php?action=login`, el agente de navegador Chrome y la contraseña ficticia `ZapNavegador01!` dentro del JSON. El historial registra la respuesta 401 a las 20:43:54.

Se recomienda publicar frontend y API con HTTPS y certificados válidos, impedir que el endpoint de autenticación procese credenciales por HTTP y habilitar cookies `Secure` y HSTS después de comprobar el despliegue HTTPS. Si se utiliza un proxy inverso para TLS, PHP debe reconocer correctamente las conexiones seguras. Aplicar hash al almacenamiento de la contraseña es una protección distinta y no sustituye TLS.

### Control de intentos de inicio de sesión

El backend aplica un máximo de 8 intentos dentro de 600 segundos por sesión. Se observó una respuesta 401 en la petición inicial y otras siete respuestas 401 en el Fuzzer. El envío 8 del Fuzzer, correspondiente al intento total 9, recibió 429; los cuatro siguientes también recibieron 429. Se enviaron 12 cargas desde el Fuzzer, con 1 hilo, 500 ms de demora y 0 errores informados. El umbral observado coincide con el configurado en el código. La duración de la ventana se obtiene del código; la recuperación tras esperar 10 minutos todavía no se ha medido.

El almacenamiento exclusivo del contador en la sesión limita la protección: otra sesión obtiene un contador independiente. Una comprobación adicional registró 429 en la sesión original y 401 en una sesión nueva para la misma cuenta, confirmando que el contador puede eludirse al crear otra sesión. Se recomienda mantener el límite del lado servidor mediante almacenamiento compartido y combinar controles por cuenta y origen, con esperas progresivas y registro de eventos. El diseño debe evitar que el bloqueo de cuentas se convierta en una vía sencilla para impedir el acceso de usuarios legítimos.

### Conclusión de la revisión

Se confirmó mediante ZAP que el formulario real envía la contraseña desde Chrome hasta la API por HTTP sin TLS. En la prueba de repetición, la novena solicitud total de la misma sesión recibió 429, en concordancia con la configuración de 8 intentos en una ventana de 10 minutos. También se confirmó que una sesión nueva permite otro intento para la misma cuenta mientras la sesión original conserva el bloqueo. Por ello, la protección actual resulta insuficiente frente a intentos distribuidos entre sesiones. Deben corregirse tanto el transporte HTTP como el alcance del contador. No se ha demostrado una interceptación por terceros ni un acceso con una contraseña incorrecta. La recuperación después de esperar 10 minutos permanece sin ejecutar.

## 8 Evidencias de la entrega

Estas capturas ya existen y corresponden a la ejecución real:

| Archivo | Contenido |
|---|---|
| `docs/zap/evidencias/01-peticion-http.png` | Solicitud HTTP real y cuerpo con contraseña ficticia |
| `docs/zap/evidencias/02-opciones-fuzzer.png` | Configuración de 1 hilo y 500 ms |
| `docs/zap/evidencias/03-resultados-fuzzer.png` | Fila original 401 y 12 envíos; 7 respuestas 401, 5 respuestas 429 y 0 errores |
| `docs/zap/evidencias/04-respuesta-429.png` | Respuesta de bloqueo con HTTP 429, `Retry-After: 600` y mensaje |
| `docs/zap/evidencias/05-frontend-login.png` | Formulario real del proyecto en Chrome, abierto mediante ZAP |
| `docs/zap/evidencias/06-peticion-desde-frontend.png` | POST del navegador con origen 8080, destino HTTP 8081, clave ficticia y respuesta 401 en el historial |
| `docs/zap/evidencias/resultados-fuzzer.csv` | Exportación real de ZAP: 13 registros, incluido el original, con horas y códigos |
| `docs/zap/evidencias/comprobacion-sesiones.json` | Comprobación adicional: sesión original 429 y sesión nueva 401 para la misma cuenta |

Para una repetición propia o para ampliar la evidencia, guarda también:

| Archivo sugerido | Contenido requerido |
|---|---|
| `01-api-disponible.png` | Comprobación `health` satisfactoria |
| `02-login-http.png` | URL HTTP y cuerpo del POST con clave ficticia |
| `03-login-401.png` | Código y mensaje del intento inicial |
| `04-fuzzer-configuracion.png` | Campo seleccionado, 12 cargas, hilo y demora |
| `05-fuzzer-resultados.png` | Serie ordenada con los códigos 401 y 429 observados |
| `06-bloqueo-429.png` | Respuesta 429, mensaje y `Retry-After` |
| `07-recuperacion.png` | Hora y respuesta posterior a la espera, si se ejecutó |
| `08-sesion-nueva.png` | Prueba adicional de una sesión nueva, si se ejecutó |

Guarda las capturas originales y la sesión de ZAP localmente. En las copias para entregar oculta tokens y cookies. Exporta los resultados del Fuzzer si tu instalación ofrece esa opción; en caso contrario, conserva la captura de la tabla y las respuestas relevantes. Un informe automático de alertas no sustituye estas evidencias del límite de intentos.

Al repetir la práctica, conserva esta ejecución como referencia y registra la fecha, versión de ZAP, captura y resultado de tu nueva serie. Si no se ejecutó una comprobación adicional, déjala explícitamente pendiente.

## 9 Trazabilidad al código

| Evidencia de implementación | Archivo y líneas revisadas |
|---|---|
| URL de API y POST JSON | `src/app/database-api.ts`, líneas 22 y 29 a 36 |
| Campos del login | `src/app/database-api.ts`, línea 56 |
| Cookie de sesión | `backend/api.php`, líneas 6 a 14 |
| Comprobación CSRF | `backend/api.php`, líneas 79 a 92 y 327 a 328 |
| Contador por sesión y respuesta 429 | `backend/api.php`, líneas 95 a 112 |
| Configuración de 8 intentos y 600 segundos | `backend/api.php`, línea 331 |
| Rechazo 401 y limpieza tras éxito | `backend/api.php`, líneas 348 a 363 |
| Servidor HTTP local | `tools/iniciar-con-bd.ps1`, líneas 44 a 47 |

Las líneas corresponden a la revisión que originó esta guía y pueden cambiar si se modifica el código.
