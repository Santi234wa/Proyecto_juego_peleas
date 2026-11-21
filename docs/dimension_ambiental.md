# Dimensión de los Ecos: Animación Ambiental y Elementos Vivos
## Fase 9 · Etapa 3 · Godot 4.7 — Pixel Art HD (1672 × 941)

### 1. Elementos Animados

Se conserva la textura original HD de 1672 × 941, manteniendo Nearest Neighbor para pixel art puro y respetando íntegramente las colisiones, el suelo de tatami, las columnas de mármol y la visibilidad de los combatientes.

A través del nuevo componente `DimensionObjects` y el shader `dimension_objects.gdshader`, se han integrado artesanalmente los siguientes elementos ambientales dinámicos:

1. **Astrolabio Dorado (Armillary Sphere en el Pedestal Izquierdo)**:
   - **Ubicación**: Coordenadas del PNG $X \in [140, 275], Y \in [430, 545]$, centro de rotación en $(206, 489)$.
   - **Mecánica**: Rotación celestial armónica de los anillos interiores (anillo ecuatorial, banda zodiacal diagonal inclinada a ~30°, círculos polares y esfera solar central).
   - **Firmeza Estructural**: El soporte base, el pedestal de piedra tallada y los libros/pergaminos ($Y \ge 540$) permanecen 100% estáticos y anclados. El anillo meridiano exterior ($r \approx 52$ px) suaviza la rotación a 0 para una transición perfecta sin costuras.
   - **Destellos**: Brillo especular dorado que recorre los anillos giratorios según su ángulo astronómico, capturando la luz del vórtice dimensional.
   - **Snap de Píxel**: Muestreo con redondeo a píxeles enteros para mantener la pureza de pixel art sin borrosidad bilinear.

2. **Banderas Rojas Ceremoniales (Left & Right Banners)**:
   - **Ubicaciones**:
     - Bandera izquierda: $X \in [115, 245], Y \in [215, 490]$, anclada en asta superior $Y = 220$.
     - Bandera derecha: $X \in [1530, 1640], Y \in [250, 530]$, anclada en asta superior $Y = 260$.
   - **Mecánica de Tela**: Ondulación física mediante doble armónico sinusoidal (onda base + armónico secundario de pliegues rápidos), con anclaje cuadrático hacia el asta ($w = ((y - y_{top}) / H)^{1.5}$) y contracción vertical por tensión.
   - **Aislamiento Estricto**: Filtrado de colorimetría para afectar exclusivamente la tela carmesí/borgoña y los bordados solares dorados. Las columnas de mármol y arcos de piedra circundantes se mantienen 100% inmóviles sin ninguna deformación.
   - **Sombreado Dinámico**: Modulación sutil de luz y sombra ($\pm 7\%$) a lo largo de las crestas de la tela en movimiento.

3. **Piedras Flotantes y Fragmentos Cósmicos (Floating Rocks & Sky Islands)**:
   - **Ubicaciones**:
     - *Fragmento de Arco 1*: Bloque curvo superior izquierdo del vórtice ($X \in [540, 670], Y \in [25, 175]$).
     - *Fragmento de Arco 2*: Bloque curvo inferior derecho del vórtice ($X \in [995, 1120], Y \in [255, 400]$).
     - *Fragmento de Arco 3*: Bloque inferior derecho del vórtice ($X \in [1010, 1130], Y \in [360, 490]$).
     - *Isla Templo*: Isla flotante con arquitectura antigua en el cielo medio izquierdo ($X \in [475, 675], Y \in [310, 450]$).
     - *Isla Nevada*: Isla flotante con cumbres nevadas en el cielo medio derecho ($X \in [1085, 1270], Y \in [325, 475]$).
   - **Mecánica de Levitación**: Cada fragmento posee su propio período, velocidad de oscilación vertical ($\pm 2.6$ px) y deriva horizontal ($\pm 1.0$ px) con desfases independientes ($\phi_i$), evitando movimientos coordinados artificiales.
   - **Atenuación Perimetral**: Suavizado en los bordes de cada parche mediante `smoothstep`, garantizando una integración continua con la nebulosa estelar del fondo sin líneas de corte ni artefactos.

4. **Vórtice y Portales (Efectos de Energía Preexistentes)**:
   - Se mantiene intacto el nodo `DimensionAmbience` original con el pulso lumínico del vórtice central, las cintas perimetrales de los portales de Valle del Fin y Torneo, y las grietas activas en el suelo.

---

### 2. Estructura de Escena y Archivos

- **Escena**: `scenes/maps/dimension_ecos.tscn` (integra `DimensionObjects` bajo `Background`).
- **Controlador**: `scripts/maps/dimension_objects.gd`.
- **Shader**: `shaders/dimension_objects.gdshader`.
- **Suite de Pruebas**:
  - `tests/test_dimension_animated.gd` y `tests/test_dimension_animated.tscn`.
  - `tests/test_dimension_ambience.gd` (verificación de no-regresión preexistente).
- **Evidencia Visual**:
  - `tests/screenshots/dimension_ambient_01.png` a `08.png`.
  - `tests/screenshots/dimension_ambient_animated.gif` (GIF animado de 8 FPS en bucle).

---

### 3. Validación y Rendimiento

- **Prueba Automatizada `test_dimension_animated.tscn`**:
  - **21 / 21 pruebas superadas (0 fallos)**.
  - Verificación de presencia y parámetros de los 8 elementos interactivos.
  - Validación de combatientes activos en escena (Goku y Naruto).
  - Captura secuencial de 8 fotogramas sin pérdida de resolución.
  - Prueba de pausa: la congelación de `SceneTree.paused` detiene inmediatamente el reloj de los shaders y la reanudación continúa suavemente.
- **Rendimiento Medido en Tiempo Real**:
  - **FPS Promedio**: **60.0 FPS** (16.65 ms/fotograma).
  - **FPS Mínimo**: 49.9 FPS (pico transitorio de 20.05 ms durante inicialización).
- **Prueba de Regresión `test_dimension_ambience.gd`**:
  - **14 / 14 pruebas superadas (0 fallos)**.
