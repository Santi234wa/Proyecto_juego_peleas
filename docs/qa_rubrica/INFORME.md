# Validación de DRAGON BALL: ECOS según la rúbrica

**Fecha · 4 de diciembre de 2026. Rama · feature/qa-rubrica.**

## Resultado y decisión

Las 15 baterías seleccionadas aprobaron sus comprobaciones. La batería general realizó 65 comprobaciones con cero fallos. Se reprodujo y corrigió el error que mostraba el final A después de elegir la ruta B cuando ambos finales ya estaban desbloqueados. La prueba específica pasó de un fallo a cero.

La evidencia permite demostrar las funcionalidades evaluadas en este equipo. Sigue pendiente una sesión manual de jugabilidad, audio y accesibilidad, así como estabilidad prolongada y rendimiento en otras configuraciones. Esta selección no incluye todas las pruebas heredadas del repositorio.

## 1. Planeación

El alcance, los casos identificados, los resultados esperados y la correspondencia con los requisitos están en [PLAN.md](PLAN.md). Los casos abarcan inicio, combate, colisiones, rondas, pausa, práctica, perfiles, SQLite, administración y narrativa.

Se priorizaron tres riesgos: pérdida de progreso, acciones administrativas no autorizadas e interrupciones del flujo de combate. Las ejecuciones utilizaron directorios APPDATA temporales, separados del guardado personal.

## 2. Ejecución y reproducibilidad

| Batería | Resultado |
| --- | --- |
| qa_full_playtest | 65 comprobaciones aprobadas |
| fighter_contact | Aprobada |
| combo_flow | Aprobada |
| adaptive_matches | Aprobada |
| training_mode | Aprobada |
| pause_menu | Aprobada |
| local_profiles | Aprobada |
| sqlite_profiles | Aprobada |
| sqlite_admin | 21 comprobaciones aprobadas |
| profiles_ui | Aprobada |
| admin_visual | Aprobada |
| perfect_guard | Aprobada |
| whiff_punish | Aprobada |
| story_presentation | Aprobada |
| ending_route | Dos rutas aprobadas después de la corrección |

Cada batería conserva su log en esta carpeta. [results.json](results.json) registra resultados, tiempos y muestras del sistema. No deben sumarse las 65 comprobaciones generales a las demás como si fueran casos independientes, porque existe solapamiento de cobertura.

El ejecutor puede repetirse desde la carpeta que contiene project.godot:

~~~powershell
python tools/validar_rubrica.py
~~~

Si Godot está en otra ubicación, definir ECOS_GODOT antes de ejecutar. El ejecutor comprueba la salida de las pruebas y retorna un código de error si fallan, falta la medición o cambia el hash de la base personal.

La prueba de límite de saldo genera un error SQL intencional al intentar un saldo negativo. Esa operación debe revertirse. La suite de perfiles también registró avisos de recursos pendientes al terminar su escenario de pruebas. Se conservan en el log para investigación y no se consideran demostración de estabilidad prolongada.

Las [capturas de evidencia](evidencias/) provienen de Godot ejecutado sobre datos temporales. No contienen resultados inventados.

## 3. Seguridad y diseño de interacción

| Prioridad | Riesgo | Evidencia y estado |
| --- | --- | --- |
| Alta | Pérdida o mezcla de progreso | Perfiles aislados, migración con respaldo y hashes, transacciones y rechazo de escrituras antiguas comprobados |
| Alta | Modificar datos desde una cuenta no autorizada | El servicio administrativo rechazó un SID diferente en la prueba |
| Alta | Borrado accidental de un perfil activo | El servicio lo rechazó. El borrado de un perfil de prueba conservó integridad y auditoría |
| Alta | Compras o recompensas duplicadas | Compra, saldo, concesión gratuita y recompensa única comprobados |
| Media | Nombre o ruta inválidos | Se rechazaron nombres numéricos, dígitos mezclados, dígitos Unicode y rutas inválidas |
| Media | Panel fuera de pantalla | Pruebas de perfiles y administrador en distintas resoluciones aprobadas |
| Media | Flujo de pausa o historia bloqueado | Pausa, retorno y lectura de diálogos evaluados por pruebas |
| Media | Acceso local a los archivos | Quien utiliza la misma cuenta Windows tiene acceso a sus datos. La herramienta es de desarrollo local |
| Pendiente | Usabilidad, audio y accesibilidad | Se requiere observación humana y prueba con mando físico |
| No aplica al alcance actual | Validación de servidor multijugador | El proyecto evaluado usa perfiles locales y no dispone de backend multijugador |

Las consultas administrativas usan parámetros y las modificaciones se registran con su auditoría. Esta revisión y sus pruebas no constituyen una auditoría de penetración completa ni validan administración remota.

### Sesión manual pendiente

Registrar una ejecución real por tarea, con tiempo, errores observados y comentario del participante. Evitar nombres personales en las evidencias.

| Tarea | Qué observar |
| --- | --- |
| Crear un perfil y empezar LOCAL | Comprensión de botones, foco, errores de navegación y tiempo hasta el combate |
| Jugar una ronda con otra persona | Respuesta de controles, distribución del teclado y dificultad para enlazar golpes |
| Pausar y regresar al combate | Comprensión de la selección y recuperación del control |
| Leer un diálogo y avanzar | Legibilidad, velocidad de escritura y claridad de Enter |
| Probar audio y opciones | Balance entre música y efectos, comprensión de las preferencias |
| Probar mando y otras necesidades de acceso | Navegación, indicadores de foco y barreras encontradas |

## 4. Código y rendimiento

### Corrección demostrable

**Defecto QA-N02.** La presentación consultaba si A pertenecía al historial de finales desbloqueados. Ese historial podía contener tanto A como B.

**Reproducción.** Desbloquear ambos, registrar la última decisión como B y abrir el resultado del capítulo 6. El texto mostraba A.

**Corrección.** StoryManager obtiene la decisión de ruta más reciente. El resultado usa esa decisión para elegir la etiqueta. Los guardados antiguos sin decisiones utilizan el último final desbloqueado disponible.

**Evidencia.** [final_antes.log](final_antes.log) contiene un fallo para B. [final_despues.log](final_despues.log) contiene ambas rutas aprobadas. La batería general y la de presentación narrativa aprobaron después de la corrección.

Los cambios de juego de esta tarea se limitan a ese método de StoryManager y su uso en la etiqueta final. Los demás archivos nuevos instrumentan pruebas y documentación.

![Comparación del tiempo por cuadro y FPS por escenario](evidencias/rendimiento_por_escenario.png)

El percentil 95 indica el tiempo en el que terminó aproximadamente el 95 % de los cuadros. La figura corresponde a la medición inicial, anterior al pulido visual del combate.

### Condiciones de rendimiento

- Godot 4.7.2, Compatibility/OpenGL, 1152 × 648.
- Intel Core i5-1135G7 e Intel Iris Xe Graphics.
- Límite de 60 FPS, VSync desactivado durante la medición.
- Un segundo de calentamiento por escena.
- Menú medido durante cuatro segundos y cada combate durante seis.
- Goku contra Naruto, VS IA normal, con pulsaciones de ataque simuladas.
- Escenarios medidos secuencialmente, después de las baterías funcionales.

| Escenario | FPS medios | Cuadro p95 | Cuadro máximo | Memoria estática máxima de Godot |
| --- | --- | --- | --- | --- |
| Menú | 60,00 | 16,72 ms | 16,82 ms | 85,55 MiB |
| Torneo | 59,90 | 17,52 ms | 40,59 ms | 88,67 MiB |
| Valle del Fin | 60,01 | 17,56 ms | 19,89 ms | 89,37 MiB |
| Dimensión de los Ecos | 60,01 | 17,79 ms | 20,38 ms | 90,02 MiB |

El percentil 95 indica que aproximadamente el 95 % de los intervalos medidos quedó por debajo de ese tiempo.

La CPU media del proceso fue 4,15 % de la capacidad total de los procesadores lógicos, con máximo de 14,03 %. La memoria residente máxima del proceso fue 387,73 MiB. Estas cifras cubren la ejecución completa del benchmark, incluidas las transiciones. La memoria estática de Godot y la memoria residente del proceso son mediciones distintas.

El promedio se mantuvo alrededor de 60 FPS. El objetivo estricto de 16,67 ms en el percentil 95 no se cumplió en los combates. El pico de 40,59 ms en Torneo requiere más muestreo y perfilado antes de atribuir una causa.

No se midieron utilización, memoria ni tiempos de GPU. La identificación de la tarjeta gráfica no equivale a medir su carga.

El monitor interno TIME_PROCESS de Godot produjo valores incompatibles con los intervalos de cuadro capturados. Se conservó como diagnóstico en los datos originales y se excluyó de las conclusiones. Los FPS y tiempos de cuadro publicados usan reloj real. La CPU y memoria residente se obtuvieron mediante APIs de Windows sobre el proceso de renderizado.

Las muestras están en [performance_raw.json](performance_raw.json), [performance.csv](performance.csv) y results.json. La duración corta y la presencia de otras aplicaciones en el equipo impiden extrapolar estos datos a sesiones prolongadas o a otros ordenadores.

## 5. Uso crítico de IA y conclusión

Codex ayudó a proponer el plan, reutilizar las pruebas, implementar el ejecutor, instrumentar rendimiento y corregir la etiqueta final. Las afirmaciones del informe se contrastaron con código, salidas reales y mediciones.

Se corrigieron dos errores de instrumentación durante el trabajo: una prueba que esperaba un cuadro renderizado se había lanzado sin renderizador, y la medición de CPU debía observar el ejecutable de renderizado, no el lanzador de consola. La ejecución final usa esos ajustes. Los valores inconsistentes del monitor TIME_PROCESS se descartaron del juicio de rendimiento.

La IA del videojuego se evaluó aparte. Su adaptación conserva hábitos de acciones del jugador y modifica respuestas y tiempos de reacción. La prueba de persistencia aprobó. La percepción humana de una dificultad justa sigue pendiente.

La decisión actual es presentar las funcionalidades verificadas, la corrección QA-N02 y las mediciones con sus límites explícitos. Para cerrar la validación faltan la sesión manual, una prueba de estabilidad prolongada, revisión del pico de Torneo, medición de GPU con una herramienta apropiada y evaluación de otras configuraciones.

El trabajo reúne evidencia para los cinco criterios de la rúbrica. La calificación corresponde al docente.
