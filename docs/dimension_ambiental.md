# Dimensión de los Ecos: animación ambiental

## Implementación

El fondo HD original de 1672 × 941 contiene en una sola imagen el cielo,
los portales, ruinas, rocas y suelo. Se conserva la textura original.

- Grieta central: pulso lento, bandas de energía que convergen hacia el
  centro y una descarga tenue ocasional. El shader modifica luminosidad
  localizada, sin deformación de UV, arquitectura ni movimiento del PNG.
- Dos portales principales: cintas trianguladas alrededor de sus contornos
  irregulares. Los extremos se atenúan mediante colores de vértice. Sólo
  los violetas emisivos originales cambian de luminosidad.
- Dos grietas del suelo: oscilación mínima de brillo en regiones estrechas.
- Tres fragmentos nuevos, pequeños, con caras de piedra en la paleta del
  escenario. Flotan en huecos del cielo con fases diferentes, amplitud
  configurable en píxeles lógicos y posiciones redondeadas. Las rocas
  fusionadas en el PNG permanecen inmóviles: moverlas requeriría reconstruir
  el fondo que ocultan.
- Siete motas por defecto, de dos píxeles de imagen, concentradas alrededor
  de la grieta. Trayectorias deterministas hacia el centro, baja opacidad.

Todo vive bajo Background/DimensionAmbience, detrás de los luchadores y del
HUD. Se conserva CombatStage. No hay gestores adicionales, tweens, texturas
generadas por fotograma ni shaders sobre toda la pantalla.

## Ajustes

El Inspector expone intensidad, velocidad, opacidad y cantidad de motas,
frecuencia de pulso, amplitud de oscilación y efectos reducidos. El modo
reducido atenúa energía y movimiento, y limita las motas a tres.

El reloj procede de `_process`, de modo que pausa y escala temporal afectan
a luz, motas y fragmentos. Todo se libera con la escena.

Audio: `ambience_stream` está preparado para una pista dimensional de baja
intensidad. Está vacío: no hay un recurso sonoro real disponible. Reutiliza
AudioManager. La reproducción/pausa con una pista real queda sin validar.

## Archivos de esta etapa

- Modificado: `scenes/maps/dimension_ecos.tscn` (referencia y nodo ambiental).
- Creado: `scripts/maps/dimension_ambience.gd`.
- Creado: `shaders/dimension_energy.gdshader`.
- Creado: `tests/test_dimension_ambience.gd`.
- Creado: este documento.

Las hojas del Valle quedan pendientes. Torneo, Valle y la escena narrativa
no se modificaron en esta etapa. Umbral del Eco sigue pendiente de integración.

## Validación

- Prueba dedicada: 14 comprobaciones sin renderizado; 18 con renderizado.
- Pausa y reanudación, modo reducido, liberación del componente, fondo
  inmóvil y colisión original comprobados.
- Goku/Naruto instanciados en local y Madara/Vegetto en VS IA en este mapa;
  controlador IA activo y liberado al salir. No equivale a jugar partidas
  completas con todas las combinaciones.
- Capturas a tiempo controlado: 39275 píxeles cambian entre dos instantes.
  Cero cambios en las regiones de control de columnas, interiores de
  portales, centro del suelo y barras opacas; cifras del reloj preservadas.
  Los paneles semitransparentes del HUD dejan ver el fondo animado, como
  corresponde a su diseño actual. Se revisaron capturas completas.
- Regresión: mapas/Vegetto/audio 104/104, escala de poder 42/42,
  especiales 60/60, aparición de luchadores 15/15: 221/221.
- La campaña completa no se volvió a jugar. No se modificó su lógica.

### Rendimiento medido

Godot 4.7.2, Intel Iris Xe, 1152 × 648, Forward+/D3D12, sincronización vertical
desactivada. 60 fotogramas de calentamiento y 240 de medición por caso:

| Caso | Tiempo medio por fotograma |
|---|---:|
| Efectos ocultos y componente sin procesar | 1.275 ms |
| Efectos visibles y animándose | 1.457 ms |

Diferencia observada: 0.182 ms. Es una muestra corta de tiempo de fotograma
completo, no una medición GPU aislada ni garantía para otras máquinas.
También se renderizó con Compatibility/OpenGL durante la revisión.

### Reproducción de la prueba

Desde la carpeta `peleas`:

```text
godot --headless --path . --script res://tests/test_dimension_ambience.gd
godot --path . --script res://tests/test_dimension_ambience.gd
```

La versión gráfica crea `../scratch/dimension_preview` y guarda 48 PNG a
intervalos simulados de 0.125 segundos, congelando luchadores y HUD para
aislar el ambiente. En este workspace, `../scratch/dimension_ecos_animada.gif`
reúne esos fotogramas a 8 FPS. Es una vista previa de seis segundos; las
oscilaciones tienen períodos diferentes y el reinicio del GIF no es un
bucle perfecto de la simulación.
