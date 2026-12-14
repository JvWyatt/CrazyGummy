# AUDIO_DESIGN_REPORT — Crazy Gummy v0.6

Referencia oficial del audio. Se genera con `tools/asset_pipeline/build_audio_report.py` a partir de los archivos reales, de `src/audio/audio_catalog.gd` y de `tools/asset_pipeline/audio_spec.py`; si cambias un sonido, vuelve a ejecutarlo.

## 1. Dirección sonora

**Confitería cozy con personalidad.** Cálida, relajante y satisfactoria, pero sin apagar los golpes, las roturas ni los premios: lo frecuente es muy corto y suave; lo importante tiene cuerpo. Se evitan silbidos, vidrio agudo, alarmas, distorsión y colas largas. Ningún efecto supera 2 s.

- **Sin sonido:** salida de los cubos, cubos dorados al entrar, cubos que salen de pantalla, inicio de día normal, reputación diaria, ambientes de fondo.
- **Una sola respuesta por hecho:** si un terrón rompe una racha activa suena `streak_break` (no además el golpe del terrón); un golpe que rompe el cubo deja paso a `gummy_break`; cambiar cartas suena `reroll` y cambiar ofertas `offer_reroll`.
- **Jerarquía:** táctil/frecuente < interfaz < recompensas < jackpot < premio mayor < resultados.

**Herramienta.** Los efectos se generaron con ElevenLabs (`eleven_text_to_sound_v3`, `prompt_influence` 0,5) y se posprocesaron con `process_audio.py`; la música (menús tranquilos y partida «arcade dulce») está compuesta a mano y se renderiza de forma reproducible con `compose_music.py`. **Validación:** carga, duración, variantes, prioridades y reglas de reproducción están cubiertas por pruebas automáticas; no hay validación auditiva humana ni prueba en dispositivo Android (pendiente).

## 2. Inventario

| Sonido | Categoría | Archivos | Duración real (s) | dB catálogo | Dónde suena | Descripción | Prioridad y restricciones | Estado |
|---|---|---|---|---|---|---|---|---|
| `stroke` | Gameplay | `assets/audio/gameplay/stroke.wav` | 0.30 | -6.0 | swipe_controller: primer movimiento del trazo sin impacto (se corta si hay golpe) | Deslizamiento ligero del dedo por el aire | mín. 0.08 s entre repeticiones | Validado en pruebas automáticas |
| `gummy_hit` | Gameplay | `assets/audio/gameplay/gummy_hit.wav`, `assets/audio/gameplay/gummy_hit_2.wav`, `assets/audio/gameplay/gummy_hit_3.wav` | 0.27 / 0.30 / 0.30 | -4.0 | gummy_block.take_damage: golpe normal que no rompe el cubo | Golpe corto y elástico sobre gelatina blanda | mín. 0.03 s entre repeticiones | Validado en pruebas automáticas |
| `critical_hit` | Gameplay | `assets/audio/gameplay/critical_hit.wav`, `assets/audio/gameplay/critical_hit_2.wav` | 0.45 / 0.45 | -2.0 | gummy_block.take_damage: golpe crítico | Impacto elástico con pop contundente y crujido interno | mín. 0.06 s entre repeticiones | Validado en pruebas automáticas |
| `gummy_break` | Gameplay | `assets/audio/gameplay/gummy_break.wav`, `assets/audio/gameplay/gummy_break_2.wav`, `assets/audio/gameplay/gummy_break_3.wav` | 0.51 / 0.55 / 0.55 | -5.0 | sound_manager.play_break_reward: ruptura de un cubo (precede a su recompensa) | Estallido satisfactorio de gelatina: splash y squish | mín. 0.04 s entre repeticiones | Validado en pruebas automáticas |
| `hard_candy_hit` | Gameplay | `assets/audio/gameplay/hard_candy_hit.wav`, `assets/audio/gameplay/hard_candy_hit_2.wav` | 0.25 / 0.25 | -3.0 | swipe_controller: golpe al terrón sin racha activa; también terrón bloqueado por comodín | Golpe seco de terrón de azúcar sobre madera | mín. 0.12 s entre repeticiones | Validado en pruebas automáticas |
| `hard_candy_break` | Gameplay | `assets/audio/gameplay/hard_candy_break.wav`, `assets/audio/gameplay/hard_candy_break_2.wav` | 0.50 / 0.50 | -2.0 | swipe_controller: un comodín rompe el terrón | Crujido granulado de azúcar compactada | — | Validado en pruebas automáticas |
| `chain_pop` | Gameplay | `assets/audio/gameplay/chain_pop.wav` | 0.55 | -4.0 | swipe_controller._splash_neighbours: una sola vez por reacción en cadena | Secuencia breve de pops ascendentes | mín. 0.12 s entre repeticiones | Validado en pruebas automáticas |
| `combo` | Gameplay | `assets/audio/gameplay/combo.wav` | 0.70 | -5.0 | game_feel: 2 o más roturas en un mismo trazo (el tono sube con el combo) | Confirmación musical ascendente | mín. 0.50 s entre repeticiones | Validado en pruebas automáticas |
| `streak_break` | Gameplay | `assets/audio/gameplay/streak_break.wav` | 0.22 | -3.0 | game_manager.streak_broken: único aviso al perder una racha activa (sustituye al golpe del terrón) | Quejido grave breve y apagado, estilo «daño» sutil | mín. 0.40 s entre repeticiones | Validado en pruebas automáticas |
| `low_energy` | Gameplay | `assets/audio/gameplay/low_energy.wav` | 0.90 | -5.0 | hud: al cruzar el 20% de resistencia; swipe_controller: golpe sin resistencia (cada 1,5 s como máximo) | Dos pulsaciones graves y suaves | mín. 1.50 s entre repeticiones | Validado en pruebas automáticas |
| `warning` | Gameplay | `assets/audio/gameplay/warning.wav` | 0.60 | -5.0 | hud: entrada en los últimos 10 s | Dos toques cálidos de mazo de madera | — | Validado en pruebas automáticas |
| `countdown_tick` | Gameplay | `assets/audio/gameplay/countdown_tick.wav` | 0.15 | -6.0 | game_feel: cada segundo de la cuenta atrás final | Tick corto de madera amortiguado | mín. 0.20 s entre repeticiones | Validado en pruebas automáticas |
| `tool_equip` | Mercado | `assets/audio/gameplay/tool_equip.wav` | 0.39 | -6.0 | run_upgrade_modal: equipar una herramienta | Mango de herramienta encajando en su sitio | — | Validado en pruebas automáticas |
| `coin_reward` | Recompensas | `assets/audio/rewards/coin_reward.wav`, `assets/audio/rewards/coin_reward_2.wav` | 0.30 / 0.30 | -8.0 | gummy_block.die: recompensa normal tras la ruptura | Moneda puntuando, tintineo corto | mín. 0.06 s entre repeticiones | Validado en pruebas automáticas |
| `jackpot` | Recompensas | `assets/audio/rewards/jackpot.wav` | 1.20 | -4.0 | gummy_block.die: jackpot normal | Varias monedas puntuando como máquina de premios | fanfarria 160 | Validado en pruebas automáticas |
| `jackpot_grand` | Recompensas | `assets/audio/rewards/jackpot_grand.wav` | 2.00 | -1.0 | gummy_block.die: gomita dorada | Melodía triunfal con cascada de monedas | fanfarria 180 | Validado en pruebas automáticas |
| `streak_milestone` | Recompensas | `assets/audio/rewards/streak_milestone.wav` | 0.70 | -6.0 | game_manager.streak_milestone: hitos de racha | Dos notas ascendentes | mín. 1.20 s entre repeticiones | Validado en pruebas automáticas |
| `bonus_start` | Recompensas | `assets/audio/rewards/bonus_start.wav` | 1.20 | -5.0 | sound_manager: meta alcanzada; coincide con el cambio a bonus_music | Confirmación musical de objetivo alcanzado | fanfarria 140 | Validado en pruebas automáticas |
| `day_complete` | Recompensas | `assets/audio/rewards/day_complete.wav` | 1.80 | -6.0 | game_manager: fin de día cumplido; también créditos | Melodía corta y conclusiva | fanfarria 220 | Validado en pruebas automáticas |
| `run_success` | Recompensas | `assets/audio/rewards/run_success.wav` | 2.00 | -6.0 | game_manager: negocio exitoso | Melodía breve de triunfo | fanfarria 300 | Validado en pruebas automáticas |
| `run_failure` | Recompensas | `assets/audio/rewards/run_failure.wav` | 2.00 | -5.0 | game_manager: quiebra del negocio | Melodía descendente discreta y reconfortante | fanfarria 300 | Validado en pruebas automáticas |
| `achievement` | Recompensas | `assets/audio/rewards/achievement.wav` | 0.80 | -6.0 | hud: aviso de logro | Pop musical de dos notas, ligeramente agudo | fanfarria 100 | Validado en pruebas automáticas |
| `button_press` | Interfaz | `assets/audio/ui/button_press.wav`, `assets/audio/ui/button_press_2.wav` | 0.15 / 0.15 | -5.0 | casi todos los botones (SoundManager.play_click) | Pop táctil corto y redondeado | mín. 0.04 s entre repeticiones | Validado en pruebas automáticas |
| `button_back` | Interfaz | `assets/audio/ui/button_back.wav` | 0.18 | -6.0 | botones de cerrar y volver | Pop redondeado más grave | — | Validado en pruebas automáticas |
| `tab_change` | Interfaz | `assets/audio/ui/tab_change.wav` | 0.15 | -7.0 | audio_feedback_bindings: cambio de pestaña | Clic suave de madera | mín. 0.05 s entre repeticiones | Validado en pruebas automáticas |
| `modal_open` | Interfaz | `assets/audio/ui/modal_open.wav` | 0.40 | -7.0 | audio_feedback_bindings: abrir ventana | Deslizamiento ligero con toque suave | mín. 0.10 s entre repeticiones | Validado en pruebas automáticas |
| `modal_close` | Interfaz | `assets/audio/ui/modal_close.wav` | 0.35 | -8.0 | audio_feedback_bindings: cerrar ventana | Movimiento inverso y discreto | mín. 0.10 s entre repeticiones | Validado en pruebas automáticas |
| `pause_in` | Interfaz | `assets/audio/ui/pause_in.wav` | 0.40 | -5.0 | audio_feedback_bindings: abrir pausa | Toque amortiguado de interrupción | — | Validado en pruebas automáticas |
| `resume_out` | Interfaz | `assets/audio/ui/resume_out.wav` | 0.27 | -6.0 | audio_feedback_bindings: cerrar pausa | Pop ascendente de reanudación | — | Validado en pruebas automáticas |
| `action_success` | Interfaz | `assets/audio/ui/action_success.wav` | 0.60 | -7.0 | guardar y salir, reiniciar progreso y confirmaciones | Confirmación positiva breve | — | Validado en pruebas automáticas |
| `trail_select` | Interfaz | `assets/audio/ui/trail_select.wav` | 0.50 | -8.0 | achievements_modal: elegir color del trazo | Destello o efervescencia pequeña | — | Validado en pruebas automáticas |
| `purchase` | Mercado | `assets/audio/ui/purchase.wav` | 0.90 | -5.0 | run_upgrade_modal: compra de mejora u oferta con dinero | Ka-ching cálido de caja registradora | — | Validado en pruebas automáticas |
| `unlock` | Mercado | `assets/audio/ui/unlock.wav` | 0.50 | -5.0 | stats_manager / run_upgrade_modal: desbloqueo de receta o herramienta | Clic mecánico de candado desbloqueándose | — | Validado en pruebas automáticas |
| `offer_reserve` | Mercado | `assets/audio/ui/offer_reserve.wav` | 0.30 | -7.0 | run_upgrade_modal: reservar una oferta | Sello o etiqueta sobre papel | — | Validado en pruebas automáticas |
| `special_order` | Mercado | `assets/audio/ui/special_order.wav` | 1.30 | -5.0 | game_feel: cartel de pedido especial | Campanilla cálida de puerta de tienda | fanfarria 120 | Validado en pruebas automáticas |
| `prestige_purchase` | Mercado | `assets/audio/prestige/prestige_purchase.wav` | 1.30 | -5.0 | prestige_shop_modal: compra con estrellas | Confirmación con destello de celesta | fanfarria 120 | Validado en pruebas automáticas |
| `card_deal` | Cartas | `assets/audio/cards/card_deal.wav` | 0.70 | -6.0 | card_selection_modal: reparto inicial (no al cambiar cartas) | Cartas deslizándose sobre una superficie suave | — | Validado en pruebas automáticas |
| `card_flip` | Cartas | `assets/audio/cards/card_flip.wav` | 0.20 | -6.0 | card_selection_modal: tocar una carta distinta de la elegida | Movimiento corto de carta | mín. 0.12 s entre repeticiones | Validado en pruebas automáticas |
| `card_select` | Cartas | `assets/audio/cards/card_select.wav` | 0.50 | -5.0 | card_selection_modal: confirmar el comodín | Carta colocándose con una confirmación positiva | — | Validado en pruebas automáticas |
| `reroll` | Cartas | `assets/audio/cards/reroll.wav` | 0.80 | -6.0 | card_selection_modal: cambiar cartas | Baraja mezclándose | — | Validado en pruebas automáticas |
| `offer_reroll` | Mercado | `assets/audio/ui/offer_reroll.wav` | 0.70 | -6.0 | run_upgrade_modal: cambiar las ofertas del mercado | Etiquetas y papeles reorganizándose | — | Validado en pruebas automáticas |
| `menu_music` | Música | `assets/audio/music/menu_music.ogg` | 75.79 | 0.0 | sound_manager: menú principal (alterna con menu_music_2) | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~76 BPM, en bucle | — | Validado en pruebas automáticas |
| `menu_music_2` | Música | `assets/audio/music/menu_music_2.ogg` | 84.71 | 0.0 | sound_manager: menú principal (alterna con menu_music) | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~68 BPM, en bucle | — | Validado en pruebas automáticas |
| `game_music` | Música | `assets/audio/music/game_music.ogg` | 75.00 | 0.0 | sound_manager: partida, días 1-3, 10-12… (rota cada 3 días con game_music_2/3) | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~128 BPM, en bucle | — | Validado en pruebas automáticas |
| `game_music_2` | Música | `assets/audio/music/game_music_2.ogg` | 69.57 | 0.0 | sound_manager: partida, días 4-6, 13-15… | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~138 BPM, en bucle | — | Validado en pruebas automáticas |
| `game_music_3` | Música | `assets/audio/music/game_music_3.ogg` | 81.36 | 0.0 | sound_manager: partida, días 7-9, 16-18… | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~118 BPM, en bucle | — | Validado en pruebas automáticas |
| `bonus_music` | Música | `assets/audio/music/bonus_music.ogg` | 57.60 | 0.0 | sound_manager: tras alcanzar la meta (fundido cruzado desde game_music) | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~150 BPM, en bucle | — | Validado en pruebas automáticas |
| `market_music` | Música | `assets/audio/music/market_music.ogg` | 55.38 | 0.0 | audio_feedback_bindings: mercado y elección de comodín | Composición propia (marimba, glockenspiel, bajo y percusión suave), ~104 BPM, en bucle | — | Validado en pruebas automáticas |

## 3. Prompts de generación

Efectos (duración pedida → máxima final; el modelo suele entregar tomas de 1–2 s y se recortan):

- `stroke` (0.5 s → ≤ 0.30 s, 1 variante, RMS -26 dBFS, paso bajo 7000 Hz): «Soft light whoosh of a fingertip sliding through the air, gentle smooth airy swish, very short, no whistle, no sword slash, no wet sounds»
- `gummy_hit` (0.4 s → ≤ 0.30 s, 3 variantes, RMS -21 dBFS, paso bajo 6500 Hz): «Short soft thump of a finger pressing into a bouncy gelatin cube, elastic muffled pop, squishy contact, clean, no splash»
- `critical_hit` (0.6 s → ≤ 0.45 s, 2 variantes, RMS -18 dBFS, paso bajo 7500 Hz): «Bouncy jelly impact with a bigger punchy elastic pop and a tiny inner crunchy snap, satisfying and powerful but friendly, short, not an explosion»
- `gummy_break` (0.7 s → ≤ 0.55 s, 3 variantes, RMS -19 dBFS, paso bajo 7500 Hz): «Satisfying jelly cube bursting, quick wet splash and squish with a cheerful candy pop, clean and short, no glass»
- `hard_candy_hit` (0.4 s → ≤ 0.25 s, 2 variantes, RMS -22 dBFS, paso bajo 6500 Hz): «Dry short tap of a sugar cube hitting a wooden table, hollow dry tock, no ring, no metal»
- `hard_candy_break` (0.7 s → ≤ 0.50 s, 2 variantes, RMS -20 dBFS, paso bajo 7500 Hz): «Sugar cube crumbling, dry granular crunch of compacted sugar disintegrating, short, not glass, not ceramic, not an explosion»
- `chain_pop` (0.7 s → ≤ 0.55 s, 1 variante, RMS -21 dBFS, paso bajo 7500 Hz): «Quick sequence of four tiny bubble pops rising in pitch, cascading chain reaction, cute and bouncy, short»
- `combo` (0.9 s → ≤ 0.70 s, 1 variante, RMS -19 dBFS, paso bajo 8000 Hz): «Cheerful quick ascending three-note flourish on marimba and glockenspiel, rewarding, warm, short»
- `streak_break` (0.9 s → ≤ 0.70 s, 1 variante, RMS -21 dBFS, paso bajo 6500 Hz): «Small soft thud followed by a single descending muted note, gentle disappointment, not harsh, not sad»
- `low_energy` (1.0 s → ≤ 0.90 s, 1 variante, RMS -22 dBFS, paso bajo 3500 Hz): «Two slow soft low heartbeat thumps, deep gentle pulse, very short»
- `warning` (0.8 s → ≤ 0.60 s, 1 variante, RMS -21 dBFS, paso bajo 6000 Hz): «Two warm gentle wooden mallet taps, calm discreet reminder, not an alarm»
- `countdown_tick` (0.3 s → ≤ 0.15 s, 1 variante, RMS -24 dBFS, paso bajo 6000 Hz): «Single very short clean muted wooden tick, soft click»
- `tool_equip` (0.5 s → ≤ 0.40 s, 1 variante, RMS -21 dBFS, paso bajo 6500 Hz): «Wooden tool handle snapping into place with a soft solid click, satisfying fit, short»
- `coin_reward` (0.4 s → ≤ 0.30 s, 2 variantes, RMS -21 dBFS, paso bajo 5800 Hz): «Single small gold coin scoring, short warm metallic ting with a tiny bounce, bright but soft, extremely short»
- `jackpot` (1.2 s → ≤ 1.20 s, 1 variante, RMS -17 dBFS, paso bajo 8500 Hz): «A handful of coins scoring like a slot machine payout, bright warm coin cascade with a cheerful chime, cozy and short»
- `jackpot_grand` (2.0 s → ≤ 2.00 s, 1 variante, RMS -16 dBFS, paso bajo 9000 Hz): «Short triumphant cozy celebration: a coin cascade with a bright rising melody of bells and glockenspiel ending on a warm held chord, joyful, no alarm, not harsh»
- `streak_milestone` (0.7 s → ≤ 0.70 s, 1 variante, RMS -19 dBFS, paso bajo 8500 Hz): «Two clean ascending bright bell notes, short rewarding ding-ding»
- `bonus_start` (1.2 s → ≤ 1.20 s, 1 variante, RMS -18 dBFS, paso bajo 8500 Hz): «Warm cheerful ascending chime confirming a goal reached, celesta and marimba, uplifting, short, does not sound like an ending»
- `day_complete` (1.8 s → ≤ 1.80 s, 1 variante, RMS -18 dBFS, paso bajo 8500 Hz): «Short warm conclusive melody of objective completed, marimba piano and music box, resolving on a pleasant final chord»
- `run_success` (2.0 s → ≤ 2.00 s, 1 variante, RMS -17 dBFS, paso bajo 8500 Hz): «Joyful short triumphant melody, bright bells piano and marimba, victory, warm and cozy, ends on a bright resolved chord»
- `run_failure` (2.0 s → ≤ 2.00 s, 1 variante, RMS -21 dBFS, paso bajo 7000 Hz): «Gentle descending soft melody of three notes, comforting and calm, kalimba and piano, not comical, not dramatic»
- `achievement` (0.8 s → ≤ 0.80 s, 1 variante, RMS -19 dBFS, paso bajo 9000 Hz): «Short positive two-note musical pop notification, bright pleasant chime slightly high pitched, clear and rewarding»
- `button_press` (0.3 s → ≤ 0.15 s, 2 variantes, RMS -23 dBFS, paso bajo 7000 Hz): «Short rounded tactile pop, soft bubble tap, clean»
- `button_back` (0.3 s → ≤ 0.18 s, 1 variante, RMS -23 dBFS, paso bajo 6500 Hz): «Short soft lower-pitched rounded pop, gentle tap»
- `tab_change` (0.2 s → ≤ 0.15 s, 1 variante, RMS -24 dBFS, paso bajo 6500 Hz): «Soft light wooden click, short and clean»
- `modal_open` (0.5 s → ≤ 0.40 s, 1 variante, RMS -23 dBFS, paso bajo 7000 Hz): «Light soft swish sliding with a gentle tap at the end, a small panel appearing»
- `modal_close` (0.5 s → ≤ 0.35 s, 1 variante, RMS -24 dBFS, paso bajo 6500 Hz): «Reverse soft swish with a very light muted tap, a small panel closing»
- `pause_in` (0.5 s → ≤ 0.40 s, 1 variante, RMS -22 dBFS, paso bajo 4500 Hz): «Muffled soft dull tap, gentle interruption»
- `resume_out` (0.4 s → ≤ 0.30 s, 1 variante, RMS -22 dBFS, paso bajo 7000 Hz): «Short soft rising bubbly pop, resuming»
- `action_success` (0.7 s → ≤ 0.60 s, 1 variante, RMS -21 dBFS, paso bajo 8000 Hz): «Short positive two-note soft chime confirmation, warm»
- `trail_select` (0.6 s → ≤ 0.50 s, 1 variante, RMS -24 dBFS, paso bajo 5500 Hz): «Small soft sparkle fizz, tiny bubbles twinkling, short»
- `purchase` (0.9 s → ≤ 0.90 s, 1 variante, RMS -19 dBFS, paso bajo 8500 Hz): «Small warm cash register ka-ching, cute short bell and drawer, cozy, not harsh»
- `unlock` (0.6 s → ≤ 0.50 s, 1 variante, RMS -20 dBFS, paso bajo 8000 Hz): «Satisfying small mechanical padlock unlocking, crisp metallic latch click and clack, short»
- `offer_reserve` (0.4 s → ≤ 0.30 s, 1 variante, RMS -23 dBFS, paso bajo 6500 Hz): «Small rubber stamp pressed onto paper, soft light thump and paper rustle»
- `special_order` (1.4 s → ≤ 1.30 s, 1 variante, RMS -19 dBFS, paso bajo 8500 Hz): «Warm gentle shop door bell ding-dong, a customer arriving, cozy»
- `prestige_purchase` (1.4 s → ≤ 1.30 s, 1 variante, RMS -19 dBFS, paso bajo 5500 Hz): «A short soft confirmation tap followed by a warm sparkling celesta and chime twinkle, magical star purchase»
- `card_deal` (0.8 s → ≤ 0.70 s, 1 variante, RMS -22 dBFS, paso bajo 7000 Hz): «Several playing cards sliding and being dealt onto a soft felt surface, quick soft swishes»
- `card_flip` (0.3 s → ≤ 0.20 s, 1 variante, RMS -23 dBFS, paso bajo 7000 Hz): «A single playing card quick light flick on felt, short paper flap»
- `card_select` (0.6 s → ≤ 0.50 s, 1 variante, RMS -20 dBFS, paso bajo 8000 Hz): «A playing card placed firmly onto felt with a soft thump and a tiny positive chime»
- `reroll` (0.9 s → ≤ 0.80 s, 1 variante, RMS -22 dBFS, paso bajo 7000 Hz): «A deck of cards riffle shuffled, quick soft shuffling»
- `offer_reroll` (0.8 s → ≤ 0.70 s, 1 variante, RMS -22 dBFS, paso bajo 7000 Hz): «Paper price tags and little labels rustling and reshuffling, light papery shuffle with tiny taps»

Música:

- `menu_music` (~76 BPM): «Mañana de azúcar — do mayor, 76 bpm. Caja de música y glockenspiel con eco sobre pad cálido, arpegios de campanilla y bajo suave; sin batería; armonía de séptimas; forma A B A»
- `menu_music_2` (~68 BPM): «Nube de algodón — fa mayor, 68 bpm. Piano eléctrico suave sobre pad amplio con shaker leve y chispas de campanilla; forma A B A»
- `game_music` (~128 BPM): «Fiebre de gominola — sol mayor, 128 bpm. Marimba con toque de onda cuadrada, arpegios saltarines, bajo pulsado sincopado, kick suave, palmada y shaker; intro, A, A con glockenspiel, B, puente y B final»
- `game_music_2` (~138 BPM): «Turno de noche — re menor, 138 bpm. Marimba y cuadrada suave sobre bajo en octavas y kick sincopado; algo más tenso»
- `game_music_3` (~118 BPM): «Caramelo exprés — si bemol mayor, 118 bpm. Acordes de séptima funky, marimba juguetona, piano eléctrico arpegiado y bloque de madera»
- `bonus_music` (~150 BPM): «¡Meta alcanzada! — do mayor, 150 bpm. Festiva: arpegios rápidos, marimba y glockenspiel, kick a negras»
- `market_music` (~104 BPM): «Tienda de dulces — fa mayor, 104 bpm. Ligera y juguetona: marimba, bajo saltarín, bloque de madera y brisa de shaker»

## 4. Reglas de reproducción (`SoundManager` + `AudioCatalog`)

- Pool de 12 voces; máximo 3 voces por evento; intervalos mínimos en lo repetitivo; variación de tono de 2–4 % en lo frecuente.
- Una sola fanfarria a la vez: una de mayor prioridad sustituye a otra inferior; los jackpots nunca se descartan por intervalo mínimo y pueden encadenarse (0,35 s normal, 0,6 s premio mayor).
- La recompensa de un cubo suena al terminar su ruptura, de modo que `gummy_break` siempre se percibe; `jackpot` y `jackpot_grand` tienen prioridad sobre `coin_reward`.
- La música baja bajo los jingles (`DUCKING`) y en la pausa se cierra con un paso bajo a 900 Hz. Cuatro pistas con fundido cruzado de 1,1 s, nivel −8 dB; buses `Music` y `SFX` ajustables y limitador duro en Master.

## 5. Pipeline

1. Editar `tools/asset_pipeline/audio_spec.py` (prompts, duraciones, niveles).
2. Generar tomas con ElevenLabs y guardarlas como `<evento>__<id>.mp3`.
3. `process_audio.py <tomas> assets/audio` y `process_music.py <tomas> assets/audio/music`.
4. Importar en Godot, ajustar dB en el catálogo si hace falta y ejecutar `build_audio_report.py`.
