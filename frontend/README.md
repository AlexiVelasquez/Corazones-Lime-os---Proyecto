# Frontend Angular

Este módulo contiene únicamente la interfaz web de Corazones Limeños.

## Contenido

- `src/app`: páginas, componentes, guards, reglas del cliente y servicios.
- `src/styles.css`: estilos globales.
- `public`: archivos estáticos.

## Ejecución

Los comandos se ejecutan desde la raíz del repositorio:

La autenticación requiere HTTPS y una API disponible en `/api.php` bajo el
mismo origen. Para ejecutar el flujo completo usa `ABRIR_PAGINA_HTTPS.bat` desde
la raíz del repositorio. `npm run start:frontend` sirve únicamente como vista
previa de desarrollo; no permite enviar credenciales por HTTP.

## Pruebas

```powershell
npm run test:unit -- --watch=false
```

