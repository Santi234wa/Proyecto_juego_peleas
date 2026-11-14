# Valle del Fin: animación ambiental

La escena conserva el PNG HD de 1672 × 941. Agua, cascada, estatuas y suelo
están fusionados en esa imagen. Dos Polygon2D sobre el fondo muestrean la
textura original con un shader localizado: ondulación horizontal, reflejos
tenues, flujo descendente y bruma en la base de la cascada. No se recortaron
ni movieron estatuas o arquitectura. No hay partículas añadidas.

El reloj del shader procede de `_process`, no de `TIME`, para respetar pausa
y escala temporal. Los nodos y materiales pertenecen a la escena.

En Background/ValleyAmbience se ajustan intensidad, velocidad, amplitud en
píxeles originales, opacidad de bruma y efectos reducidos. El modo reducido
atenúa movimiento y bruma; no añade un menú de ajustes.

Audio: `ambience_stream` acepta una pista de agua/brisa. Está vacío porque
no hay una pista disponible. Se reutiliza AudioManager; no se crean otros
reproductores. La ruta con audio no se ha probado con un archivo real.

## Validación

- Prueba dedicada: 9 comprobaciones sin ventana; 11 con renderizado.
- Capturas con reloj fijo: 37288 píxeles cambiaron dentro de la región del
  agua; 0 fuera. Se inspeccionó una captura completa con HUD y luchadores.
- Pausa, reanudación, fondo inmóvil, dimensiones y posición de colisión,
  instanciación de luchadores y liberación del componente comprobadas.
- Suites existentes: mapas/Vegetto/audio 104, escala de poder 42,
  proyectiles 60, aparición de luchadores 15; todas aprobadas.
- Intel Iris Xe, Compatibility/OpenGL, 1152 × 648, 180 fotogramas por caso:
  sin efectos 16.665 ms/fotograma; con efectos 16.672 ms/fotograma.
  Medición limitada por sincronización de pantalla; no es un perfil GPU
  ni certificación de rendimiento para otros equipos o Forward Plus.
- No se jugó la campaña completa. El Umbral sigue sin integrarse; la escena
  narrativa permanece fuera de esta etapa. Torneo y Dimensión conservan
  sus escenas. No se modificaron reglas de combate.

Ejecutar desde la carpeta del proyecto:

```text
godot --headless --path . --script res://tests/test_valley_ambience.gd
```

Para capturas y medición, omitir `--headless`; requiere el directorio
`../scratch` (presente en este workspace). La prueba gráfica guarda 24 PNG
en esa carpeta. `../scratch/valle_del_fin_animado.gif` muestra esos fotogramas
con el reloj ambiental avanzando a 8 muestras por segundo; los luchadores
y el HUD se congelaron para aislar el movimiento del agua.
