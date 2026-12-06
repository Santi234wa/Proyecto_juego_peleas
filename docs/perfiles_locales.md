# Perfiles locales y laboratorio de ECOS

La rama de desarrollo es `feature/perfiles-locales`. El punto de recuperación anterior a la integración es `364ea3d`.

## Uso

Al terminar o saltar la apertura aparece el selector. Cada perfil tiene nombre, avatar y volumen propios. El invitado utiliza un archivo independiente que puede volver a abrirse en este equipo. Desde **Perfil** en el menú se puede cambiar de jugador o editar el perfil activo.

Con el ejecutable de Godot del editor, desde la carpeta que contiene `project.godot`, se activa el laboratorio con:

```powershell
& 'C:/Users/Santiago/Desktop/Godot_v4.7.2-stable_win64_console.exe' --path . -- --ecos-admin
```

Después de entrar al juego, abrir **Perfil → Laboratorio de desarrollo**. El servicio comprueba la característica de compilación `editor`, el argumento explícito y la existencia de una sesión local. El laboratorio es una herramienta de desarrollo del equipo. Las exportaciones de distribución carecen de la característica requerida. Toda persona con acceso a los archivos locales del sistema operativo puede leer o modificar sus guardados.

## Archivos y datos

| Archivos | Función |
| --- | --- |
| `project.godot`, `scripts/autoloads/profiles.gd` | Registro del servicio, selección, migración, estadísticas y aislamiento del laboratorio. |
| `scripts/autoloads/save_manager.gd` | Carga compatible de desbloqueos y diagnóstico de errores de guardado. |
| `scripts/cinematics/intro_cinematic.gd`, `scripts/ui/main_menu.gd` | Entrega de la apertura al selector y acceso al perfil desde el menú. |
| `scenes/ui/profiles.tscn`, `scripts/ui/profiles_screen.gd` | Creación, entrada rápida, invitado, edición y preferencias. |
| `scenes/ui/admin.tscn`, `scripts/ui/admin_screen.gd`, `scripts/ui/profile_layout.gd` | Siete secciones del panel y composición visual compartida. |
| `scripts/ai/enemy_ai.gd`, `scripts/ui/round_timer_ui.gd` | Consulta del cálculo existente de reacción y temporizador configurable dentro del laboratorio. |
| `tests/test_local_profiles.gd`, `tests/test_local_profiles.tscn`, `tests/test_startup_intro.gd` | Pruebas de aislamiento, segunda ejecución y flujo de apertura. |
| `docs/capturas_perfiles/` | Capturas obtenidas del viewport de Godot a 1152 × 648. |

La migración lee `user://save_data.cfg`, guarda una copia comprobada por SHA-256 en `user://profiles/original.bak` y publica un perfil llamado **Mi partida original**. Conserva las secciones existentes, incluidas economía, recompensas de capítulos, tienda, decisiones, finales y memoria de IA. Los perfiles nuevos utilizan identificadores aleatorios independientes del nombre visible.

Las estadísticas nuevas cuentan los resultados desde la integración, desde la perspectiva de J1. La duración media usa partidas terminadas con temporización disponible. El panel identifica los capítulos completados por su recompensa registrada. El diagnóstico muestra hasta 64 eventos instrumentados de la sesión, con fecha, categoría y escena. La copia de trabajo del laboratorio se encuentra en `user://ecos_lab`. El reinicio de la IA de prueba requiere confirmación y genera un respaldo allí. Volver al menú principal restaura el perfil activo.

## Validación

Se usaron directorios de datos temporales. Se ejecutaron la migración repetida, la comparación de hashes, el cambio de perfil e invitado, el reinicio real del proceso, la entrada al menú, la autorización del panel y el rechazo de operaciones sin permiso. Se ejecutaron compras en copia, un combate con vida y reloj experimentales y una prueba de capítulo. Se verificó la integridad del perfil al salir. Las capturas muestran datos de prueba.

Se ejecutaron las 37 suites previas. Pasaron, entre otras, apertura completa y salto, adaptación de la IA, Ki entre rondas, entrenamiento, contacto, tienda y K.O. El K.O. necesitó una segunda ejecución aislada. Algunas suites heredadas siguen con incidencias:

- `test_character_attack_animations` espera fotogramas y animaciones que los recursos actuales no exponen.
- `test_power_scale` espera valores de vida previos al ajuste del 40 %.
- `test_stage3_vegetto_maps` espera otros valores de vida y un cuarto paso en el combo de Vegetto.
- `test_player2_madara_controls` falla en la expectativa de avance de Madara al atacar como J2.
- `test_hud_integration` señala diferencias en la comprobación de vida crítica.
- `test_goku_ultimate.gd` contiene un error de sintaxis previo en su primera línea y Godot no pudo ejecutar sus comprobaciones.

La validación de distribución fue por comprobación de la condición de compilación y rechazo de operaciones en una ejecución sin permiso. No se generó un paquete de distribución.
