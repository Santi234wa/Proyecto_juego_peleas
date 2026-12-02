# Apertura de DRAGON BALL: ECOS

Implementada en `feature/startup-cinematic`, con respaldo local `backup/pre-intro-startup-20261201` en 52390b7. Sin push y sin modificar main.

## Integración

`project.godot` inicia `scenes/cinematics/intro_cinematic.tscn`. La secuencia dura 11,4 segundos más una salida breve de 0,25 segundos. AnimationPlayer controla el reloj y los eventos de sonido; Tween completa la entrega al menú. El menú real se crea detrás de la apertura a los 10 segundos, con sus entradas deshabilitadas durante la transición. Cuando termina, se convierte en current_scene y la apertura completa se libera.

Las rutas existentes de regreso a `main_menu.tscn` se conservan: no pasan por esta apertura. No se cambió ningún script de Historia, autoload, personaje, combate, tienda, ultimate ni capítulo. No se escribe en el guardado.

## Archivos

- Modificado: `project.godot` (únicamente run/main_scene).
- Nuevos: `scenes/cinematics/intro_cinematic.tscn`, `scripts/cinematics/intro_cinematic.gd`, `intro_stage.gd`, `intro_audio.gd` y sus metadatos UID.
- Validación: `tests/test_startup_intro.gd`, `tools/validate_startup_intro.py`.
- Capturas: `docs/capturas_intro/`.

## Secuencia y recursos

Revisión de dirección: montaje de combate inspirado en el ritmo de Budokai 3, adaptado a nuestros sprites 2D. Se retiraron las cuatro tarjetas y los nombres sobreimpresos.

0–0,65 s: inserto de Goku. 0,65–3,85 s: carrera, golpe, respuesta aérea de Naruto y ráfaga de Goku en Valle del Fin. 3,85–4,4 s: inserto de Madara. 4,4–6,8 s: disparo de Madara, evasión y contraataque de Vegetto en el Torneo. 6,8–8,3 s: choque final de Goku y Vegetto en Dimensión de los Ecos. 8,3–11,4 s: logo y transición al menú.

Los actores usan fotogramas reales de locomoción, salto y ataque, con escalas enteras 6 y 7, estelas y sombras. Es coreografía visual independiente del combate real. No reproduce la animación 3D ni la música del juego de referencia.

Se reutilizan mapas, retratos, logo y SpriteFrames de las escenas existentes. No se instancian luchadores de combate en el árbol: solo se leen sus fotogramas. Nearest, escalas enteras de los actores y ajuste uniforme de la composición mantienen la proporción. No se modifica la resolución ni el renderizador del juego.

No existe una preferencia global de efectos reducidos en esta versión. La escena expone `reduced_effects`, que elimina la breve vibración del impacto; la secuencia evita destellos blancos a pantalla completa. No se añadieron opciones al menú.

## Sonido

No había archivos WAV/OGG/MP3 reutilizables. Se crean cuatro efectos arcade originales mediante AudioStreamWAV y una base rítmica original de bajo y percusión sintetizados, sin descargas ni dependencias. Los reproductores pertenecen a la apertura, usan los buses SFX/Music y se detienen al omitir. No falta ningún recurso obligatorio; estos sonidos pueden sustituirse por grabaciones específicas más adelante.

## Validación real

Godot 4.7.2 local, OpenGL Compatibility para las capturas, ventana 1152×648, 60 FPS. La configuración original Forward Plus permanece intacta; estas capturas no son una validación visual de todos los controladores gráficos.

Batería final: 46 comprobaciones aprobadas, cero fallos declarados y cero errores de consola. El registro completo local está en `tools/intro_validation.log` (ignorado por Git). Se corrigió durante el desarrollo una inferencia de tipo en el dibujo, antes de esta ejecución final.

| Comprobación | Resultado |
|---|---|
| Proyecto apunta a la apertura | PASS |
| Reproducción completa en tiempo real y menú final | PASS |
| Omisión desde las cinco fases | PASS |
| Pulsación corta no omite; soltar cancela el progreso | PASS |
| Repetir la salida no duplica menús | PASS |
| Navegación del menú y entradas restauradas tras cada omisión | PASS |
| Solo permanecen los seis autoloads y un menú | PASS |
| Ajuste uniforme en 960×540, 1920×1080 y 1024×768 | PASS |
| Volver directamente al menú no crea otra apertura | PASS |
| Estado de capítulos, decisiones y finales sin cambios | PASS |
| Guardado antes/después idéntico en bytes | PASS |
| Pausa y time_scale sin cambios | PASS |

El mantenimiento de Enter se verifica de forma automatizada a través del mismo método de acumulación usado por el sondeo de teclado; no se simula una persona pulsando el teclado físico. Los guardados de prueba usan un APPDATA temporal separado del personal.

## Capturas de Godot

![Inserto inicial](capturas_intro/intro_01_energy.png)
![Goku contra Naruto](capturas_intro/intro_02_warriors.png)
![Madara contra Vegetto](capturas_intro/intro_03_worlds.png)
![Choque](capturas_intro/intro_04_collision.png)
![Logo](capturas_intro/intro_05_logo.png)
