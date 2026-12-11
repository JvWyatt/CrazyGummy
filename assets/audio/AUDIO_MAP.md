# Crazy Gummy — mapa de audio

Mapa actualizado: 9 de octubre de 2026. Los **29 eventos** tienen audio real
y usan **27 archivos únicos**. Los WAV idénticos se comparten sin cambiar los
IDs, disparadores ni volúmenes. Los 29 placeholders antiguos se han eliminado.
La reproducción sigue usando archivos importados; si falta un archivo, ese
evento permanece en silencio.

**Actualización 0.040 (11 de diciembre de 2026):** hay tres eventos nuevos
(`countdown_tick`, `day_start`, `combo`) y `warning` usa
`gameplay/warning_short.wav`; `warning.wav` se conserva sin uso. Los cuatro
archivos son síntesis propia (`tools/asset_pipeline/synthesize_audio.py`).
`audio_catalog.gd` define además offsets de inicio, variación de tono y
atenuación de música.

## Uso y estructura

```text
assets/audio/
├── gameplay/   # Impactos, roturas, trazo, herramientas y avisos
├── rewards/    # Dinero, Bonus, Jackpot, racha, logros y resultados
├── ui/         # Botones, modales, compras, desbloqueos y confirmaciones
├── cards/      # Giro de cartas y selección de comodín
├── prestige/   # Reputación ganada y compra permanente
└── music/      # Contextos de menú y juego
```

Las carpetas contienen únicamente los archivos finales y sus ajustes `.import`.
El registro central resuelve también los dos archivos compartidos mediante
`SHARED_FILES`; no cambiar los IDs de evento para reutilizar un recurso.

Estándar: **SFX `.wav`, PCM 16 bits, 44,1 kHz, sin loop**; música `.ogg` Vorbis,
con **Loop activado en Importar** y volumen base al 50% (`music_player` a −6 dB).
Es una convención coherente por tipo de audio:
WAV evita latencia en impactos; OGG reduce tamaño de las pistas largas. Los
archivos deben tener inicio limpio y nivel moderado. Los buses actuales son
SFX y Music, controlados por Ajustes; no se añade otro sistema de volumen.

Registro técnico único: `src/audio/audio_catalog.gd` (`SOUNDS`, `ALIASES`, `SHARED_FILES`,
`path_for`). Reproducción, caché de archivos/ausencias y pool fijo de ocho
reproductores: `src/services/sound_manager.gd`. Aperturas/cierres de modales y
pestañas: `src/audio/audio_feedback_bindings.gd`. Las rutas no se repiten en
scripts de gameplay/UI. La detección usa ResourceLoader para tolerar también
rutas importadas/remapeadas en exportación; añadir audio requiere reexportar.

## Archivos finales (rutas relativas a assets/audio/)

| ID | Archivo real | Integración |
|---|---|---|
| `stroke` | `gameplay/stroke.wav` | Primer movimiento del trazo, con o sin impacto; SwipeController. Se salta su entrada casi inaudible (offset 0,37 s) y se corta al sonar el impacto |
| `gummy_hit` | `gameplay/gummy_hit.wav` | Golpe normal; GummyBlock |
| `critical_hit` | `gameplay/critical_hit.wav` | Golpe crítico; GummyBlock |
| `gummy_break` | `gameplay/gummy_break.wav` | Cubo roto, producto y fragmentos; GummyBlock. Encadena la recompensa al terminar |
| `hard_candy_hit` | `gameplay/hard_candy_hit.wav` | Impacto/penalización/protección; SwipeController |
| `hard_candy_break` | `gameplay/hard_candy_break.wav` | Rotura por comodín; SwipeController |
| `gold_spawn` | `gameplay/gold_spawn.wav` | Cubo dorado; BlockSpawner |
| `warning` | `gameplay/warning.wav` | Resistencia agotada/tiempo urgente; SwipeController/HUD |
| `tool_equip` | `gameplay/tool_equip.wav` | Equipar herramienta comprada; RunUpgradeModal |
| `coin_reward` | `rewards/coin_reward.wav` | Recompensa normal; GummyBlock. Se reproduce al terminar `gummy_break` |
| `bonus_start` | `rewards/bonus_start.wav` | Meta alcanzada, una vez por día |
| `jackpot` | `rewards/jackpot.wav` | Jackpot/dorada; sustituye moneda normal, también tras `gummy_break` |
| `streak_milestone` | `rewards/streak_milestone.wav` | Hitos de racha |
| `day_complete` | `rewards/day_complete.wav` | Día validado/resumen/créditos |
| `run_success` | `rewards/run_success.wav` | Negocio exitoso |
| `run_failure` | `rewards/run_failure.wav` | Quiebra/impuesto impagable |
| `achievement` | `rewards/achievement.wav` | Toast de logro |
| `purchase` | `ui/purchase.wav` | Compra efectiva de mejora temporal |
| `unlock` | `rewards/achievement.wav` | Desbloquear receta/herramienta; archivo compartido |
| `button_press` | `gameplay/gummy_hit.wav` | Botones/navegación/sliders; archivo compartido |
| `modal_open` | `ui/modal_open.wav` | Apertura de paneles |
| `modal_close` | `ui/modal_close.wav` | Cierre real de paneles |
| `action_success` | `ui/action_success.wav` | Guardar y salir/reset confirmado |
| `card_flip` | `cards/card_flip.wav` | Giro de comodín/colección |
| `card_select` | `cards/card_select.wav` | Elección única de comodín |
| `prestige_purchase` | `prestige/prestige_purchase.wav` | Compra permanente |
| `prestige_earned` | `prestige/prestige_earned.wav` | Reputación ganada |
| `menu_music` | `music/menu_music.ogg` | Contexto menú |
| `game_music` | `music/game_music.ogg` | Contexto negocio |

Los archivos compartidos tienen bytes y opciones de importación idénticos a
las copias eliminadas. `button_press` conserva −8 dB y `gummy_hit` −6 dB;
`unlock` conserva −5 dB y `achievement` −3 dB. `canonical_id()` no cambia esas
identidades por compartir un archivo.

## Reutilización: eventos sin archivo adicional

Estos IDs son aliases del registro central. El archivo indicado arriba basta.
Cuando varios describen el mismo instante se emite **una sola vez** el cue base.

| Eventos/IDs | Sonido reutilizado | Criterio |
|---|---|---|
| `gummy_reveal`, `fragments` | `gummy_break` | El revelado y los fragmentos forman parte de la misma rotura; no hay recogida adicional de gomita |
| `gold_reward` | `jackpot` | Dorada garantiza Jackpot; no sumar otro premio sonoro |
| `hard_candy_protected`, `streak_break` | `hard_candy_hit` | La protección evita resistencia perdida, no el impacto ni ruptura de racha; no duplicar cue |
| `low_energy`, `time_warning` | `warning` | Avisos breves reutilizables, sin ticks cada segundo |
| `recipe_unlock`, `tool_unlock` | `unlock` | Compra y desbloqueo simultáneos; un cue de éxito |
| `navigation`, `tab_change` | `button_press` | Menú, galerías, pestañas y regreso |
| `pause`, `resume` | `button_press` | Acción de botón; la apertura/cierre de panel puede aportar su propio cue breve |
| `confirm`, `cancel`, `settings_feedback` | `button_press` | Diálogos y sliders de sonido existentes |
| `save_success`, `reset_success` | `action_success` | Solo después de que la operación se ejecute |
| `credits` | `day_complete` | Ya se reproduce al completar el día 100; no otra fanfarria al abrir créditos |
| `run_quit` | `modal_open` | Renuncia voluntaria usa presentación de resultados; no audio de derrota si no quiebra |

## Decisiones tras inspeccionar los sistemas

- Se revisaron GummyBlock, GummyVisual, Projectile3D, BlockSpawner, Obstacle,
  SwipeController, GameManager, StatsManager, SaveManager, AchievementManager,
  Main y las pantallas/componentes UI. La presentación 3D no repite audio lógico.
- Golpes de herramientas distintas reutilizan normal/crítico; no hacen falta
  diez archivos por herramienta ni veinte archivos por receta/color/mesh.
- Las partículas de impacto usan el sonido del golpe. Fragmentos de rotura y
  polvo de Caramelo Duro usan el cue de rotura; no emitir por cada partícula.
- La gomita revelada sigue su parábola y desaparece: no se recoge ni se rompe
  otra vez. No inventar un sonido para esa inexistente interacción.
- Dinero incremental normal usa coin_reward; Jackpot sustituye ese sonido.
  Refrescos de saldo, impuestos, estadísticas y escalado de precios no disparan
  monedas adicionales. Compras tienen su propio cue de éxito, no uno por stat.
- Comodines pasivos no tienen activación arbitraria: crítico, dorada, protección,
  rotura de caramelo y racha reciben audio en sus eventos reales. Carta elegida
  usa card_select; la galería reutiliza click y apertura de modal.
- No sonorizar cada frame, burbuja/material, animación idle, rebote lateral,
  escape de cubo sin recompensa, hover, scroll o refresco de etiquetas. No hay
  un error de compra nuevo: botones bloqueados/deshabilitados siguen mudos.
- Las señales de guardar automáticamente no producen audio. save_success es
  exclusivamente la acción explícita «Guardar y salir».
- El panel temporal de Prestigio modifica el guardado real mediante
  SaveManager.add_prestige_points, sin emitir prestigio ganado por día ni audio
  de compra: la operación de testing no se confunde con una recompensa real.

## Retirada del control temporal de Prestigio

`TEMP DEBUG — REMOVE BEFORE RELEASE` identifica:

1. La instancia `PrestigeDebugPanel` y ext_resource `temp_debug` en
   `src/ui/screens/main_menu.tscn`.
2. `src/ui/debug/prestige_debug_panel.tscn` y
`src/ui/debug/prestige_debug_panel.gd` (y su `.uid`).

**Ampliación posterior:** este mismo componente tiene ahora nueve secciones y
un sandbox reversible. La guía vigente de capacidades y retirada, incluidos
DebugSession y los cuatro bloques opcionales de tiradas/guardado, está en
[`../../docs/audits/cube_debug_review.md`](../../docs/audits/cube_debug_review.md).

Para ocultarlo temporalmente, desactivar `enabled` en la instancia. Está plegado
al arrancar y se abre desde «DEBUG · Prestigio (temporal)». Acepta cantidades
positivas finitas sin límite pequeño, incluidos decimales y notación científica;
el guardado real mantiene su precisión de 0,01. Añadir puntos también incrementa
total_reputation_earned según la API real; nada cambia de fórmula o esquema.

## Validación

`tests/integration/test_debug_prestige_audio.gd`: 125 comprobaciones headless,
0 fallos. Cubre cantidades hasta 1e12, decimales, entradas inválidas, persistencia,
compra/descuento/escalado, refresco de saldo, los 29 eventos con audio importado,
aliases, archivo único compartido con volumen independiente, música real,
silencio para IDs desconocidos y enlaces de eventos/UI.

Regresiones: tiendas 114/0, selección de comodín 15/0, toque 35/0,
presentación/gameplay 75/0 y cierre de negocio 67/0. `git diff --check` correcto.
La prueba general de layout ejecutó 6525 checks y detectó 4 fallos en una
expectativa previa de simetría entre racha/cubos por segundo del HUD; su escena
ya tenía un ToolPanel local antes de esta tarea. El menú y los checks restantes
pasan. Capturas del componente abierto revisadas en
`/tmp/opencode/prestige_debug_720x960.png` y `prestige_debug_720x1280.png`.
