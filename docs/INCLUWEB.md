# Accesibilidad con Incluweb

Corazones Limeños incluye el widget local de Incluweb en todas las rutas,
tanto en Angular como en la versión portable. El botón verde de accesibilidad
aparece abajo a la izquierda. Las herramientas conservan el comportamiento y
las preferencias del plugin original.

## Modo de integración

Se utiliza **modo local de demostración**, elegido para este proyecto. No se
consulta la API de Incluweb ni se necesita `data-site-id`. Esto no equivale a
una instalación autorizada desde el panel de Incluweb.

`src/index.html` carga `public/vendor/incluweb/widget.js`. Ese archivo incluye
las herramientas, los estilos, los iconos, el logo y las fuentes. No carga la
página de demo ni sus estilos de presentación. La política de seguridad
existente permite estos recursos locales, estilos insertados y fuentes `data:`.

La entrada `tools/incluweb-local.js` inicia una sola instancia fuera del árbol
de Angular, por lo que navegar entre rutas no duplica el widget. La apariencia
se configura en esa entrada: verde `#006a3b`, posición inferior izquierda y
etiqueta accesible «Accesibilidad».

## Actualizar desde el plugin local

La carpeta original no se modifica. Debe tener sus dependencias instaladas.
Desde la raíz de Corazones Limeños:

```powershell
npm run build:incluweb -- "D:\universidad\calidad\incluweb-widget"
npm run build:portable
```

El primer comando recompila el widget utilizando Vite y las dependencias de
su carpeta de origen. El segundo actualiza la aplicación portable. Los builds
normales de Angular y el uso de la versión portable no necesitan esa carpeta
de origen ni las dependencias de Incluweb.

Para una futura conexión al panel debe usarse la entrada original `src/embed.ts`
del plugin, con el ID del sitio y la URL real de la API. También habrá que
permitir ese origen en `connect-src` de los servidores utilizados.

## Comprobación manual

1. Ejecutar `npm start` o `INICIAR_SIN_INSTALAR.bat`.
2. Abrir el botón «Accesibilidad» con ratón o teclado.
3. Probar el tamaño de texto y el resaltado de enlaces.
4. Restablecer los ajustes y navegar a otra ruta: debe quedar un solo botón.

El lector de texto utiliza las voces disponibles en el navegador o sistema;
la disponibilidad sin conexión de cada voz depende del equipo.
