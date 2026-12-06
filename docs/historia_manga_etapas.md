# Historia manga · Etapa verificable de integración

Rama `feature/historia-manga`. Respaldo previo de scripts, escenas y recursos narrativos en el directorio temporal del sistema, con nombre `ecos-historia-*.zip`.

## Auditoría

Los seis capítulos se definen en `resources/story/chapter_01.tres` a `chapter_06.tres`. StoryManager prepara cada combate y escucha el resultado real. Los capítulos 4 y 5 contienen decisiones. El capítulo 5 conserva los identificadores de los dos finales. SaveManager guarda progreso y recompensas por clave de capítulo en el archivo activo del perfil.

El capítulo 1 utilizaba un escenario propio con montañas poligonales y suelo verde. Instanciaba Dummy con un icono del editor. Sus diálogos y resultados tenían un controlador propio. Los capítulos 2–6 usan los mapas de combate y ChapterPresentation. El submenú «Capítulos» antes iniciaba directamente el capítulo actual.

## Trabajo integrado

- `scripts/story/manga_dialogue.gd` aporta el panel angular, franja de nombre, retrato recortado de las ilustraciones disponibles, título de capítulo, ajuste de texto y escalado uniforme.
- `scripts/story/story_stage.gd` integra ese panel, el arte dimensional existente, el bloqueo físico durante diálogos, el Eco y la recompensa del prólogo. La tarjeta final incorpora retrato, capítulo y siguiente encuentro.
- `scripts/story/unstable_echo.gd` extiende Dummy exclusivamente en este prólogo. Comparte animaciones existentes de Goku y las representa como silueta violeta. Se aproxima, ataca, reacciona y desaparece. Su daño provisional es 6 por contacto con intervalo de 1,25 s. Conserva la vida del objetivo anterior.
- `scripts/story/chapter_presentation.gd` utiliza el diálogo compartido en capítulos 2–6. Enter primero completa el texto y luego avanza. Oculta el HUD y pausa la IA durante la lectura. Las presentaciones usan pequeños desplazamientos iniciales de cámara. Los capítulos 5 y 6 aplican una variación de color a su escenario.
- `scripts/story/chapter_select.gd` y `scenes/story/chapter_select.tscn` muestran disponibilidad y recompensas registradas. Comprueban el desbloqueo también al iniciar un capítulo.
- `scripts/ui/main_menu.gd` conecta la acción «Capítulos» con el selector.

## Pruebas ejecutadas

`test_story_remodel.tscn` pasó con renderizado OpenGL y capturas reales. Comprueba el bloqueo de ambos luchadores durante el prólogo, el material del Eco, victoria real, desbloqueo del capítulo 2, recompensa repetida sin duplicación e introducciones pausadas de los capítulos 2–6.

`test_story_presentation.gd` pasó introducciones, derrota, victoria y decisiones de capítulos 2–6. `test_stage2a_ecos.tscn` pasó 8/8 comprobaciones con un guardado temporal. Se actualizaron las expectativas de presentación de las pruebas existentes.

Las capturas están en `docs/capturas_historia`. Incluyen prólogo, resultado, capítulos 2–6 y selector. Las pruebas utilizaron perfiles y guardados temporales.

## Trabajo que sigue pendiente del documento integral

Esta entrega cubre el sistema visual de diálogos y una primera reconstrucción jugable del prólogo. La remodelación integral tiene pendientes verificables.

El Eco usa animaciones y shader provisionales. Para su arte definitivo se requieren hojas transparentes con celdas coherentes de 64 × 80 píxeles, pivote en los pies, idle de 6 cuadros, desplazamiento de 8, ataque de 6, reacción de 3 y disolución de 8. La silueta debe conservar legibilidad con cuerpo oscuro, núcleo violeta y contorno energético.

El prólogo reutiliza la ilustración dimensional existente. Una ilustración exclusiva debería entregarse en 1152 × 648 con capas separadas de cielo, ruinas lejanas, ruinas medias, plataforma y partículas para un parallax real.

Los capítulos 2–6 necesitan una segunda etapa de dirección de escenas particular por capítulo, revisión editorial completa, progresión ambiental del combate final y tarjetas de recompensa con el mismo nivel de detalle. Sus desplazamientos de cámara y variaciones cromáticas actuales son una base de integración.

El selector ya funciona con bloqueos reales. Falta enriquecer su composición artística y completar validaciones de resoluciones y mando físico. La prueba de todos los finales y reintentos mediante partidas completas sigue pendiente. Las pruebas actuales recorren los estados y decisiones mediante los controladores.

El registro de recompensas permite reconocer capítulos completados. Repetirlos conserva esa marca y la recompensa única.
