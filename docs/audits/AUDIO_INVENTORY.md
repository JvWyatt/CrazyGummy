# Inventario real del audio de Crazy Gummy

Generado por `tools/asset_pipeline/build_audio_report.py`. Detalle completo y prompts en `AUDIO_DESIGN_REPORT.md`.

| Categoría | Eventos | Archivos |
|---|---:|---:|
| Gameplay | 12 | 19 |
| Mercado | 7 | 7 |
| Recompensas | 9 | 10 |
| Interfaz | 9 | 10 |
| Cartas | 4 | 4 |
| Música | 7 | 7 |
| **Total** | **48** | **57** |

- Formato: efectos WAV PCM 16 bits mono 44,1 kHz (50 archivos); música OGG Vorbis estéreo (7 archivos).
- Duración de efectos: 0.15–2.00 s. Peso total del audio: 9.5 MB.
- Variantes: gummy_hit ×3, critical_hit ×2, gummy_break ×3, hard_candy_hit ×2, hard_candy_break ×2, coin_reward ×2, button_press ×2.
- Eventos retirados (sin archivo ni referencia): `gold_spawn`, `block_miss`, `day_start`, `prestige_earned`, `family_complete`, `periodic_gift`, `ambient_menu`, `ambient_game`, `block_launch`, `obstacle_launch`.
- Alias activos: `gummy_reveal`→`gummy_break`, `fragments`→`gummy_break`, `gold_reward`→`jackpot`, `hard_candy_protected`→`hard_candy_hit`, `time_warning`→`warning`, `recipe_unlock`→`unlock`, `tool_unlock`→`unlock`, `navigation`→`button_press`, `confirm`→`button_press`, `pause`→`pause_in`, `resume`→`resume_out`, `cancel`→`button_back`, `settings_feedback`→`button_press`, `save_success`→`action_success`, `reset_success`→`action_success`, `run_quit`→`modal_open`, `credits`→`day_complete`.
- Pruebas: `tests/integration/test_audio_system.gd`, `test_audio_integral.gd`, `test_debug_prestige_audio.gd`, `tests/gameplay/test_streak_rules.gd`.
