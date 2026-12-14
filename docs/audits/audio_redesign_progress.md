# Rediseño integral del audio — registro de progreso

Estados: `pendiente` · `en proceso` · `completada` · `validada` · `bloqueada`.
Se actualiza al cerrar cada tarea. Una tarea solo es «completada» si existe en disco y «validada» si se comprobó.

## Decisiones de partida
- Recuperación de originales: el árbol de trabajo anterior vive en git (HEAD `a98ae63`); no se conserva ninguna copia dentro de `assets/`.
- Generación: ElevenLabs (`eleven_text_to_sound_v3`, `eleven_music_v2_5`) vía flujos del conector; posprocesado local con `tools/asset_pipeline/process_audio.py`.
- El usuario autorizó la limpieza definitiva sin copias de seguridad (mensaje del 13-dic-2026).

## Fases
| Fase | Tarea | Estado |
|---|---|---|
| 1 | Auditoría de código, catálogo, llamadas y documentación | completada |
| 2 | Gameplay + corrección de racha | pendiente |
| 3 | Alertas, recompensas y resultados | pendiente |
| 4 | Interfaz, mercado, compras y herramientas | pendiente |
| 5 | Cartas y comodines | pendiente |
| 6 | Música | pendiente |
| 7 | Integración, prioridades y volúmenes | pendiente |
| 8 | Pruebas integrales | pendiente |
| 9 | Inventario final y propuesta de limpieza | pendiente |
| 10 | Limpieza definitiva | pendiente |
| 11 | Documentación y verificación final | pendiente |

## Hallazgos de la auditoría (código real = fuente)
- 52 eventos, 68 archivos. `periodic_gift` ya sin llamadas (retirado el regalo periódico).
- `ambient_*` solo suenan con el interruptor «Ambiente sonoro» (Ajustes); se retira todo.
- `reroll` lo usan cartas (`card_selection_modal`) y ofertas (`run_upgrade_modal`).
- `streak_break` suena por la señal `streak_broken` y, además, el golpe al terrón reproduce `hard_candy_hit`: dos respuestas al mismo hecho.
- La racha solo se pierde en `swipe_controller` (`GameManager.break_streak()` al tocar un terrón). Se rompía también con el terrón «bloqueado» por un comodín (sin daño).
- El golpe que mata el cubo reproducía `gummy_hit` + `gummy_break` + recompensa.
