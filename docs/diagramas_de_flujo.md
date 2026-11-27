# Diagramas de flujo — Juego de peleas / ECOS

Fecha de revisión: 19 de noviembre de 2026.

Diagramas funcionales basados en los scripts del proyecto. Describen procesos, no certifican pruebas ni representan tareas completadas en Jira. Las ramas de error se simplifican para facilitar la lectura. El flujo de tienda es una propuesta del backlog: su opción está deshabilitada en el menú actual.

Formato editable: Mermaid. Cada bloque se puede copiar a un editor compatible o importar en diagrams.net mediante la opción de insertar Mermaid. Óvalos: inicio o fin; rectángulos: procesos; rombos: decisiones; flechas: orden de ejecución.

## 1. Inicio y navegación general

Referencia: `scripts/ui/main_menu.gd`, `scripts/autoloads/save_manager.gd`.

```mermaid
flowchart TD
    A([Iniciar juego]) --> B[Inicializar sistemas y cargar progreso]
    B --> C[Mostrar menú principal]
    C --> D{Opción elegida}
    D -->|Local o VS IA| E[Configurar modo de juego]
    E --> F[Seleccionar personajes y escenario]
    F --> G[Iniciar combate]
    G --> C
    D -->|Entrenamiento| H[Configurar modo de entrenamiento]
    H --> F
    D -->|Historia| I[Cargar progreso y capítulo de ECOS]
    I --> J[Ejecutar flujo narrativo]
    J --> C
    D -->|Opción deshabilitada| K[Indicar que aún no está disponible]
    K --> C
    D -->|Salir| L([Cerrar juego])
```

## 2. Preparación de una partida

Referencia: `scripts/ui/character_select.gd`, `scripts/ui/map_select.gd`, `scripts/maps/combat_stage.gd`.

```mermaid
flowchart TD
    A([Entrar a selección]) --> B[Mostrar luchadores disponibles]
    B --> C[Elegir personajes para P1 y P2]
    C --> D{Selecciones confirmadas}
    D -->|No| C
    D -->|Sí| E[Guardar personajes elegidos en GameData]
    E --> F[Elegir y confirmar escenario disponible]
    F --> G[Cargar escena de combate]
    G --> H[Crear luchadores con CharacterFactory]
    H --> I[Asignar posiciones y orientación]
    I --> J{Modo VS IA o historia}
    J -->|Sí| K[Activar control por IA para P2]
    J -->|No| L[Usar controles del modo seleccionado]
    K --> M[Enlazar oponentes y barras del HUD]
    L --> M
    M --> N[Iniciar seguimiento del combate]
    N --> O([Partida preparada])
```

La historia configura personajes, dificultad y mapa desde el capítulo, sin requerir la selección manual de este flujo. Entrenamiento tiene reglas propias y no debe interpretarse como una partida competitiva estándar.

## 3. Rondas y resultado de partida

Referencia: `scripts/autoloads/game_data.gd`, `scripts/ui/round_timer_ui.gd`, `scripts/ui/victory_screen_ui.gd`.

```mermaid
flowchart TD
    A([Iniciar ronda competitiva]) --> B[Procesar controles, ataques y HUD]
    B --> C{Hay un luchador derrotado}
    C -->|Sí| D[Determinar ganador por K.O.]
    C -->|No| E{Se agotó el tiempo}
    E -->|No| B
    E -->|Sí| F[Comparar vida restante]
    F --> G[Asignar ganador por vida]
    D --> H[Registrar victoria de ronda]
    G --> H
    H --> I[Actualizar marcador y emitir fin de ronda]
    I --> J{Alcanza las victorias requeridas}
    J -->|No| K[Esperar continuación y preparar siguiente ronda]
    K --> A
    J -->|Sí| L[Emitir fin de partida]
    L --> M{Modo historia}
    M -->|Sí| N([Entregar resultado a StoryManager])
    M -->|No| O[Mostrar pantalla de victoria]
    O --> P{Elección del jugador}
    P -->|Revancha| Q[Reiniciar marcador, luchadores y reloj]
    Q --> A
    P -->|Menú| R([Volver al menú])
```

Detalle del código actual: al agotarse el tiempo, si ambos tienen la misma vida, `RoundTimerUI` asigna la victoria a P1 (`p1_hp >= p2_hp`). No se representa un empate porque el código no lo resuelve así. El número de victorias se consulta en `rounds_to_win`; la historia lo ajusta según el capítulo.

## 4. Registro de un impacto

Referencia: `scripts/utils/hitbox.gd`, `scripts/utils/hurtbox.gd`, `scripts/characters/character_base.gd`.

```mermaid
flowchart TD
    A([Activar zona de ataque]) --> B[Limpiar registro de objetivos del golpe]
    B --> C[Detectar contacto con un área]
    C --> D{Es una hurtbox rival no registrada}
    D -->|No| E([Ignorar este contacto])
    D -->|Sí| F[Registrar objetivo y emitir impacto]
    F --> G[Hurtbox solicita aplicar daño al personaje]
    G --> H[Resolver protecciones, bloqueo y daño según estado]
    H --> I[Actualizar vida y señales correspondientes]
    I --> J{Vida agotada}
    J -->|Sí| K[Activar derrota del personaje]
    J -->|No| L[Continuar según estado del personaje]
    K --> M[Procesar empuje y ganancia de Ki del atacante]
    L --> M
    M --> N([Finalizar procesamiento del contacto])
```

La hitbox registra al objetivo antes de delegar el daño. La ganancia de Ki del atacante se procesa en la hitbox; no debe confundirse con una garantía de que la víctima haya perdido vida. Si el atacante está transformado, se aplica el multiplicador configurado a esa ganancia.

## 5. Solicitud de transformación o ultimate

Referencia: `scripts/characters/character_base.gd` y estados específicos de cada luchador.

```mermaid
flowchart TD
    A([Recibir solicitud de habilidad]) --> B{Tipo de habilidad}
    B -->|Transformación| C[Evaluar can_transform]
    B -->|Ultimate| D[Evaluar can_ultimate]
    C --> E{Condiciones satisfechas}
    D --> E
    E -->|No| F([No iniciar habilidad])
    E -->|Sí| G[Iniciar habilidad y aplicar reglas de energía]
    G --> H[Ejecutar animación y efectos del luchador]
    H --> I{Es transformación}
    I -->|No| J[Resolver ataque ultimate y finalizar secuencia]
    J --> K([Retomar control según estado del luchador])
    I -->|Sí| L[Activar forma transformada y modificadores]
    L --> M[Actualizar Ki durante el combate]
    M --> N{Debe terminar la transformación}
    N -->|No| M
    N -->|Sí| O[Restaurar forma y modificadores base]
    O --> K
```

Los umbrales se leen de datos y constantes, no de un porcentaje fijo en este documento. El código actual de `begin_ultimate()` descuenta `GameData.ULTIMATE_KI_COST`; algunos comentarios antiguos del proyecto aún hablan de Ki lleno.

## 6. Historia ECOS, decisiones y progreso

Referencia: `scripts/story/story_manager.gd`, `scripts/story/story_stage.gd`.

```mermaid
flowchart TD
    A([Iniciar historia]) --> B{Comenzar desde el principio}
    B -->|Sí| C[Restablecer capítulo y decisiones de la campaña]
    C --> D[Guardar progreso inicial]
    B -->|No| E[Sincronizar progreso guardado]
    D --> F[Cargar capítulo]
    E --> F
    F --> G[Presentar narrativa y preparar combate]
    G --> H[Configurar luchadores, IA, mapa y rondas]
    H --> I[Disputar combate]
    I --> J{Gana el jugador}
    J -->|No| K[Ofrecer reintento o regreso al menú]
    K -->|Reintentar| H
    K -->|Menú| Z([Volver al menú])
    J -->|Sí| L{Hay decisión disponible}
    L -->|Sí| M[Mostrar opciones y registrar elección]
    M --> N[Guardar decisión y desbloquear final si corresponde]
    N --> O{La elección dirige a otro capítulo}
    O -->|Sí| F
    O -->|No| P[Continuar resolución narrativa]
    L -->|No| P
    P --> Q{Corresponde terminar la historia}
    Q -->|No| R[Avanzar al siguiente capítulo y guardar]
    R --> F
    Q -->|Sí| S[Guardar final y emitir fin de historia]
    S --> T([Historia terminada])
```

Este flujo resume la coordinación entre interfaz narrativa y gestor. No presupone cinco combates lineales: el gestor admite capítulos por ID, decisiones y finales. «Historia terminada» es un resultado dentro del juego, no un estado de Jira.

## 7. Persistencia y compra propuesta

### 7.1 Carga de progreso

Referencia: `scripts/autoloads/save_manager.gd`.

```mermaid
flowchart TD
    A([Solicitar carga]) --> B[Leer save_data.cfg con ConfigFile]
    B --> C{Resultado de lectura}
    C -->|No existe| D[Conservar valores por defecto]
    C -->|Error| E[Registrar error y conservar valores por defecto]
    C -->|Correcto| F[Cargar desbloqueos y avance de historia]
    F --> G[Sincronizar progreso ECOS]
    D --> H([Continuar ejecución])
    E --> H
    G --> H
```

### 7.2 Compra en tienda — propuesta pendiente

Referencia de requisitos: HU-13, HU-14 y HU-15 de `docs/user_stories.md`. La tienda permanece deshabilitada en `main_menu.gd`; este diagrama describe el comportamiento esperado, no una funcionalidad verificada.

```mermaid
flowchart TD
    A([Entrar a tienda propuesta]) --> B[Mostrar catálogo y saldo]
    B --> C[Seleccionar contenido]
    C --> D{Ya está desbloqueado}
    D -->|Sí| E[Informar que ya está disponible]
    E --> B
    D -->|No| F{Saldo suficiente}
    F -->|No| G[Informar saldo insuficiente]
    G --> B
    F -->|Sí| H[Preparar descuento y desbloqueo]
    H --> I[Guardar ambos cambios como una operación]
    I --> J{Guardado correcto}
    J -->|No| K[Conservar estado previo e informar error]
    K --> B
    J -->|Sí| L[Confirmar compra y actualizar saldo y catálogo]
    L --> B
    B -->|Salir| M([Volver al menú])
```

## Relación con las incidencias de Jira

| Flujo | Incidencias relacionadas |
|---|---|
| Inicio y navegación | SCRUM-5, SCRUM-16 |
| Preparación de partida | SCRUM-13, SCRUM-17, SCRUM-22 a SCRUM-25 |
| Rondas y resultado | SCRUM-10, SCRUM-12 |
| Impactos | SCRUM-6, SCRUM-7, SCRUM-9 |
| Transformaciones y ultimate | SCRUM-11, SCRUM-21 |
| Historia ECOS | SCRUM-14, SCRUM-15 |
| Persistencia y tienda propuesta | SCRUM-18, SCRUM-19, SCRUM-20 |

Las incidencias se mantienen pendientes; este documento no modifica Jira.
