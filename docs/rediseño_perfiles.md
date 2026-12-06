# Rediseño del selector de perfiles

Implementado en la rama `feature/perfiles-ui-manga`. Antes de modificar la pantalla se creó el respaldo `C:/Users/Santiago/AppData/Local/Temp/ecos-perfiles-ui-respaldo-20261202-214048.zip`, que incluye los scripts y la escena existentes.

La pantalla conserva el fondo dimensional, logo y arte naranja de Vegetto. El panel izquierdo consulta cada ConfigFile seleccionado para mostrar nombre, avatar, capítulo, partidas, victorias y monedas. La fecha de última partida muestra «Sin registros» porque el sistema actual no guarda ese dato. Las tarjetas seleccionan y el botón CONTINUAR entra al menú. Enter desde una tarjeta confirma al jugador. El foco desplaza la lista y actualiza la selección. Tab recorre las acciones secundarias. Escape vuelve de los formularios a la lista.

Los cambios funcionales se concentran en `scripts/ui/profiles_screen.gd`. Las pruebas y capturas nuevas están en `tests/test_profiles_ui.gd`, `tests/test_profiles_ui.tscn` y `docs/capturas_perfiles_redisenados`.

Se ejecutó Godot con datos temporales y se capturaron las seis vistas solicitadas y tres resoluciones adicionales. Las pruebas verifican nueve perfiles, datos dinámicos, foco, señal de selección por ratón, creación y ajustes. La batería `test_local_profiles` pasó, incluidos invitado, persistencia, migración con respaldo, aislamiento y acceso al menú. Las capturas corresponden a perfiles de prueba. La navegación usa las acciones UI existentes de Godot. La prueba automatizada de selección por ratón invoca la señal del botón. No se probó un mando físico.

## Integración futura de base de datos

La persistencia actual utiliza ConfigFile a través de Profiles y SaveManager. No se encontró SQLite ni un segundo almacén relacional.

Los puntos de integración son `Profiles.ids`, `Profiles.data`, `Profiles.create_profile`, `Profiles.edit_identity` y `Profiles.choose`. Un repositorio SQLite puede implementar esas operaciones conservando la API utilizada por la pantalla. Conviene modelar perfiles, estadísticas, recompensas, desbloqueos y decisiones con claves de perfil y una migración transaccional desde los ConfigFile respaldados. El nombre visible debe permanecer separado del identificador. La selección de tarjetas se mantiene como estado temporal de UI.

La autorización del laboratorio continúa pasando por `Profiles.can_admin`. La interfaz solo ofrece ese acceso cuando el servicio lo autoriza.
