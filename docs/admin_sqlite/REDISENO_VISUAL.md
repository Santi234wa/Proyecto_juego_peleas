# Rediseño visual del panel administrativo

El panel se abre desde **ECOS Admin** en el escritorio. La rama de trabajo es `feature/admin-visual`. Se creó un respaldo ZIP del script y la escena existentes antes de editar, en el directorio temporal de Windows, con prefijo `ecos-admin-visual-`.

## Presentación

El resumen distribuye perfiles, partidas registradas, victorias J1, derrotas J1 y cambios administrativos en cinco tarjetas. La actividad muestra los dos eventos más recientes de la auditoría existente. El gráfico representa los avatares configurados en los perfiles. Si está vacío, muestra «Sin datos».

El estado de SQLite comprueba la conexión disponible, y la autorización consulta el verificador existente. El estado de los respaldos distingue entre archivos disponibles y copias que se crearán al confirmar futuras operaciones. La versión muestra «Sin publicar» cuando el proyecto carece de un valor definido.

La navegación angular identifica la sección seleccionada. Cerrar panel se sitúa separado de las herramientas. Se reutilizan el logo, el arte manga de Goku y el fondo dimensional. La única transición nueva es un fundido breve al cambiar de sección.

Los jugadores aparecen como fichas con nombre, avatar, monedas y capítulo consultado mediante la API de lectura existente. Los productos de tienda y desbloqueos se presentan en dos columnas. Las acciones destacadas tienen acento naranja. Las acciones destructivas se distinguen en rojo. Los eventos de auditoría se muestran en bloques con fecha, operación, destino, valores y confirmación.

## Archivos de esta tarea

- `scripts/ui/sqlite_admin.gd` reorganiza las vistas y conserva sus callbacks y consultas SQL.
- `scripts/ui/admin_visual_layout.gd` contiene la composición exclusiva del administrador, los paneles, botones y navegación.
- `scripts/ui/admin_avatar_chart.gd` dibuja el gráfico de avatares con la API nativa de Godot.
- `tests/test_admin_visual.gd` y `tests/test_admin_visual.tscn` comprueban resoluciones, formulario, navegación y gráfico vacío.
- `docs/capturas_admin_redisenado/` contiene capturas reales de las cinco secciones y del resumen en tres resoluciones.

## Verificación

Se compararon los literales de todas las consultas `service.rows` antes y después y sus conjuntos son idénticos. El servicio de administración, el esquema de SQLite y el mecanismo de autorización no forman parte de los cambios de esta tarea.

Se ejecutó la batería administrativa sobre una copia aislada de la base real. Pasaron sus 21 comprobaciones de operaciones, permisos, saldo, integridad, precio visible en la tienda y auditoría. Otro proceso de Godot recuperó catálogo y auditoría. Se verificó que el SHA-256 de la base real coincidía antes y después de las pruebas.

La batería visual se ejecutó a 960 × 540, 1280 × 720 y 1024 × 768. Comprobó que el resumen cabe verticalmente, el escalado mantiene márgenes, el formulario contiene su campo de nombre y la navegación marca la sección activa. También se instanció el gráfico vacío. Terminó con `ADMIN_VISUAL passed`.

Las capturas se generaron con el viewport de Godot sobre la copia de pruebas. Sus cantidades reflejan los datos de esa copia y las operaciones ejecutadas por las pruebas.

## Comparación

La versión anterior presentaba métricas como párrafos, botones rectangulares y contenido concentrado en una columna. La nueva usa tarjetas de métricas, actividad y gráfico en paralelo, bloques de estado, selección angular y productos en dos columnas.

[Captura anterior](../capturas_admin_sqlite/admin_0.png)

[Resumen rediseñado](../capturas_admin_redisenado/admin_0.png)

[Jugadores](../capturas_admin_redisenado/admin_1.png)

[Desbloqueos](../capturas_admin_redisenado/admin_2.png)

[Tienda](../capturas_admin_redisenado/admin_3.png)

[Auditoría](../capturas_admin_redisenado/admin_4.png)
