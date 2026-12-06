# SQLite en ECOS

La base del juego está en `%APPDATA%/Godot/app_userdata/peleas/ecos.sqlite`. Se crea al abrir el selector de perfiles. DB Browser for SQLite puede abrir ese archivo mediante **Abrir base de datos**. La pestaña **Examinar datos** permite consultar las tablas y **Ejecutar SQL** permite ejecutar `consultas.sql`.

## Integración real

El juego usa Godot SQLite 4.9, distribuido con licencia MIT, desde https://github.com/2shady4u/godot-sqlite/releases/tag/v4.9. El complemento está en `addons/godot-sqlite` y su licencia se conserva. Requiere Godot 4.7 como mínimo.

`SaveManager` mantiene su API pública. El adaptador `scripts/storage/profile_store.gd` implementa la interfaz usada por los guardados y delega los perfiles a `profile_database.gd`. El servicio Profiles sigue controlando la identidad y el perfil activo.

SQLite es la fuente de datos para los perfiles importados. Los ConfigFile anteriores se conservan como fuentes de recuperación. Las copias del laboratorio y los archivos temporales de pruebas siguen siendo ConfigFile independientes. Al entrar al laboratorio, la copia se construye a partir del estado actual de SQLite.

## Modelo relacional

| Tabla | Datos | Relación |
| --- | --- | --- |
| profiles | Identificador, nombre, avatar, revisión | Clave primaria id |
| wallets | Saldo actual, con restricción de saldo no negativo | Una por perfil |
| statistics | Métricas acumuladas importadas y nuevas | Varias por perfil |
| unlocks | Categoría e identificador de contenido | Clave compuesta impide duplicados |
| chapter_rewards | Capítulo y recompensa reclamada | Clave compuesta por perfil/capítulo |
| matches | Modo, personaje, ganador, duración y fecha | Varias partidas por perfil |
| coin_movements | Cambios de saldo y fecha | Varios movimientos por perfil |
| imports | Hash y ruta de respaldo de cada importación | Una por perfil |
| profile_values | Preferencias, narrativa y aprendizaje con tipos Godot | Clave compuesta por perfil/sección/campo |

Los valores secundarios de narrativa, preferencias y aprendizaje conservan su representación binaria de Godot. Se decodifican con objetos deshabilitados. Esta decisión mantiene compatibilidad con diccionarios narrativos y arrays existentes. Las monedas, perfiles, desbloqueos, recompensas, estadísticas e historial tienen columnas consultables directamente mediante SQL.

Los registros individuales de partidas comienzan con esta integración. Las estadísticas acumuladas previas se importan como métricas. El historial de movimientos comienza con el saldo importado y registra sus cambios posteriores.

## Integridad y migración

Antes de importar un perfil se copia a `<perfil>.cfg.pre-sqlite.bak` y se compara su SHA-256. Las inserciones se realizan dentro de una transacción. Un fallo provoca ROLLBACK. Una revisión por perfil impide que una copia antigua sobrescriba cambios recientes. Las consultas con datos variables usan parámetros enlazados.

Los archivos de partida originales y las copias de respaldo permanecen en disco. El identificador del perfil continúa siendo independiente de su nombre. Los perfiles invitados tienen su propia fila.

## Validación ejecutada

`tests/test_sqlite_profiles.tscn` probó creación, compra, recompensa única, integridad de SQLite y claves foráneas, conflicto entre dos escrituras, rechazo de saldo negativo con reversión, hashes del archivo original y respaldo, copia aislada del laboratorio, historial de partidas, movimientos de monedas e invitado. Terminó con cero fallos. El caso de saldo negativo provoca mensajes SQL esperados durante esa prueba.

Una segunda ejecución de Godot recuperó saldo y aprendizaje guardados. También pasaron las suites de perfiles locales e interfaz de perfiles. La suite de perfiles locales conserva un aviso de recurso en uso al cerrar su escenario de pruebas.

Se abrió el selector real y se importaron tres perfiles existentes. Se comprobó que los tres ConfigFile conservaron sus hashes. SQLite informó `integrity_check = ok` y cero violaciones de claves foráneas. Estas pruebas no ejecutaron partidas completas de todos los modos.

El esquema SQL y las consultas de demostración están junto a este documento. La base de datos personal se guarda fuera del repositorio y sus extensiones están excluidas de Git.
