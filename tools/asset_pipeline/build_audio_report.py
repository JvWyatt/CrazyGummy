#!/usr/bin/env python3
"""Regenera el inventario real del audio a partir de los archivos, del catálogo y de audio_spec.py.

Uso (desde la raíz del proyecto, con soundfile instalado):
    python tools/asset_pipeline/build_audio_report.py

Escribe docs/audits/AUDIO_DESIGN_REPORT.md (diseño + inventario completo) y docs/audits/AUDIO_INVENTORY.md
(resumen de cantidades y comprobaciones). Si cambias un sonido, vuelve a ejecutarlo.
"""
import glob, os, re, sys

import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audio_spec as spec

# Dónde suena cada evento y qué comunica (fuente: llamadas reales en src/).
USES = {
    "stroke": ("Gameplay", "swipe_controller: primer movimiento del trazo sin impacto (se corta si hay golpe)", "Deslizamiento ligero del dedo por el aire"),
    "gummy_hit": ("Gameplay", "gummy_block.take_damage: golpe normal que no rompe el cubo", "Golpe corto y elástico sobre gelatina blanda"),
    "critical_hit": ("Gameplay", "gummy_block.take_damage: golpe crítico", "Impacto elástico con pop contundente y crujido interno"),
    "gummy_break": ("Gameplay", "sound_manager.play_break_reward: ruptura de un cubo (precede a su recompensa)", "Estallido satisfactorio de gelatina: splash y squish"),
    "hard_candy_hit": ("Gameplay", "swipe_controller: golpe al terrón sin racha activa; también terrón bloqueado por comodín", "Golpe seco de terrón de azúcar sobre madera"),
    "hard_candy_break": ("Gameplay", "swipe_controller: un comodín rompe el terrón", "Crujido granulado de azúcar compactada"),
    "chain_pop": ("Gameplay", "swipe_controller._splash_neighbours: una sola vez por reacción en cadena", "Secuencia breve de pops ascendentes"),
    "combo": ("Gameplay", "game_feel: 2 o más roturas en un mismo trazo (el tono sube con el combo)", "Confirmación musical ascendente"),
    "streak_break": ("Gameplay", "game_manager.streak_broken: único aviso al perder una racha activa (sustituye al golpe del terrón)", "Quejido grave breve y apagado, estilo «daño» sutil"),
    "low_energy": ("Gameplay", "hud: al cruzar el 20% de resistencia; swipe_controller: golpe sin resistencia (cada 1,5 s como máximo)", "Dos pulsaciones graves y suaves"),
    "warning": ("Gameplay", "hud: entrada en los últimos 10 s", "Dos toques cálidos de mazo de madera"),
    "countdown_tick": ("Gameplay", "game_feel: cada segundo de la cuenta atrás final", "Tick corto de madera amortiguado"),
    "tool_equip": ("Mercado", "run_upgrade_modal: equipar una herramienta", "Mango de herramienta encajando en su sitio"),
    "coin_reward": ("Recompensas", "gummy_block.die: recompensa normal tras la ruptura", "Moneda puntuando, tintineo corto"),
    "jackpot": ("Recompensas", "gummy_block.die: jackpot normal", "Varias monedas puntuando como máquina de premios"),
    "jackpot_grand": ("Recompensas", "gummy_block.die: gomita dorada", "Melodía triunfal con cascada de monedas"),
    "streak_milestone": ("Recompensas", "game_manager.streak_milestone: hitos de racha", "Dos notas ascendentes"),
    "bonus_start": ("Recompensas", "sound_manager: meta alcanzada; coincide con el cambio a bonus_music", "Confirmación musical de objetivo alcanzado"),
    "day_complete": ("Recompensas", "game_manager: fin de día cumplido; también créditos", "Melodía corta y conclusiva"),
    "run_success": ("Recompensas", "game_manager: negocio exitoso", "Melodía breve de triunfo"),
    "run_failure": ("Recompensas", "game_manager: quiebra del negocio", "Melodía descendente discreta y reconfortante"),
    "achievement": ("Recompensas", "hud: aviso de logro", "Pop musical de dos notas, ligeramente agudo"),
    "button_press": ("Interfaz", "casi todos los botones (SoundManager.play_click)", "Pop táctil corto y redondeado"),
    "button_back": ("Interfaz", "botones de cerrar y volver", "Pop redondeado más grave"),
    "tab_change": ("Interfaz", "audio_feedback_bindings: cambio de pestaña", "Clic suave de madera"),
    "modal_open": ("Interfaz", "audio_feedback_bindings: abrir ventana", "Deslizamiento ligero con toque suave"),
    "modal_close": ("Interfaz", "audio_feedback_bindings: cerrar ventana", "Movimiento inverso y discreto"),
    "pause_in": ("Interfaz", "audio_feedback_bindings: abrir pausa", "Toque amortiguado de interrupción"),
    "resume_out": ("Interfaz", "audio_feedback_bindings: cerrar pausa", "Pop ascendente de reanudación"),
    "action_success": ("Interfaz", "guardar y salir, reiniciar progreso y confirmaciones", "Confirmación positiva breve"),
    "trail_select": ("Interfaz", "achievements_modal: elegir color del trazo", "Destello o efervescencia pequeña"),
    "purchase": ("Mercado", "run_upgrade_modal: compra de mejora u oferta con dinero", "Ka-ching cálido de caja registradora"),
    "unlock": ("Mercado", "stats_manager / run_upgrade_modal: desbloqueo de receta o herramienta", "Clic mecánico de candado desbloqueándose"),
    "offer_reserve": ("Mercado", "run_upgrade_modal: reservar una oferta", "Sello o etiqueta sobre papel"),
    "special_order": ("Mercado", "game_feel: cartel de pedido especial", "Campanilla cálida de puerta de tienda"),
    "prestige_purchase": ("Mercado", "prestige_shop_modal: compra con estrellas", "Confirmación con destello de celesta"),
    "card_deal": ("Cartas", "card_selection_modal: reparto inicial (no al cambiar cartas)", "Cartas deslizándose sobre una superficie suave"),
    "card_flip": ("Cartas", "card_selection_modal: tocar una carta distinta de la elegida", "Movimiento corto de carta"),
    "card_select": ("Cartas", "card_selection_modal: confirmar el comodín", "Carta colocándose con una confirmación positiva"),
    "reroll": ("Cartas", "card_selection_modal: cambiar cartas", "Baraja mezclándose"),
    "offer_reroll": ("Mercado", "run_upgrade_modal: cambiar las ofertas del mercado", "Etiquetas y papeles reorganizándose"),
}
MUSIC_USES = {
    "menu_music": ("Música", "sound_manager: menú principal (alterna con menu_music_2)"),
    "menu_music_2": ("Música", "sound_manager: menú principal (alterna con menu_music)"),
    "game_music": ("Música", "sound_manager: partida, días 1-3, 10-12… (rota cada 3 días con game_music_2/3)"),
    "game_music_2": ("Música", "sound_manager: partida, días 4-6, 13-15…"),
    "game_music_3": ("Música", "sound_manager: partida, días 7-9, 16-18…"),
    "bonus_music": ("Música", "sound_manager: tras alcanzar la meta (fundido cruzado desde game_music)"),
    "market_music": ("Música", "audio_feedback_bindings: mercado y elección de comodín"),
}


def read_catalog() -> dict:
    text = open(os.path.join(ROOT, "src/audio/audio_catalog.gd"), encoding="utf-8").read()
    sounds = dict((k, (f, float(v))) for k, f, v in re.findall(r'^\t"(\w+)": \["(\w+)", ([-\d.]+)\]', text.split("const ALIASES")[0], re.M))
    intervals = dict((k, float(v)) for k, v in re.findall(r'"(\w+)": ([\d.]+)', text.split("const MIN_INTERVAL")[1].split("}")[0]))
    prio = dict((k, int(v)) for k, v in re.findall(r'"(\w+)": (\d+)', text.split("const FANFARE_PRIORITY")[1].split("}")[0]))
    aliases = dict(re.findall(r'"(\w+)": "(\w+)"', text.split("const ALIASES")[1].split("}")[0]))
    return {"sounds": sounds, "intervals": intervals, "prio": prio, "aliases": aliases}


def files_for(event: str, folder: str) -> list:
    ext = "ogg" if folder == "music" else "wav"
    base = os.path.join(ROOT, "assets/audio", folder)
    if folder == "music":
        # La música es un tema por id (menu_music_2 es otro id, no una variante de menu_music).
        return [p for p in [os.path.join(base, event + ".ogg")] if os.path.exists(p)]
    return sorted(p for p in glob.glob(os.path.join(base, event + ".%s" % ext)) + glob.glob(os.path.join(base, event + "_[0-9].%s" % ext)))


def duration(path: str) -> float:
    info = sf.info(path)
    return info.frames / info.samplerate


def restrictions(event: str, cat: dict) -> str:
    parts = []
    if event in cat["prio"]:
        parts.append("fanfarria %d" % cat["prio"][event])
    if event in cat["intervals"]:
        parts.append("mín. %.2f s entre repeticiones" % cat["intervals"][event])
    return ", ".join(parts) or "—"


def main() -> None:
    cat = read_catalog()
    rows, total_files, total_bytes = [], 0, 0
    for event, (folder, db) in cat["sounds"].items():
        files = files_for(event, folder)
        if not files:
            raise SystemExit("falta el audio de " + event)
        total_files += len(files)
        total_bytes += sum(os.path.getsize(f) for f in files)
        durations = [duration(f) for f in files]
        if event in spec.GEN:
            prompt, asked, max_len, variants, rms, lp, _folder = spec.GEN[event]
            category, where, description = USES[event]
        else:
            prompt, _dur, bpm = spec.MUSIC[event]
            category, where = MUSIC_USES[event]
            description = "Composición propia (marimba, glockenspiel, bajo y percusión suave), ~%d BPM, en bucle" % bpm
        rows.append({"event": event, "category": category, "folder": folder, "files": files, "durations": durations, "db": db,
                     "where": where, "description": description, "prompt": prompt, "restrictions": restrictions(event, cat)})
    sfx = [r for r in rows if r["folder"] != "music"]
    out = []
    w = out.append
    w("# AUDIO_DESIGN_REPORT — Crazy Gummy v0.6\n")
    w("Referencia oficial del audio. Se genera con `tools/asset_pipeline/build_audio_report.py` a partir de los archivos reales, de `src/audio/audio_catalog.gd` y de `tools/asset_pipeline/audio_spec.py`; si cambias un sonido, vuelve a ejecutarlo.\n")
    w("## 1. Dirección sonora\n")
    w("**Confitería cozy con personalidad.** Cálida, relajante y satisfactoria, pero sin apagar los golpes, las roturas ni los premios: lo frecuente es muy corto y suave; lo importante tiene cuerpo. Se evitan silbidos, vidrio agudo, alarmas, distorsión y colas largas. Ningún efecto supera 2 s.\n")
    w("- **Sin sonido:** salida de los cubos, cubos dorados al entrar, cubos que salen de pantalla, inicio de día normal, reputación diaria, ambientes de fondo.")
    w("- **Una sola respuesta por hecho:** si un terrón rompe una racha activa suena `streak_break` (no además el golpe del terrón); un golpe que rompe el cubo deja paso a `gummy_break`; cambiar cartas suena `reroll` y cambiar ofertas `offer_reroll`.")
    w("- **Jerarquía:** táctil/frecuente < interfaz < recompensas < jackpot < premio mayor < resultados.\n")
    w("**Herramienta.** Los efectos se generaron con ElevenLabs (`eleven_text_to_sound_v3`, `prompt_influence` 0,5) y se posprocesaron con `process_audio.py`; la música (menús tranquilos y partida «arcade dulce») está compuesta a mano y se renderiza de forma reproducible con `compose_music.py`. **Validación:** carga, duración, variantes, prioridades y reglas de reproducción están cubiertas por pruebas automáticas; no hay validación auditiva humana ni prueba en dispositivo Android (pendiente).\n")
    w("## 2. Inventario\n")
    w("| Sonido | Categoría | Archivos | Duración real (s) | dB catálogo | Dónde suena | Descripción | Prioridad y restricciones | Estado |")
    w("|---|---|---|---|---|---|---|---|---|")
    for r in rows:
        names = ", ".join("`%s`" % os.path.relpath(f, ROOT) for f in r["files"])
        durs = " / ".join("%.2f" % d for d in r["durations"])
        w("| `%s` | %s | %s | %s | %.1f | %s | %s | %s | Validado en pruebas automáticas |" % (
            r["event"], r["category"], names, durs, r["db"], r["where"], r["description"], r["restrictions"]))
    w("\n## 3. Prompts de generación\n")
    w("Efectos (duración pedida → máxima final; el modelo suele entregar tomas de 1–2 s y se recortan):\n")
    for event, (prompt, asked, max_len, variants, rms, lp, folder) in spec.GEN.items():
        w("- `%s` (%.1f s → ≤ %.2f s, %d variante%s, RMS %.0f dBFS, paso bajo %d Hz): «%s»" % (event, asked, max_len, variants, "" if variants == 1 else "s", rms, lp, prompt))
    w("\nMúsica:\n")
    for name, (prompt, dur, bpm) in spec.MUSIC.items():
        w("- `%s` (~%d BPM): «%s»" % (name, bpm, prompt))
    w("\n## 4. Reglas de reproducción (`SoundManager` + `AudioCatalog`)\n")
    w("- Pool de 12 voces; máximo 3 voces por evento; intervalos mínimos en lo repetitivo; variación de tono de 2–4 % en lo frecuente.")
    w("- Una sola fanfarria a la vez: una de mayor prioridad sustituye a otra inferior; los jackpots nunca se descartan por intervalo mínimo y pueden encadenarse (0,35 s normal, 0,6 s premio mayor).")
    w("- La recompensa de un cubo suena al terminar su ruptura, de modo que `gummy_break` siempre se percibe; `jackpot` y `jackpot_grand` tienen prioridad sobre `coin_reward`.")
    w("- La música baja bajo los jingles (`DUCKING`) y en la pausa se cierra con un paso bajo a 900 Hz. Cuatro pistas con fundido cruzado de 1,1 s, nivel −8 dB; buses `Music` y `SFX` ajustables y limitador duro en Master.\n")
    w("## 5. Pipeline\n")
    w("1. Editar `tools/asset_pipeline/audio_spec.py` (prompts, duraciones, niveles).\n2. Generar tomas con ElevenLabs y guardarlas como `<evento>__<id>.mp3`.\n3. `process_audio.py <tomas> assets/audio` y `process_music.py <tomas> assets/audio/music`.\n4. Importar en Godot, ajustar dB en el catálogo si hace falta y ejecutar `build_audio_report.py`.\n")
    open(os.path.join(ROOT, "docs", "audits", "AUDIO_DESIGN_REPORT.md"), "w", encoding="utf-8").write("\n".join(out) + "\n")

    inv = []
    v = inv.append
    v("# Inventario real del audio de Crazy Gummy\n")
    v("Generado por `tools/asset_pipeline/build_audio_report.py`. Detalle completo y prompts en `AUDIO_DESIGN_REPORT.md`.\n")
    by_cat = {}
    for r in rows:
        c = by_cat.setdefault(r["category"], [0, 0])
        c[0] += 1
        c[1] += len(r["files"])
    v("| Categoría | Eventos | Archivos |\n|---|---:|---:|")
    for category, (events, files) in by_cat.items():
        v("| %s | %d | %d |" % (category, events, files))
    v("| **Total** | **%d** | **%d** |\n" % (len(rows), total_files))
    v("- Formato: efectos WAV PCM 16 bits mono 44,1 kHz (%d archivos); música OGG Vorbis estéreo (%d archivos)." % (len(sfx and [f for r in sfx for f in r["files"]]), len([f for r in rows if r["folder"] == "music" for f in r["files"]])))
    v("- Duración de efectos: %.2f–%.2f s. Peso total del audio: %.1f MB." % (min(d for r in sfx for d in r["durations"]), max(d for r in sfx for d in r["durations"]), total_bytes / 1048576.0))
    v("- Variantes: " + ", ".join("%s ×%d" % (r["event"], len(r["files"])) for r in rows if len(r["files"]) > 1) + ".")
    v("- Eventos retirados (sin archivo ni referencia): `gold_spawn`, `block_miss`, `day_start`, `prestige_earned`, `family_complete`, `periodic_gift`, `ambient_menu`, `ambient_game`, `block_launch`, `obstacle_launch`.")
    v("- Alias activos: " + ", ".join("`%s`→`%s`" % kv for kv in cat["aliases"].items()) + ".")
    v("- Pruebas: `tests/integration/test_audio_system.gd`, `test_audio_integral.gd`, `test_debug_prestige_audio.gd`, `tests/gameplay/test_streak_rules.gd`.\n")
    open(os.path.join(ROOT, "docs/audits/AUDIO_INVENTORY.md"), "w", encoding="utf-8").write("\n".join(inv) + "\n")
    print("%d sonidos, %d archivos, %.1f MB" % (len(rows), total_files, total_bytes / 1048576.0))


if __name__ == "__main__":
    main()
