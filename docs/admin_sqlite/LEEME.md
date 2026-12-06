# Administración SQLite de ECOS

## Abrir el panel

El acceso directo **ECOS Admin** del escritorio ejecuta `tools/admin/Abrir_admin.cmd`. También puede abrirse ese archivo directamente desde la carpeta del proyecto.

El lanzador inicia una instancia separada de Godot que entra directamente a `scenes/ui/sqlite_admin.tscn`. Cerrar el panel finaliza esa instancia. El menú principal y la apertura mantienen su flujo de juego.

La instalación local ya vinculó el panel al SID de la cuenta de Windows actual. La autorización está en `%APPDATA%/Godot/app_userdata/peleas/admin_access.cfg`, fuera del repositorio. El archivo tiene permisos para su propietario y SYSTEM. El servicio comprueba la característica de desarrollo del editor, el argumento explícito del lanzador y el SID de Windows antes de leer datos o modificar la base.

Esta es una herramienta local de desarrollo. Una persona que utilice la misma cuenta de Windows podrá abrirla. Un administrador del equipo puede tomar control de sus archivos. La administración entre computadoras requeriría un backend con autorización del servidor. Las exportaciones del juego carecen de la característica `editor` requerida por el servicio. No se generó un paquete exportado durante estas pruebas.

## Funciones

- Resumen de perfiles, estadísticas reales y auditoría.
- Crear perfiles y editar su nombre y avatar con validaciones.
- Eliminar un perfil con confirmación y respaldo. Se bloquea el perfil activo o el último utilizado por el juego. Para eliminar ese perfil, primero debe elegirse otro en el juego.
- Conceder las formas de la tienda gratuitamente. Se conserva el saldo y se evita duplicar el desbloqueo.
- Revocar exclusivamente concesiones administrativas registradas. Los productos conservan su condición de contenido en desarrollo.
- Cambiar precio, activar o desactivar productos y restaurar el último valor registrado.
- Consultar propietarios y los valores anteriores y nuevos de cada operación.

Para probar los cambios en la tienda, vuelve a abrirla en el juego. Los precios y la disponibilidad se consultan desde SQLite. Una compra valida de nuevo el precio dentro de la transacción de guardado.

## Respaldo y borrado

Cada operación administrativa ejecuta primero `VACUUM INTO` hacia `admin_backups`, junto a la base de datos activa. La eliminación SQL y su auditoría se confirman juntas mediante una transacción.

Los archivos ConfigFile anteriores se conservan. Una fila en `deleted_profiles` impide que un perfil eliminado reaparezca al detectar esos archivos antiguos. El historial administrativo conserva el identificador del perfil afectado después del borrado.

La migración del esquema 1 al 2 crea un respaldo antes de añadir las tablas nuevas. Conserva las tablas y filas existentes y publica los dos productos reales con precio inicial 600 únicamente cuando faltan.

## Estructura y relaciones

Las nueve tablas originales continúan disponibles. Se añadieron:

| Tabla | Clave | Contenido |
| --- | --- | --- |
| shop_products | id | Nombre, tipo, precio no negativo, disponibilidad y estado jugable |
| admin_grants | profile_id + product_id | Concesiones administrativas revocables |
| admin_audit | id | Operación, destino, elemento, valores anterior/nuevo, fecha UTC y SID del actor |
| deleted_profiles | id | Perfiles eliminados que deben excluirse de la importación antigua |

```mermaid
erDiagram
    profiles ||--|| wallets : saldo
    profiles ||--o{ statistics : metricas
    profiles ||--o{ profile_values : narrativa_y_preferencias
    profiles ||--o{ unlocks : contenido
    profiles ||--o{ chapter_rewards : recompensas
    profiles ||--o{ matches : partidas
    profiles ||--o{ coin_movements : movimientos
    profiles ||--o| imports : migracion
    profiles ||--o{ admin_grants : concesiones
    shop_products ||--o{ admin_grants : producto
```

`admin_audit` mantiene referencias lógicas al destino, sin una clave foránea que elimine el historial al borrar un perfil. `deleted_profiles` conserva el identificador eliminado.

Las operaciones CRUD se implementan en `admin_service.gd`. Create inserta perfil y saldo inicial. Read consulta perfiles y relaciones. Update modifica identidad o catálogo. Delete elimina dependencias y perfil, y registra una marca de eliminación. Las operaciones mutables validan autorización en el servicio, además del control de acceso de la pantalla.

Las consultas de lectura y los ejemplos parametrizados están en `consultas.sql`. El esquema completo actualizado está en `esquema.sql`.

## Archivos de esta integración

- `scripts/storage/admin_service.gd` — autorización local, copias consistentes, CRUD, concesiones, catálogo y auditoría.
- `scripts/ui/sqlite_admin.gd`, `scenes/ui/sqlite_admin.tscn` — ventana independiente.
- `scripts/storage/profile_database.gd` — migración aditiva, catálogo y validación del precio al comprar.
- `scripts/storage/profile_store.gd`, `scripts/autoloads/profiles.gd` — exclusión de perfiles eliminados y compatibilidad con perfiles creados directamente en SQLite.
- `scripts/autoloads/save_manager.gd`, `scripts/ui/shop.gd` — precio y disponibilidad consultados desde SQL.
- `tools/admin/` — instalador local y lanzadores.
- `tests/test_sqlite_admin.gd`, `tests/test_sqlite_admin.tscn` — pruebas sobre una copia.
- `docs/capturas_admin_sqlite/` — capturas reales de Godot.

## Validación ejecutada

Se copió la base real con la API de respaldo de SQLite a un directorio temporal. Las pruebas administrativas se ejecutaron exclusivamente sobre esa copia. Se comprobó el SHA-256 de la base original antes y después, y se mantuvo idéntico.

Pasaron 21 comprobaciones del servicio y la integración, incluyendo creación, modificación, concesión gratuita con saldo intacto, prevención de duplicados, revocación permitida y rechazada, cambio de precio visible en la tienda real, desactivación y reactivación, compra al precio SQL, protección del perfil activo, eliminación de un perfil de prueba, exclusión posterior, integridad de SQLite, claves foráneas y auditoría persistente. Una cuenta SID distinta fue rechazada por el servicio.

Se ejecutó otro proceso de Godot sobre la misma copia y se recuperaron el precio modificado y la auditoría. Las suites de perfiles locales, SQLite y tienda/colisiones también pasaron. La prueba de restricción de saldo negativo genera errores SQL esperados mientras confirma la reversión.

Después de las pruebas se autorizó la cuenta propietaria en la instalación real y se inició el panel en modo headless para validar su arranque. La migración real conservó los tres perfiles, con cero acciones administrativas sobre ellos y `integrity_check=ok`.

Las capturas de las cinco secciones y de la tienda del juego proceden del viewport real de Godot sobre la copia de pruebas. La captura adicional de DB Browser quedó pendiente porque el controlador de ventanas no pudo dirigir entradas al diálogo nativo de apertura. Informó que el punto pertenecía a una ventana modal diferente del objetivo. La aplicación ya estaba abierta con la base real, y no se ejecutaron modificaciones desde su interfaz.

Para completar esa evidencia manual, abrir la base con DB Browser y capturar las tablas `shop_products`, `admin_audit` y `admin_grants`. El panel registra los cambios a medida que se realizan operaciones reales.

