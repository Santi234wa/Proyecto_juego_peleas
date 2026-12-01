# Integración de ECOS — 2026-12-01

## Estado y recuperación

- Repositorio: Santi234wa/Proyecto_juego_peleas. Rama de trabajo: feature/goku-combo.
- Inicio limpio en 4583a9f. Fetch confirmó divergencia real de 8 commits de desarrollo y 5 de main.
- Respaldo local: backup/pre-integracion-ecos-20261201 → 4583a9fd63586e97b59f9689fc7c70751705403a.
- Merge normal local: b9bdb75, padres 4583a9f y c358832 (origin/main). Sin conflictos, sin reescrituras.
- main local (7271ad7) ya era ancestro del desarrollo; sus cuatro commits locales tampoco se pierden.
- No se alteró backup/pre-goku-combo-20261114. No se hizo push de esta integración a ninguna rama.

## Conservación

La comparación del merge contra el respaldo contiene únicamente los cuatro SVG de docs/diagramas_visuales y su README. Scripts, escenas, personajes, estadísticas, animaciones, combate, ultimates, cut-ins, HUD, tienda, historia, escenarios y project.godot permanecen idénticos a 4583a9f. Los SVG y el README son idénticos a origin/main. Los commits de ambos padres son ancestros del merge.

## Ejecución y aislamiento

Godot 4.7.2 local; pruebas headless y repeticiones con OpenGL real a 60 FPS para las que necesitan capturas o temporización. APPDATA temporal por batería: el guardado personal no se usa para escribir. Las pruebas antiguas de historia se repitieron con una copia del save personal dentro de otro APPDATA temporal. Algunas pruebas con tipos CharacterBase fallan al compilar como --script antes de iniciar autoloads; integration_test_bootstrap.gd carga esas pruebas después del arranque y conserva sus aserciones originales. No se consideró PASS un timeout ni una salida cero que incluyera errores.

## Resultados finales por prueba

| Prueba | Resultado final | Observación |
|---|---|---|
| test_all_special_projectiles.gd | PASS |  |
| test_character_attack_animations.gd | FAIL | 14 comprobaciones fallan: espera los sprites del Goku nuevo (punch_1, hurt y 12 frames), anteriores a la restauración. Arranque directo también falla por tipos/autoloads; con bootstrap ejecuta y devuelve 14. |
| test_combat_spawning.gd | PASS |  |
| test_combo_flow.gd | PASS |  |
| test_dash.gd | PASS |  |
| test_dimension_ambience.gd | PASS |  |
| test_dimension_animated.gd | PASS |  |
| test_goku_ultimate.gd | PASS |  |
| test_hud_integration.gd | PASS |  |
| test_integration_integrity.gd | PASS |  |
| test_ko_cinematic.gd | FAIL | 20 comprobaciones, 4 fallos: resultado de ronda y prompt tras KO de Naruto/Madara. Reproducido con renderizado real. No prueba todavía si es un plazo incorrecto del test o fallo del flujo: prioridad alta antes de aprobar. |
| test_madara.gd | PASS |  |
| test_madara_ultimate.gd | PASS |  |
| test_main_menu_backgrounds.gd | PASS |  |
| test_manga_hud.gd | TIMEOUT | Aserción en línea 23 (Ki > 0.99); la ejecución registra una ultimate no ordenada por esta prueba y consume 70 Ki. Se interrumpe por timeout tras fallar. Reproducido con renderizado; causa pendiente. La integración del HUD más reciente sí pasa. |
| test_naruto_player_assignment.gd | PASS |  |
| test_naruto_ultimate.gd | PASS |  |
| test_p2_all_fighters.gd | PASS |  |
| test_pause_menu.gd | PASS |  |
| test_perfect_guard.gd | PASS |  |
| test_player2_madara_controls.gd | PASS |  |
| test_power_scale.gd | PASS |  |
| test_shop_and_collision.gd | PASS |  |
| test_stage1_ecos.gd | PASS | copia aislada del guardado |
| test_stage2a_ecos.gd | PASS | copia aislada del guardado |
| test_stage3_vegetto_maps.gd | FAIL | 102 comprobaciones pasan, 2 fallan: espera paso 4 y reinicio del combo; contrasta con el combo actual. No se cambia balance ni combo para satisfacer un test antiguo. |
| test_story_presentation.gd | PASS |  |
| test_torneo_ambient.gd | PASS |  |
| test_training_lab.gd | PASS |  |
| test_training_mode.gd | PASS |  |
| test_valle_ambient.gd | PASS |  |
| test_valley_ambience.gd | PASS |  |
| test_vegetto_ultimate.gd | PASS |  |

Total: 33 pruebas distintas. 29 PASS, 3 FAIL, 1 TIMEOUT.

Las ejecuciones iniciales y repeticiones se conservan por separado en tools/integration_*results.json; los logs completos están en tools/*.log (ignorados en Git). Ningún fallo inicial se borró de esos registros.

## Integridad y presentación

- El editor importa project.godot. La prueba adicional carga todos los .gd, .tscn y .tres de scripts/scenes/resources: cero fallos de carga.
- Los cinco autoloads están presentes. Menú, ambos selectores, tienda y las tres arenas abren en ejecución.
- Los cuatro JPG de cut-in existen y cargan. Cada ultimate referencia el correspondiente; STRETCH_KEEP_ASPECT_COVERED conserva proporción recortando el exceso. No se alteró ninguna imagen.
- Capturas reales a 1152×648 de menú, selectores, tienda, combate, pausa y victoria: carpeta temporal ecos-integration-presentation-20261201/Godot/app_userdata/peleas. Revisadas las interfaces principales; esto no equivale a una prueba manual exhaustiva de todos los botones.
- Avisos previos: UID duplicado entre scenes/characters/goku.tscn y resources/characters/goku.tscn; UID inválido en copia resources/characters/naruto.tscn (Godot usa la ruta de texto). Prioridad media: sanear posteriormente.
- Auditoría de rutas: faltan fuentes PixelifySans/PressStart2P, sonidos de navegación y ambiente torneo_breeze. Son búsquedas opcionales con alternativa/comprobación previa; las escenas cargan. Las rutas alternativas resources/characters/madara.tscn y vegetto.tscn no existen, pero sus rutas principales scenes/characters sí. No se inventaron archivos ni se sustituyó arte.
- Archivos ignorados revisados: cachés .godot, perfiles temporales y logs. No se encontró código o arte fuente importante ignorado por las reglas de Git. La carpeta Animations con .gdignore se excluye de importación Godot, no de Git.

## Alcance y pendientes de historia

Los seis recursos de capítulos y decisiones/finales se verifican en las baterías stage1/stage2a. story_presentation recorre introducción, derrota, victoria y decisiones de capítulos 2–6. El capítulo 1 conserva su puesta en escena propia. Esto valida el esqueleto y persistencia, no una campaña terminada: capítulos 2–6 emplean presentación de diálogos genérica; faltan pulido narrativo, puesta en escena específica y una partida completa manual por cada ramificación/final. Goku UI y Vegetto Blue siguen siendo desbloqueos en desarrollo, no luchadores jugables.

## Recomendación

El merge preserva el proyecto y puede revisarse, pero NO se declara listo para actualizar main: quedan 4 pruebas con fallos/aserciones sin resolver, en especial el flujo de KO y la comprobación de Ki. No se introducen correcciones de combate ajenas al merge. Resolver o actualizar de forma justificada esas pruebas y volver a validar antes de aprobar. Detener aquí; autorización del usuario necesaria antes de actualizar main.
