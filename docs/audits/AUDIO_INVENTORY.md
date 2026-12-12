# Auditoría exhaustiva del audio de Crazy Gummy

**Fecha:** 11 de diciembre de 2026  
**Alcance:** audio actual del working tree, implementación de reproducción, catálogo de eventos, consultas reales en código, mezcla, contexto musical y copia auditable en `audio_review/`.  
**Restricción:** este documento no modifica código, balance, UI ni recursos originales.

## 1. Resumen ejecutivo

El proyecto contiene **52 eventos lógicos** y **67 archivos de audio**:

| Categoría | Eventos lógicos | Archivos | Formato | Duración observada |
|---|---:|---:|---|---:|
| Gameplay | 18 | 28 | WAV PCM 16 bits, 44,1 kHz, mono | 0,090–2,064 s |
| Recompensas | 8 | 10 | WAV PCM 16 bits, 44,1 kHz, mono | 0,804–5,384 s |
| Interfaz | 13 | 15 | WAV PCM 16 bits, 44,1 kHz, mono | 0,090–1,430 s |
| Cartas | 5 | 6 | WAV PCM 16 bits, 44,1 kHz, mono | 0,164–1,500 s |
| Prestigio | 2 | 2 | WAV PCM 16 bits, 44,1 kHz, mono | 0,914–1,710 s |
| Música | 4 | 4 | OGG Vorbis, 44,1 kHz, estéreo | 57–77 s |
| Ambientes | 2 | 2 | OGG Vorbis, 44,1 kHz, estéreo | 18,5 s |
| **Total** | **52** | **67** | 61 WAV + 6 OGG | — |

Hallazgos principales:

1. **No hay archivos huérfanos ni eventos sin archivo.** Los 52 eventos del catálogo resuelven a un recurso existente; las variantes se registran sin compartir el archivo principal con otro evento.
2. **La implementación actual usa un pool real de 12 voces SFX**, no 8: `POOL_SIZE = 12` en `src/services/sound_manager.gd:10`. La referencia antigua a 8 voces en `docs/INFORME_GLOBAL.md:69` está desfasada.
3. **La música de menú actual no satisface la preferencia recibida** y se valora **Reemplazar**. `market_music` —la música usada en tienda— se conserva y queda como candidata para una prueba A/B en menú. **No se ha cambiado ninguna asignación de música.**
4. **La música de gameplay queda pendiente de evaluación**, tal como se solicitó.
5. El cue `reroll` nació para una baraja y se reutiliza también al cambiar ofertas del mercado. Es semánticamente útil, pero conviene separar ambos casos en una iteración posterior: valoración **Revisar**.
6. Hay posibles solapes entre señales de recompensa frecuentes. Destacan `prestige_earned` al cerrar cada día, `coin_reward` en cada rotura y `jackpot`, cuyo jingle dura más que la atenuación musical configurada: valoración **Revisar**, no cambio aplicado.
7. Las escenas no cargan ni reproducen WAV/OGG directamente. Todo pasa por `SoundManager` y el catálogo; por tanto, las referencias auditables son los *call sites* de código y el binding central de modales/pestañas.

### 1.1 Criterio de valoración

| Valoración | Significado |
|---|---|
| **Conservar** | Función, semántica y duración son coherentes con el uso actual; no requiere acción inmediata. |
| **Revisar** | El sonido cumple su función, pero existe una ambigüedad semántica, de densidad, solape o prioridad que conviene probar antes de conservarlo tal cual. |
| **Reemplazar** | El resultado actual no cumple la preferencia estética o funcional y requiere una versión nueva. |
| **Pendiente** | Falta una decisión de escucha o A/B explícita; no se presupone resultado. |

La valoración combina la identidad registrada en `tools/asset_pipeline/audio_spec.py`, la duración y el formato reales, el momento de reproducción y la valoración estética indicada por el usuario. No sustituye una sesión controlada de escucha en el dispositivo Android objetivo.

## 2. Método y trazabilidad

### 2.1 Comprobaciones realizadas

- Se inspeccionaron `src/audio/audio_catalog.gd`, `src/audio/audio_feedback_bindings.gd`, `src/services/sound_manager.gd`, `src/services/settings_manager.gd`, todos los *call sites* de `SoundManager`, escenas, pruebas y scripts del pipeline.
- Se leyeron las cabeceras de los 61 WAV: PCM, 16 bits, 44,1 kHz y mono.
- Se leyeron las cabeceras de identificación de los 6 OGG: Vorbis, 44,1 kHz y estéreo.
- Se calcularon duraciones con el importador/stream real de Godot 4.7.2.
- Se calcularon SHA-256 de cada original y cada copia. Las 67 rutas, tamaños y hashes coinciden; también coinciden los 67 `mtime` preservados.
- `tests/integration/test_audio_system.gd`: **308 comprobaciones, 0 fallos**.
- `tests/gameplay/test_shop_flow.gd`: **62 comprobaciones, 0 fallos**.
- `tests/integration/test_debug_prestige_audio.gd` recorre eventos, alias, el modal real, los contextos musicales y el pool; el test de audio integrado es la referencia principal para la matriz de archivos.

### 2.2 Arquitectura real

```mermaid
flowchart LR
    A[Call site de gameplay/UI] --> S[SoundManager]
    C[AudioCatalog] --> S
    S --> P[Pool de 12 AudioStreamPlayer\nbus SFX]
    S --> M[Dos reproductores de música\nbus Music]
    S --> E[Un reproductor de ambiente\nbus SFX]
    P --> L[Variantes aleatorias sin repetir\nvariación de tono y throttling]
    M --> X[Fundido cruzado 1,1 s]
    E --> X
```

- **Registro único:** `src/audio/audio_catalog.gd:13-72` contiene IDs, carpeta y volumen relativo.
- **Aliases:** `src/audio/audio_catalog.gd:73-83`; por ejemplo `time_warning → warning`, `recipe_unlock → unlock` y `reset_success → action_success`.
- **Variantes:** `src/audio/audio_catalog.gd:6-7,85-95` y `src/services/sound_manager.gd:119-149`. El selector no repite la variante anterior cuando hay alternativa.
- **Separación mínima:** `src/audio/audio_catalog.gd:85-89`; limita eventos muy repetidos como `block_launch`, `chain_pop`, `stroke` y `countdown_tick`.
- **Pool:** 12 voces en `src/services/sound_manager.gd:10,57-63`. Si se satura, se reutiliza una voz sin recompensa pendiente (`src/services/sound_manager.gd:105-113,174-177`).
- **Música:** cuatro contextos con dos reproductores y fundido cruzado de 1,1 s (`src/services/sound_manager.gd:212-249`).
- **Ambiente:** un loop por contexto de música (`src/audio/audio_catalog.gd:102-106`, `src/services/sound_manager.gd:254-270`).
- **Ducking:** la música baja 7 dB durante jingles (`src/audio/audio_catalog.gd:96-101`, `src/services/sound_manager.gd:280-295`).
- **Pausa:** filtro paso bajo de 20,5 kHz a 900 Hz y cues propios (`src/services/sound_manager.gd:88-98,297-304`).
- **Mezcla y ajustes:** buses `Music` y `SFX`, limitador Master a −1 dBFS y volúmenes independientes persistentes (`src/services/sound_manager.gd:39-43,79-101`; `src/services/settings_manager.gd:44-76,126-138`).

### 2.3 Correspondencia con escenas

No se encontraron referencias `res://assets/audio/...` en escenas, scripts de UI o recursos de datos fuera del catálogo. `src/audio/audio_feedback_bindings.gd` observa la visibilidad de modales y cambios de `TabContainer`; el resto de llamadas está en código. Esta separación evita que una escena reproduzca un sonido por duplicado.

## 3. Inventario de efectos

### 3.1 Gameplay — 18 eventos, 28 archivos

| ID / archivo | Duración | Uso y momento | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `stroke` / `gameplay/stroke.wav` | 0,174 s | Primer movimiento válido del dedo que no impacta un cubo | Deslizamiento del dedo sobre gelatina brillante, roce suave con una fricción ligeramente chirriante | Conservar | `src/game/input/swipe_controller.gd:96-103`; `src/services/sound_manager.gd:307-308` |
| `stroke` / `gameplay/stroke_2.wav` | 0,234 s | Segunda variante del mismo arranque de trazo | Variante más larga del roce sobre gelatina | Conservar | `src/game/input/swipe_controller.gd:96-103` |
| `gummy_hit` / `gameplay/gummy_hit.wav` | 0,224 s | Impacto no crítico sobre una gomita | Thump blando, elástico y squishy de caricatura | Conservar | `src/game/entities/gummy_block.gd:103-121` |
| `gummy_hit` / `gameplay/gummy_hit_2.wav` | 0,290 s | Segunda variante del golpe normal | Variante de impacto gelatinoso | Conservar | `src/game/entities/gummy_block.gd:103-121` |
| `gummy_hit` / `gameplay/gummy_hit_3.wav` | 0,364 s | Tercera variante del golpe normal | Variante más larga y carnosa del impacto | Conservar | `src/game/entities/gummy_block.gd:103-121` |
| `critical_hit` / `gameplay/critical_hit.wav` | 0,500 s | Impacto marcado como crítico | Golpe brillante de gelatina con ping cristalino encima | Conservar | `src/game/entities/gummy_block.gd:117-121`; `src/services/sound_manager.gd:319-323` |
| `critical_hit` / `gameplay/critical_hit_2.wav` | 0,374 s | Segunda variante del crítico | Variante más corta y seca del golpe con destello cristalino | Conservar | `src/game/entities/gummy_block.gd:117-121` |
| `gummy_break` / `gameplay/gummy_break.wav` | 0,454 s | Rotura normal; precede y encadena la recompensa | Pop húmedo/squishy con pequeño crujido de azúcar | Conservar | `src/game/entities/gummy_block.gd:186-200`; `src/services/sound_manager.gd:192-206` |
| `gummy_break` / `gameplay/gummy_break_2.wav` | 0,464 s | Segunda variante de rotura | Variante de pop gelatinoso | Conservar | `src/game/entities/gummy_block.gd:186-200` |
| `gummy_break` / `gameplay/gummy_break_3.wav` | 0,384 s | Tercera variante de rotura | Variante más corta del estallido de gelatina | Conservar | `src/game/entities/gummy_block.gd:186-200` |
| `hard_candy_hit` / `gameplay/hard_candy_hit.wav` | 0,464 s | Caramelo endurecido golpeado y no roto | Clack/tock apagado con rebote rubbery | Conservar | `src/game/input/swipe_controller.gd:221-268`; `src/services/sound_manager.gd:313-314` |
| `hard_candy_hit` / `gameplay/hard_candy_hit_2.wav` | 0,334 s | Segunda variante del golpe a caramelo duro | Variante más seca y corta | Conservar | `src/game/input/swipe_controller.gd:221-268` |
| `hard_candy_break` / `gameplay/hard_candy_break.wav` | 1,384 s | Caramelo duro roto por probabilidad de comodín/rasgo | shattering de cristales y azúcar, crujiente de tienda de caramelos | Conservar | `src/game/input/swipe_controller.gd:243-250` |
| `hard_candy_break` / `gameplay/hard_candy_break_2.wav` | 2,064 s | Segunda variante de rotura de caramelo duro | Misma intención, con una cola sustancialmente más larga | **Revisar** — una rotura ocasional puede percibirse lenta frente a la respuesta visual | `src/game/input/swipe_controller.gd:243-250` |
| `gold_spawn` / `gameplay/gold_spawn.wav` | 1,200 s | Aparición de una gomita dorada | Shimmer mágico ascendente con glissando y campanilla | Conservar | `src/game/spawning/block_spawner.gd:169-171` |
| `gold_spawn` / `gameplay/gold_spawn_2.wav` | 1,200 s | Segunda variante de aparición dorada | Variante equivalente del destello mágico | Conservar | `src/game/spawning/block_spawner.gd:169-171` |
| `warning` / `gameplay/warning.wav` | 0,700 s | Entra la franja de tiempo urgente (<10 s) | Dos pitidos graves y urgentes de mazo | **Revisar** — puede coincidir con `low_energy` y no hay prioridad explícita entre alertas | `src/ui/hud/hud.gd:255-270`; alias `time_warning` en `src/audio/audio_catalog.gd:73-83` |
| `tool_equip` / `gameplay/tool_equip.wav` | 0,700 s | Equipar una herramienta ya desbloqueada | Clip rubbery en funda con click y destello | Conservar | `src/ui/modals/run_upgrade_modal.gd:383-387` |
| `countdown_tick` / `gameplay/countdown_tick.wav` | 0,194 s | Cuenta atrás visual de los últimos segundos | Tick seco de bloque de madera; el pitch sube por segundo | Conservar | `src/game/effects/game_feel.gd:211-226` |
| `day_start` / `gameplay/day_start.wav` | 1,800 s | Cartel de inicio de día normal | Fanfarria corta ascendente de marimba y campana | Conservar | `src/game/effects/game_feel.gd:192-209` |
| `combo` / `gameplay/combo.wav` | 0,900 s | Combo de al menos dos roturas en un trazo | Arpegio de kalimba ascendente con pop final | Conservar | `src/game/effects/game_feel.gd:178-190` |
| `block_launch` / `gameplay/block_launch.wav` | 0,500 s | Nuevo cubo lanzado al área de juego | Boing rubbery con whoosh de salida | **Revisar** — a 1 cubo/s puede competir con impacto, rotura y recompensa; requiere prueba de densidad | `src/game/spawning/block_spawner.gd:150-166` |
| `block_launch` / `gameplay/block_launch_2.wav` | 0,144 s | Segunda variante del lanzamiento | Pop/boing más breve y seco | **Revisar** — misma prueba de densidad | `src/game/spawning/block_spawner.gd:150-166` |
| `block_miss` / `gameplay/block_miss.wav` | 0,700 s | Un cubo sale de pantalla sin romperse | Silbido descendente y pequeño bloop decepcionante | Conservar | `src/game/entities/gummy_block.gd:230-235` |
| `obstacle_launch` / `gameplay/obstacle_launch.wav` | 0,600 s | Aparición de caramelo endurecido | Whoosh de caramelo volando con clink cristalino | Conservar | `src/game/spawning/block_spawner.gd:179-187` |
| `streak_break` / `gameplay/streak_break.wav` | 1,100 s | Racha rota al tocar un obstáculo | Wobble de desinflado con squelch cómico descendente | Conservar | `src/services/sound_manager.gd:70-77`; `src/services/game_manager.gd:216-223` |
| `low_energy` / `gameplay/low_energy.wav` | 1,000 s | Umbral de resistencia ≤20%; también intento de golpe sin resistencia | Doble latido con zumbido grave tenso | **Revisar** — las dos rutas pueden activar el mismo cue cerca una de otra | `src/ui/hud/hud.gd:237-247`; `src/game/input/swipe_controller.gd:311-319` |
| `chain_pop` / `gameplay/chain_pop.wav` | 0,694 s | Salpicadura/cadena que alcanza vecinos | Ráfaga de tres pops burbujeantes en cascada | Conservar | `src/game/input/swipe_controller.gd:284-299` |

### 3.2 Recompensas — 8 eventos, 10 archivos

| ID / archivo | Duración | Uso y momento | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `coin_reward` / `rewards/coin_reward.wav` | 0,900 s | Recompensa normal después de una rotura | Clink de moneda con cola de chime brillante | **Revisar** — suena en cada gomita; la mezcla real debe comprobarse en ráfagas | `src/game/entities/gummy_block.gd:194-200`; `src/services/sound_manager.gd:192-206` |
| `coin_reward` / `rewards/coin_reward_2.wav` | 0,804 s | Segunda variante de recompensa normal | Variante más corta del clink con sparkle | **Revisar** — misma prueba de densidad | `src/game/entities/gummy_block.gd:194-200` |
| `coin_reward` / `rewards/coin_reward_3.wav` | 0,900 s | Tercera variante de recompensa normal | Variante equivalente de moneda y campanilla | **Revisar** — misma prueba de densidad | `src/game/entities/gummy_block.gd:194-200` |
| `bonus_start` / `rewards/bonus_start.wav` | 1,244 s | Se alcanza la meta; se anuncia el bonus y cambia la música | Burst celebratorio de campanas, whoosh y lluvia de destellos | Conservar | `src/services/sound_manager.gd:70-73`; `src/services/game_manager.gd:496-499` |
| `jackpot` / `rewards/jackpot.wav` | 3,974 s | Gran Venta o gomita dorada | Jackpot de máquina: monedas, campanas y destellos | **Revisar** — el jingle dura más que el ducking de 2 s + 0,7 s de recuperación | `src/game/entities/gummy_block.gd:186-193`; ducking en `src/audio/audio_catalog.gd:96-101` |
| `streak_milestone` / `rewards/streak_milestone.wav` | 1,200 s | Hito de racha alcanzado | Chime sweep ascendente con whoosh suave | Conservar | `src/services/sound_manager.gd:74`; `src/services/game_manager.gd:199-210` |
| `day_complete` / `rewards/day_complete.wav` | 1,980 s | Día completado / negocio exitoso; también alias de créditos | Jingle de victoria corto de xilófono y glockenspiel | Conservar | `src/services/game_manager.gd:615-628`; alias `credits` en `src/audio/audio_catalog.gd:73-83` |
| `run_success` / `rewards/run_success.wav` | 5,384 s | Negocio exitoso al terminar | Fanfarria triunfante con trompetas y marimba | Conservar — uso poco frecuente; comprobar cola en pantalla de resultados | `src/services/game_manager.gd:726-740` |
| `run_failure` / `rewards/run_failure.wav` | 2,584 s | Quiebra del negocio | Trombón cómico, tres notas descendentes, no agresivo | Conservar | `src/services/game_manager.gd:726-740`; `src/services/sound_manager.gd:331-335` |
| `achievement` / `rewards/achievement.wav` | 1,870 s | Toast de logro desbloqueado | Campana-ta-da de trofeo con cola de shimmer | Conservar | `src/ui/hud/hud.gd:387-429`; `src/services/sound_manager.gd:337-338` |

### 3.3 Interfaz — 13 eventos, 15 archivos

| ID / archivo | Duración | Uso y momento | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `purchase` / `ui/purchase.wav` | 1,200 s | Compra de una mejora o de una oferta | Ka-ching suave de caja registradora con moneda y campana | Conservar | `src/ui/modals/run_upgrade_modal.gd:185-188,401-405` |
| `unlock` / `ui/unlock.wav` | 1,300 s | Desbloqueo de receta o herramienta | Click de llave seguido de shimmer ascendente | Conservar | `src/ui/modals/run_upgrade_modal.gd:328-339,383-396`; aliases `recipe_unlock`/`tool_unlock` |
| `button_press` / `ui/button_press.wav` | 0,164 s | Pulsación de botones y sliders | Bubble pop redondeado de UI candy | Conservar | `src/services/sound_manager.gd:325-326` y múltiples botones; throttling en `src/audio/audio_catalog.gd:85-89` |
| `button_press` / `ui/button_press_2.wav` | 0,090 s | Segunda variante de pulsación | Pop más corto y seco | Conservar | `src/services/sound_manager.gd:325-326` |
| `button_press` / `ui/button_press_3.wav` | 0,220 s | Tercera variante de pulsación | Pop ligeramente más sostenido | Conservar | `src/services/sound_manager.gd:325-326` |
| `button_back` / `ui/button_back.wav` | 0,120 s | Cerrar/atrás | Bubble pop más grave y suave | Conservar | `src/services/sound_manager.gd:328-329`; `src/ui/modals/prestige_shop_modal.gd:112-114` |
| `tab_change` / `ui/tab_change.wav` | 0,130 s | Cambio de pestaña | Double tick ligero de madera | Conservar | `src/audio/audio_feedback_bindings.gd:27-31` |
| `modal_open` / `ui/modal_open.wav` | 0,550 s | Apertura de un modal | Whoosh aéreo ascendente con pop | Conservar | `src/audio/audio_feedback_bindings.gd:32-52` |
| `modal_close` / `ui/modal_close.wav` | 0,450 s | Cierre de un modal | Whoosh aéreo descendente con pop | Conservar | `src/audio/audio_feedback_bindings.gd:32-52` |
| `action_success` / `ui/action_success.wav` | 0,900 s | Guardar y salir, reset y otras confirmaciones | Chime de dos notas en glockenspiel | Conservar | `src/app/main.gd:260-269`; `src/ui/screens/main_menu.gd:252`; aliases `save_success`/`reset_success` |
| `pause_in` / `ui/pause_in.wav` | 0,700 s | Abrir pausa | Whoosh grave amortiguado con golpe suave | Conservar | `src/audio/audio_feedback_bindings.gd:41-46` |
| `resume_out` / `ui/resume_out.wav` | 0,600 s | Cerrar pausa | Whoosh ascendente con pop brillante | Conservar | `src/audio/audio_feedback_bindings.gd:41-46` |
| `offer_reserve` / `ui/offer_reserve.wav` | 0,104 s | Reservar o soltar una oferta | Tick de pinza con golpe de madera | Conservar | `src/ui/modals/run_upgrade_modal.gd:190-197` |
| `special_order` / `ui/special_order.wav` | 1,430 s | Inicio de un día con pedido especial | Alarma de campana con redoble corto de tambor | Conservar | `src/game/effects/game_feel.gd:192-209` |
| `trail_select` / `ui/trail_select.wav` | 0,600 s | Elegir color de trazo desbloqueado | Shimmer/glitter swipe rápido | Conservar | `src/ui/modals/achievements_modal.gd:132-158` |

### 3.4 Cartas — 5 eventos, 6 archivos

| ID / archivo | Duración | Uso y momento | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `card_flip` / `cards/card_flip.wav` | 0,164 s | Tocar una carta para ver su preview | Flick/swish de carta de jugar | Conservar | `src/ui/modals/card_selection_modal.gd:103-117` |
| `card_flip` / `cards/card_flip_2.wav` | 0,214 s | Segunda variante del flip | Variante más larga del roce de carta | Conservar | `src/ui/modals/card_selection_modal.gd:103-117` |
| `card_select` / `cards/card_select.wav` | 1,334 s | Confirmar el comodín elegido | Carta golpeada sobre mesa con sparkle | Conservar | `src/ui/modals/card_selection_modal.gd:144-159` |
| `card_deal` / `cards/card_deal.wav` | 0,900 s | Reparto inicial de cartas | Varias cartas deslizándose y shuffle suave | Conservar | `src/ui/modals/card_selection_modal.gd:79-101` |
| `reroll` / `cards/reroll.wav` | 1,000 s | Cambiar cartas **y también** cambiar ofertas del mercado | Baraja mezclada y riffled rápidamente | **Revisar** — el mismo shuffle de cartas no describe idealmente una tanda de mercado; candidato a cues separados | Cartas: `src/ui/modals/card_selection_modal.gd:121-132`; ofertas: `src/ui/modals/run_upgrade_modal.gd:158-168` |
| `family_complete` / `cards/family_complete.wav` | 1,500 s | El comodín completa el tercer miembro de una familia | Campana ascendente de tres notas con swell mágico | Conservar | `src/ui/modals/card_selection_modal.gd:144-159`; bonus de familia en `src/services/stats_manager.gd:616-624` |

### 3.5 Prestigio — 2 eventos, 2 archivos

| ID / archivo | Duración | Uso y momento | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `prestige_purchase` / `prestige/prestige_purchase.wav` | 0,914 s | Compra permanente de prestigio o perk | Chime mágico cálido con shimmer de estrella | Conservar | `src/ui/modals/prestige_shop_modal.gd:106-110` |
| `prestige_earned` / `prestige/prestige_earned.wav` | 1,710 s | Reputación concedida al completar un día | Glissando ascendente de arpa con destello estelar | **Revisar** — se superpone a `day_complete` en cada cierre de día; conviene coordinar la señal de reputación con la frecuencia diaria de recompensas | `src/services/game_manager.gd:633-647`; `src/audio/audio_catalog.gd:96-101` |

## 4. Inventario de música y ambientes — 6 archivos

| ID / archivo | Duración | Contexto actual | Identidad e intención | Valoración | Referencia real |
|---|---:|---|---|---|---|
| `menu_music` / `music/menu_music.ogg` | 69,0 s | Menú principal | Loop instrumental del contexto de menú | **Reemplazar** — el menú actual no satisface la preferencia; la pista actual de tienda puede compararse en A/B, sin aplicarlo todavía | `src/services/sound_manager.gd:68,212-213`; `src/app/main.gd:228-236` |
| `game_music` / `music/game_music.ogg` | 77,0 s | Partida | Loop instrumental del contexto de juego | **Pendiente** — no se ha expresado una decisión y no debe inferirse de la preferencia de tienda | `src/services/sound_manager.gd:215-216`; `src/app/main.gd:252-258` |
| `bonus_music` / `music/bonus_music.ogg` | 57,0 s | Bonus tras alcanzar la meta | Loop instrumental de celebración/bonus | Conservar | `src/services/sound_manager.gd:70-73,218-219` |
| `market_music` / `music/market_music.ogg` | 61,0 s | Mercado y selección de comodín; comparte ambiente de menú | Loop instrumental tranquilo de tienda | **Conservar**; candidato explícito para A/B en menú | `src/audio/audio_feedback_bindings.gd:5-6,47-50`; `src/services/sound_manager.gd:221-222` |
| `ambient_menu` / `ambient/ambient_menu.ogg` | 18,5 s | Menú y mercado | Loop ambiental suave, −30 LUFS según el pipeline | Conservar | `src/audio/audio_catalog.gd:102-106`; `src/services/sound_manager.gd:254-270`; `tools/asset_pipeline/process_music.py:20-21,61-68` |
| `ambient_game` / `ambient/ambient_game.ogg` | 18,5 s | Partida y bonus | Loop ambiental suave, −30 LUFS según el pipeline | Conservar | `src/audio/audio_catalog.gd:102-106`; `src/services/sound_manager.gd:254-270`; `tools/asset_pipeline/process_music.py:20-21,61-68` |

### 4.1 Reglas musicales actuales

- El menú usa `menu_music`; la partida usa `game_music`; la meta cambia a `bonus_music`; mercado y cartas usan `market_music` (`src/services/sound_manager.gd:212-223`).
- Cada día nuevo vuelve a `game_music` (`src/services/sound_manager.gd:76-77`).
- `menu_music`/`market_music` comparten `ambient_menu`; `game_music`/`bonus_music` comparten `ambient_game` (`src/audio/audio_catalog.gd:102-106`).
- Los OGG se importan como streams y el sistema fuerza `loop = true` en runtime (`src/services/sound_manager.gd:124-134`).
- El pipeline crea el loop sin costuras mezclando 3 s del final con el principio; los ambientes usan 1,5 s (`tools/asset_pipeline/process_music.py:38-43,59-76`).

## 5. Variantes, prioridad y solapes

### 5.1 Eventos con variantes

| Evento | Variantes | Duraciones | Selección |
|---|---:|---|---|
| `stroke` | 2 | 0,174 / 0,234 s | Aleatoria, sin repetir la anterior |
| `gummy_hit` | 3 | 0,224 / 0,290 / 0,364 s | Aleatoria, sin repetir la anterior |
| `critical_hit` | 2 | 0,500 / 0,374 s | Aleatoria, sin repetir la anterior |
| `gummy_break` | 3 | 0,454 / 0,464 / 0,384 s | Aleatoria, sin repetir la anterior |
| `hard_candy_hit` | 2 | 0,464 / 0,334 s | Aleatoria, sin repetir la anterior |
| `hard_candy_break` | 2 | 1,384 / 2,064 s | Aleatoria, sin repetir la anterior |
| `gold_spawn` | 2 | 1,200 / 1,200 s | Aleatoria, sin repetir la anterior |
| `block_launch` | 2 | 0,500 / 0,144 s | Aleatoria, sin repetir la anterior |
| `coin_reward` | 3 | 0,900 / 0,804 / 0,900 s | Aleatoria, sin repetir la anterior |
| `button_press` | 3 | 0,164 / 0,090 / 0,220 s | Aleatoria, sin repetir la anterior |
| `card_flip` | 2 | 0,164 / 0,214 s | Aleatoria, sin repetir la anterior |

La variación de tono se aplica, además, a `gummy_hit`, `gummy_break`, `coin_reward`, `hard_candy_hit`, `button_press`, `block_launch`, `chain_pop`, `card_flip`, `stroke` y `tab_change` (`src/audio/audio_catalog.gd:90-95`).

### 5.2 Prioridades observadas

- Un golpe/crítico/caramelo duro detiene el `stroke` activo (`src/services/sound_manager.gd:172-173,187-190`).
- La rotura ocupa una voz del pool y la recompensa se reproduce al terminar, para que `gummy_break` conduzca a `coin_reward`/`jackpot` (`src/services/sound_manager.gd:192-206`).
- `MIN_INTERVAL` limita `block_launch` a 0,09 s, `block_miss` a 0,25 s, `chain_pop` a 0,07 s, `stroke` a 0,05 s, `button_press` a 0,04 s, `tab_change` a 0,05 s y `countdown_tick` a 0,2 s.
- `day_complete` y `prestige_earned` pueden sonar casi simultáneamente al completar un día; `achievement` puede entrar después por un toast. No existe una cola de prioridad que coordine esos tres casos.

## 6. Desviaciones documentales detectadas

| Fuente | Afirmación antigua | Implementación actual | Criterio |
|---|---|---|---|
| `docs/INFORME_GLOBAL.md:69` | Pool de 8 voces | Pool de 12 | Código actual: `src/services/sound_manager.gd:10` |
| `assets/audio/AUDIO_MAP.md:33-36` | Variantes de `stroke`, `critical_hit`, `card_flip`, `gold_spawn`, `block_launch`, `hard_candy_hit/break` | Coinciden con el catálogo y los 67 archivos | Verificado |
| `assets/audio/AUDIO_MAP.md:37-50` | Pool 12, cuatro contextos, ducking, pausa y buses | Coinciden | Verificado en código y test |
| `assets/audio/AUDIO_MAP.md:26-29` | SFX PCM 16 bits mono 44,1 kHz; música/ambiente OGG estéreo 44,1 kHz | Coinciden en las cabeceras de los 67 archivos | Verificado |
| `assets/audio/AUDIO_MAP.md:107-110` | Duraciones de música 69/77/57/61 s | Coinciden | Verificado con Godot 4.7.2 |

No se corrigieron estos documentos en esta auditoría porque el encargo limita las escrituras a los informes y copias de audio.

## 7. Copia auditable

La copia vive en `audio_review/` y conserva estructura, nombres, formatos, tamaños y timestamps:

| Categoría | Archivos | Bytes |
|---|---:|---:|
| Ambient | 2 | 640.757 |
| Cards | 6 | 451.140 |
| Gameplay | 28 | 1.689.362 |
| Music | 4 | 5.432.389 |
| Prestige | 2 | 231.524 |
| Rewards | 10 | 1.838.524 |
| UI | 15 | 755.472 |
| **Total** | **67** | **11.039.168** |

- Índice, duración y SHA-256 por archivo: `audio_review/README.md`.
- Resultado de verificación: **67/67 rutas coincidentes, 67/67 hashes coincidentes, 67/67 timestamps coincidentes, 0 huérfanos, 0 faltantes, 0 extras**.

## 8. Conclusión y orden de evaluación futuro

El sistema de audio está **completo a nivel de inventario, integración y mezcla básica**: todos los eventos tienen archivo, el catálogo evita colisiones, el pool está acotado, las variantes no se repiten de inmediato y los contextos musicales funcionan. Las mejoras pendientes son de **priorización, semántica y gusto**, no de cobertura técnica.

Orden recomendado para una fase posterior, **sin ejecutar cambios en esta auditoría**:

1. A/B de `menu_music` actual frente a `market_music` en menú, con el mismo ambiente y los mismos volúmenes.
2. Decidir por separado `game_music`; no deducirlo del resultado del menú.
3. Separar el cue de reroll de cartas y el de reroll de ofertas.
4. Ajustar prioridad/solape de `day_complete`, `prestige_earned`, `achievement` y `jackpot`.
5. Medir densidad en gameplay con ráfagas de roturas y lanzamientos simultáneos.
6. Mantener la copia inmutable de `audio_review/` como baseline de comparación.

**Estado de la preferencia musical:** mercado = favorito; menú = no satisface y es candidato a probar la música de tienda; gameplay = pendiente. **No se ha implementado ningún cambio.**
