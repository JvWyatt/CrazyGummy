# Crazy Gummy — mapa de audio

La referencia oficial y completa (cada sonido, dónde suena, prompt de generación, duración real,
volúmenes y restricciones) es **[`AUDIO_DESIGN_REPORT.md`](../../docs/audits/AUDIO_DESIGN_REPORT.md)**; el resumen de
cantidades está en [`docs/audits/AUDIO_INVENTORY.md`](../../docs/audits/AUDIO_INVENTORY.md). Este archivo solo
resume la estructura y el sistema.

Identidad sonora (v0.6): **confitería cozy con personalidad** — cálida y satisfactoria; golpes, roturas y
premios con cuerpo; lo frecuente, muy corto. Música: menús tranquilos (campanillas y pads) y partida/Bonus estilo arcade (chiptune), compuestos a mano y renderizados con `tools/asset_pipeline/compose_music.py`.

## Estructura

```text
assets/audio/
├── gameplay/   # trazo, golpes, roturas, terrones, cadena, combo, avisos, herramienta
├── rewards/    # monedas, jackpots, racha, bonus, resultados y logros
├── ui/         # botones, paneles, pausa, compras, desbloqueo, pedidos y ofertas
├── cards/      # reparto, previsualización, elección y barajado de comodines
├── prestige/   # compra con estrellas
└── music/      # siete temas en bucle: 2 de menú (alternan), 3 de partida (cambian cada 3 días), bonus y mercado
```

SFX: `.wav` PCM 16 bits mono 44,1 kHz, ≤ 2 s. Música: `.ogg` estéreo, −19 LUFS, bucle sin costura.

## Sistema (`src/services/sound_manager.gd`, `src/audio/audio_catalog.gd`)

- Variantes (`<id>.wav`, `<id>_2.wav`, `<id>_3.wav`) solo donde aportan: `gummy_hit` 3, `gummy_break` 3,
  `critical_hit` 2, `hard_candy_hit` 2, `hard_candy_break` 2, `coin_reward` 2, `button_press` 2.
- Pool de 12 voces; máximo 3 por evento; intervalos mínimos (`MIN_INTERVAL`); una sola fanfarria a la vez
  (`FANFARE_PRIORITY`); música con fundido cruzado de 1,1 s, ducking bajo los jingles y paso bajo en la pausa.
- `jackpot` y `jackpot_grand` tienen prioridad sobre `coin_reward` y no se descartan por intervalo mínimo.
- `reroll` es solo para cartas; `offer_reroll`, para las ofertas del mercado.

## Regenerar o añadir sonidos

Prompts exactos: `tools/asset_pipeline/audio_spec.py`; proceso: `process_audio.py` / `process_music.py`;
inventario: `build_audio_report.py`.
