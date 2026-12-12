# Crazy Gummy — mapa de audio

La referencia oficial y completa (cada sonido, dónde suena, descripción de generación,
volúmenes, descartes y pendientes) es **[`AUDIO_DESIGN_REPORT.md`](../../AUDIO_DESIGN_REPORT.md)**.
Este archivo solo resume la estructura y el sistema.

Identidad sonora (v0.5): **cozy ASMR** — gelatina de silicona, malvavisco, madera, cerámica,
fieltro, caja de música, celesta y arpa; cercano, suave y cálido, sin whooshes ni silbidos.

## Estructura

```text
assets/audio/
├── gameplay/   # golpes, roturas, trazo, caída y lanzamiento de cubos, avisos
├── rewards/    # monedas, jackpot, premio mayor, racha, logros, resultados
├── ui/         # botones, paneles, compras, pausa, confirmaciones
├── cards/      # cartas y comodines
├── prestige/   # reputación y compras permanentes
├── music/      # cuatro temas en bucle (menú, partida, bonus, mercado)
└── ambient/    # dos ambientes en bucle
```

SFX: `.wav` PCM 16 bits mono 44,1 kHz, sin silencios ni cortes, paso bajo (3–8 kHz) y limitador
suave (techo −1,5 dBFS). Música: `.ogg` estéreo, −19 LUFS, bucle sin costura. Ambientes: `.ogg`, −30 LUFS.

## Sistema (`src/services/sound_manager.gd`, `src/audio/audio_catalog.gd`)

- Variantes por evento (`<id>.wav`, `<id>_2.wav`, `<id>_3.wav`): una al azar sin repetir la anterior,
  con variación de tono (`PITCH_VARIATION`) y separación mínima (`MIN_INTERVAL`) en lo frecuente.
- Pool de 12 voces; música por contexto con fundido cruzado de 1,1 s; ducking bajo los jingles
  (`DUCKING`); filtro paso bajo en la pausa; limitador en Master.
- `jackpot` (jackpot normal) y `jackpot_grand` (gomita dorada, premio mayor) son eventos distintos.

## Regenerar o añadir sonidos

Ver §8 de `AUDIO_DESIGN_REPORT.md`. Prompts exactos: `tools/asset_pipeline/audio_spec.py`;
proceso: `tools/asset_pipeline/process_audio.py`; informe: `tools/asset_pipeline/build_audio_report.py`.
