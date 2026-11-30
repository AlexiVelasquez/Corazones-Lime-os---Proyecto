-- Repara textos UTF-8 que fueron interpretados como Latin-1 durante una
-- importación anterior. El filtro hace que la migración sea idempotente y no
-- modifica los textos que ya están correctamente codificados.

SET NAMES utf8mb4;

UPDATE roles
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE roles
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE usuarios
SET nombres = CONVERT(CAST(CONVERT(nombres USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombres LIKE '%Ã%' OR BINARY nombres LIKE '%Â%';
UPDATE usuarios
SET apellidos = CONVERT(CAST(CONVERT(apellidos USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY apellidos LIKE '%Ã%' OR BINARY apellidos LIKE '%Â%';

UPDATE distritos
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE distritos
SET provincia = CONVERT(CAST(CONVERT(provincia USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY provincia LIKE '%Ã%' OR BINARY provincia LIKE '%Â%';

UPDATE albergues
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE albergues
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';
UPDATE albergues
SET direccion = CONVERT(CAST(CONVERT(direccion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY direccion LIKE '%Ã%' OR BINARY direccion LIKE '%Â%';

UPDATE categorias_articulo
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE categorias_articulo
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE campanas
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE campanas
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE puntos_recojo
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE puntos_recojo
SET direccion = CONVERT(CAST(CONVERT(direccion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY direccion LIKE '%Ã%' OR BINARY direccion LIKE '%Â%';
UPDATE puntos_recojo
SET referencia = CONVERT(CAST(CONVERT(referencia USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY referencia LIKE '%Ã%' OR BINARY referencia LIKE '%Â%';
UPDATE puntos_recojo
SET horario = CONVERT(CAST(CONVERT(horario USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY horario LIKE '%Ã%' OR BINARY horario LIKE '%Â%';

UPDATE donaciones
SET ubicacion_entrega = CONVERT(CAST(CONVERT(ubicacion_entrega USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY ubicacion_entrega LIKE '%Ã%' OR BINARY ubicacion_entrega LIKE '%Â%';
UPDATE donaciones
SET direccion = CONVERT(CAST(CONVERT(direccion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY direccion LIKE '%Ã%' OR BINARY direccion LIKE '%Â%';
UPDATE donaciones
SET referencia = CONVERT(CAST(CONVERT(referencia USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY referencia LIKE '%Ã%' OR BINARY referencia LIKE '%Â%';
UPDATE donaciones
SET horario_preferido = CONVERT(CAST(CONVERT(horario_preferido USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY horario_preferido LIKE '%Ã%' OR BINARY horario_preferido LIKE '%Â%';

UPDATE detalle_donacion
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE necesidades
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE voluntarios
SET nombres = CONVERT(CAST(CONVERT(nombres USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombres LIKE '%Ã%' OR BINARY nombres LIKE '%Â%';
UPDATE voluntarios
SET apellidos = CONVERT(CAST(CONVERT(apellidos USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY apellidos LIKE '%Ã%' OR BINARY apellidos LIKE '%Â%';

UPDATE rutas_recojo
SET vehiculo = CONVERT(CAST(CONVERT(vehiculo USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY vehiculo LIKE '%Ã%' OR BINARY vehiculo LIKE '%Â%';
UPDATE rutas_recojo
SET observaciones = CONVERT(CAST(CONVERT(observaciones USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY observaciones LIKE '%Ã%' OR BINARY observaciones LIKE '%Â%';

UPDATE seguimiento_donacion
SET comentario = CONVERT(CAST(CONVERT(comentario USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY comentario LIKE '%Ã%' OR BINARY comentario LIKE '%Â%';

UPDATE insignias
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE insignias
SET descripcion = CONVERT(CAST(CONVERT(descripcion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY descripcion LIKE '%Ã%' OR BINARY descripcion LIKE '%Â%';

UPDATE notificaciones
SET titulo = CONVERT(CAST(CONVERT(titulo USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY titulo LIKE '%Ã%' OR BINARY titulo LIKE '%Â%';
UPDATE notificaciones
SET mensaje = CONVERT(CAST(CONVERT(mensaje USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY mensaje LIKE '%Ã%' OR BINARY mensaje LIKE '%Â%';

UPDATE aliados_corporativos
SET razon_social = CONVERT(CAST(CONVERT(razon_social USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY razon_social LIKE '%Ã%' OR BINARY razon_social LIKE '%Â%';
UPDATE aliados_corporativos
SET contacto = CONVERT(CAST(CONVERT(contacto USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY contacto LIKE '%Ã%' OR BINARY contacto LIKE '%Â%';

UPDATE mensajes_contacto
SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre LIKE '%Ã%' OR BINARY nombre LIKE '%Â%';
UPDATE mensajes_contacto
SET asunto = CONVERT(CAST(CONVERT(asunto USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY asunto LIKE '%Ã%' OR BINARY asunto LIKE '%Â%';
UPDATE mensajes_contacto
SET mensaje = CONVERT(CAST(CONVERT(mensaje USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY mensaje LIKE '%Ã%' OR BINARY mensaje LIKE '%Â%';

UPDATE documentos_albergue
SET nombre_archivo = CONVERT(CAST(CONVERT(nombre_archivo USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY nombre_archivo LIKE '%Ã%' OR BINARY nombre_archivo LIKE '%Â%';
UPDATE documentos_albergue
SET observacion = CONVERT(CAST(CONVERT(observacion USING latin1) AS BINARY) USING utf8mb4)
WHERE BINARY observacion LIKE '%Ã%' OR BINARY observacion LIKE '%Â%';
