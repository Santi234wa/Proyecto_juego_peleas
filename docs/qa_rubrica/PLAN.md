# Plan de validación de ECOS

Fecha de planificación · 4 de diciembre de 2026. Las ejecuciones se registran con sus horas reales.

## Objetivo y alcance

Validar funcionalidad, interacción, seguridad local y rendimiento del juego según la rúbrica de cinco criterios. Cada proceso utiliza un APPDATA temporal. La base real se abre exclusivamente para calcular su hash antes y después.

La ejecución usa Godot 4.7.2 en Windows, renderizador Compatibility y viewport de 1152 × 648. Los escenarios de rendimiento se ejecutan secuencialmente, después de las pruebas funcionales, con límite de 60 FPS. Se medirán tiempos de cuadro, proceso, física, memoria y CPU del proceso. La utilización y los tiempos de GPU no se medirán en esta ejecución.

## Casos y trazabilidad

| ID | Dimensión | Caso / batería | Resultado esperado |
| --- | --- | --- | --- |
| F01 | Funcionalidad | qa_full_playtest | Inicio, menús, cuatro luchadores, mapas, pausa, resultados e historia sin fallos de sus comprobaciones |
| F02 | Funcionalidad | fighter_contact | Contacto horizontal, salto por encima y aterrizaje sin apilar luchadores |
| F03 | Funcionalidad | combo_flow | Enlace de los golpes admitidos |
| F04 | Funcionalidad | adaptive_matches | Aprendizaje persistente y Ki conservado entre rondas |
| F05 | Funcionalidad | training_mode | Ki infinito y vida de práctica |
| F06 | Funcionalidad | pause_menu | Pausa y restauración de controles |
| F07 | Funcionalidad | local_profiles | Creación, validación de nombres, invitado y aislamiento por perfil |
| F08 | Funcionalidad / seguridad | sqlite_profiles | Recompensas únicas, reversión y conflicto entre escrituras |
| S01 | Seguridad local | sqlite_admin | Autorización, concesiones, catálogo, borrado de prueba, respaldos y auditoría |
| X01 | Interacción | profiles_ui | Selección por foco y señal de ratón, formularios y resoluciones |
| X02 | Interacción | admin_visual | Escalado y navegación visual del panel |
| X03 | Experiencia | perfect_guard y whiff_punish | Respuesta de las mecánicas de oportunidad |
| N01 | Historia | story_presentation | Introducción, derrota, victoria y decisiones de los capítulos 2–6 |
| N02 | Historia | ending_route | El texto del final corresponde a la última decisión de ruta |
| P01 | Rendimiento | qa_performance | Medir menú y combates sin registrar valores de GPU no disponibles |

Se utilizará una prueba de regresión específica para N02 porque la pantalla final actual prioriza cualquier final A desbloqueado anteriormente. La prueba se ejecutará antes y después de una corrección localizada.

## Evaluación de interacción

La automatización cubre foco, estados visuales, transición de escenas y controles simulados. La comodidad de los controles, claridad de audio, percepción de dificultad y accesibilidad requieren además observación humana. Esos aspectos se marcarán pendientes si no se validan durante esta ejecución.

## Criterios de rendimiento propuestos

El objetivo de esta medición es 60 FPS con presupuesto de 16,67 ms por cuadro. Se revisarán FPS medios, percentil 95 y máximo, además de la memoria y el uso de CPU. Un muestreo corto permite detectar problemas locales, pero no acredita estabilidad durante sesiones prolongadas. Se guardarán las muestras originales junto con el resumen.

## Rúbrica de entrega

1. Planeación · Casos identificados y vinculados a requisitos.
2. Ejecución · Logs, resultados y archivos que permiten reproducirlos.
3. Seguridad y diseño · Riesgos de datos, permisos e interacción ordenados por impacto.
4. Código y rendimiento · Mediciones reales y una corrección con evidencia anterior/posterior.
5. IA y conclusión · Registro del uso de IA, revisión humana necesaria y decisión de calidad sustentada.
