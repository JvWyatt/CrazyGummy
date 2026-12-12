#!/usr/bin/env python3
"""Genera AUDIO_DESIGN_REPORT.md (referencia oficial del audio) a partir de los archivos reales.

Los datos medibles (archivo, duración, nivel, brillo, volumen del catálogo) salen de assets/audio y de
src/audio/audio_catalog.gd; las descripciones de intención están aquí. Uso:
    python3 tools/asset_pipeline/build_audio_report.py <carpeta con la copia del audio anterior>
Requiere numpy y soundfile (y ffmpeg vía imageio-ffmpeg para las músicas).
"""
import glob, os, re, subprocess, sys

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audio_spec as spec

# id: (dónde suena, acción, cómo debe escucharse, sensación, estado)
NEW, EDIT = "Nuevo (v0.5, reemplaza al anterior)", "Conservado y editado"
EVENTS = {
    # --- Gameplay -------------------------------------------------------------------------
    "stroke": ("Inicio del trazo (SwipeController)", "El dedo empieza a deslizarse sobre los cubos",
               "Yema del dedo deslizándose despacio sobre silicona blanda y brillante; roce suave y liso, sin chirrido ni silbido. Muy bajo y cercano.", "Tacto agradable, casi táctil", NEW),
    "gummy_hit": ("Golpe a un cubo de gelatina (GummyBlock)", "El trazo impacta un cubo sin romperlo",
                  "Dedo hundiéndose en gelatina gruesa: golpe grave y redondeado con un pequeño chapoteo de silicona húmeda. Tres variantes con distinta profundidad.", "Blandura, peso amable", NEW),
    "critical_hit": ("Golpe crítico", "Golpe con probabilidad de crítico",
                     "Apretón firme y cremoso de un cubo de gelatina que se suelta con un pop húmedo, con un «ting» de celesta muy suave por encima (−11 dB). Dos variantes.", "Pequeña recompensa táctil, brillo cálido", NEW),
    "gummy_break": ("Cubo roto (GummyBlock); encadena su recompensa", "El cubo se parte y revela la gomita",
                    "Cubo de gelatina que se abre con un chasquido cremoso y húmedo y una liberación pegajosa; sin crujido de vidrio. Tres variantes.", "Satisfacción ASMR de aplastar y soltar", NEW),
    "hard_candy_hit": ("Impacto de caramelo duro", "El trazo toca un caramelo duro (penaliza)",
                       "Caramelo duro pequeño golpeado sobre una mesa de madera: «tock» sordo y corto, sin rebote metálico. Dos variantes.", "Aviso claro pero amable", NEW),
    "hard_candy_break": ("Caramelo duro roto por un comodín", "Un comodín rompe el caramelo",
                         "Caramelo de roca que se parte con un crujido amortiguado, como morder un cristal de azúcar; cercano, sin esquirlas agudas. Dos variantes.", "Crujiente y reconfortante", NEW),
    "gold_spawn": ("Aparece un cubo dorado (BlockSpawner)", "Entra un cubo de oro",
                   "Caja de música suave: tres notas ascendentes y titilantes, cálidas y redondas, con cola corta. Dos variantes.", "Pequeña magia, anticipación tranquila", NEW),
    "warning": ("Tiempo urgente (HUD)", "Quedan pocos segundos", "Dos golpes graves de mazo sobre madera; recordatorio sereno.", "Atención sin estrés", EDIT),
    "tool_equip": ("Equipar herramienta (HUD)", "Se cambia de herramienta",
                   "Mango de madera deslizándose en una bolsa de fieltro: roce suave y un golpe sordo. ", "Orden, artesanía", NEW),
    "countdown_tick": ("Cuenta atrás de los últimos segundos", "Cada segundo final",
                       "Toque seco y cálido de marimba/madera, una sola nota corta.", "Ritmo claro y suave", NEW),
    "day_start": ("Cartel de inicio de día", "Empieza un día nuevo", "Tres notas de marimba ascendentes que terminan en una campanita; alegre y breve.", "Apertura acogedora de la tienda", EDIT),
    "combo": ("Combo de trazo (el tono sube con el combo)", "Varios cubos seguidos en un trazo", "Arpegio de kalimba ascendente y burbujeante.", "Flujo, progresión", EDIT),
    "block_launch": ("Salida de un cubo (BlockSpawner)", "Un cubo sale lanzado hacia arriba",
                     "«Fwump» de malvavisco, amortiguado y redondo: un cubo lanzado con suavidad. Sin whoosh ni aire. Muy corto y bajo porque es el sonido más repetido. Tres variantes.", "Ligereza, juego", NEW),
    "block_miss": ("Caída de un cubo sin romperlo (GummyBlock)", "El cubo/terrón cae fuera de pantalla",
                   "Caída de un pequeño terrón de azúcar sobre madera: impacto corto, compacto y suave, con un leve crujido cristalino y un rebote diminuto. Sin silbidos ni sonidos agudos de desplazamiento. Tres variantes.", "Contacto natural y blando; sin reproche", NEW),
    "obstacle_launch": ("Sale un caramelo duro", "Aparece un obstáculo", "Caramelo duro lanzado: golpe grave y amortiguado, corto, sin whoosh.", "Aviso discreto", NEW),
    "streak_break": ("Se pierde la racha", "La racha se rompe",
                     "Gelatina que se desinfla con un suspiro de squish descendente, pequeño.", "Comprensivo, sin castigo", NEW),
    "low_energy": ("Resistencia baja (HUD)", "Poca resistencia", "Doble latido grave con un zumbido bajo.", "Aviso suave del cuerpo", EDIT),
    "chain_pop": ("Cadena de herramienta o receta", "Reacción en cadena entre cubos",
                  "Tres burbujitas húmedas y suaves en cascada, cercanas.", "Divertido, burbujeante", NEW),
    # --- Recompensas ----------------------------------------------------------------------
    "coin_reward": ("Recompensa normal al romper", "Se cobra una gomita",
                    "Cuenta de madera cayendo en un cuenco de cerámica: tintineo cálido y pequeño. Tres variantes con tono distinto.", "Ganancia amable que no cansa", NEW),
    "jackpot": ("Jackpot (probabilidad por Suerte)", "Se produce un jackpot normal",
                "Glissando de arpa ascendente seguido de carillones suaves de glockenspiel con cola brillante, y un chorro de monedas cayendo con suavidad en un cuenco (capa a −6 dB). Unos 2,7 s.", "Celebración clara, brillante pero cálida", "Nuevo (v0.5, reemplaza al anterior)"),
    "jackpot_grand": ("Gomita dorada (premio mayor)", "El cubo era dorado: jackpot ×2 de recompensa",
                      "Capa 1: oleada cálida de pad suave. Capa 2: glissando largo de arpa por dos octavas. Capa 3 (a 1,2 s): melodía de celesta y glockenspiel en cuatro notas con acorde final. Capa 4: polvo de destellos finos. Capa 5: monedas. Unos 4,5 s con una subida y un cierre memorable.", "Recompensa excepcional, más rica y larga que el jackpot", "Nuevo (v0.5)"),
    "bonus_start": ("Meta del día alcanzada", "Se cumple la meta; empieza el bonus", "Estallido de campanas con una lluvia de destellos suave.", "Alivio y alegría", EDIT),
    "streak_milestone": ("Hitos de racha", "Se alcanza un hito de racha", "Dos notas de celesta ascendentes con un brillo cálido.", "Orgullo suave", NEW),
    "day_complete": ("Día completado", "Termina el día cumpliendo la meta", "Jingle breve de xilófono y glockenspiel que cierra en acorde brillante.", "Cierre satisfactorio", EDIT),
    "run_success": ("Negocio exitoso (créditos)", "Se completa el negocio", "Caja de música y marimba con una melodía alegre y corta; sin metales.", "Triunfo acogedor", NEW),
    "run_failure": ("Quiebra", "No se cumple la meta del día", "Tres notas descendentes de kalimba, calmadas y reconfortantes.", "Consuelo; invita a reintentar", NEW),
    "achievement": ("Aviso de logro (toast)", "Se desbloquea un logro", "Campanita de trofeo con un brillo suave y una cola corta.", "Reconocimiento", EDIT),
    # --- Interfaz -------------------------------------------------------------------------
    "purchase": ("Compra de mejora u oferta", "Se compra algo", "Monedas pequeñas cayendo en un tarro de cerámica y una campanita cálida.", "Intercambio agradable", NEW),
    "unlock": ("Desbloquear receta o herramienta", "Se desbloquea algo", "Dos notas ascendentes de caja de música, suaves y cálidas.", "Descubrimiento", NEW),
    "button_press": ("Botones y sliders", "Se pulsa un botón",
                     "Toque redondeado sobre un malvavisco blando: pop amortiguado y muy corto. Tres variantes con ligera variación de tono.", "Táctil y discreto", NEW),
    "button_back": ("Botones de cerrar/volver", "Se retrocede", "Toque grave y blando sobre una almohada.", "Despedida suave", NEW),
    "tab_change": ("Cambio de pestaña", "Se cambia de sección", "Toque de madera suave con un clic redondo diminuto.", "Orden, fluidez", NEW),
    "modal_open": ("Abrir paneles", "Aparece una ventana", "Roce de tela y papel con un golpe sordo de almohada: un panel que se abre.", "Calma, sin salto", NEW),
    "modal_close": ("Cerrar paneles", "Se cierra una ventana", "Roce de tela que se cierra con un golpe grave suave.", "Calma", NEW),
    "action_success": ("Guardar y salir / reiniciar", "Acción confirmada", "Campanita doble de glockenspiel, cálida.", "Confirmación tranquila", EDIT),
    "pause_in": ("Abrir pausa (apaga la música)", "Se pausa el juego", "Golpe grave amortiguado y un descenso suave.", "Respiro", EDIT),
    "resume_out": ("Cerrar pausa", "Se reanuda", "Ascenso suave con un pop brillante pequeño.", "Vuelta a la acción", EDIT),
    "offer_reserve": ("Reservar una oferta", "Se reserva para mañana", "Pegatina pequeña presionada sobre papel: toque suave y un despegue delicado.", "Gesto cuidadoso", NEW),
    "special_order": ("Cartel de pedido especial", "Llega un pedido especial", "Campanilla de puerta de tienda, dos tonos suaves (ding-dong) y cálidos.", "Hospitalidad", NEW),
    "trail_select": ("Elegir color del trazo", "Se elige un trazo", "Destello burbujeante muy suave, finas burbujas y centelleo cálido.", "Detalle bonito", NEW),
    # --- Cartas y prestigio ---------------------------------------------------------------
    "card_flip": ("Seleccionar carta (vista previa)", "Se toca un comodín", "Naipe que se desliza y gira con un roce de papel.", "Ligereza", EDIT),
    "card_select": ("Confirmar comodín", "Se elige un comodín", "Naipe colocado con suavidad sobre fieltro verde con un tintineo diminuto.", "Elección con cuidado", NEW),
    "card_deal": ("Reparto de comodines", "Se reparten las cartas", "Varios naipes deslizándose con suavidad sobre fieltro.", "Mesa acogedora", NEW),
    "reroll": ("Cambiar cartas u ofertas", "Se rebaraja", "Baraja mezclándose despacio y con suavidad sobre fieltro.", "Paciencia, juego", NEW),
    "family_complete": ("Se completa una familia de comodines", "Tres de una familia", "Tres notas de campana ascendentes con una oleada mágica cálida.", "Colección completada", EDIT),
    "prestige_purchase": ("Compra permanente de prestigio", "Se compra una ventaja de prestigio",
                          "Campana profunda y cálida: un único golpe suave con brillo largo y tranquilo (la toma original bajada una octava para quitarle agudos).", "Algo duradero", NEW),
    "prestige_earned": ("Reputación ganada", "Se ganan estrellas", "Glissando de arpa ascendente que termina en un destello de estrella.", "Magia serena", EDIT),
}

OLD_REASONS = {
    "block_miss": "silbato deslizante descendente: el «silbido» que se quería eliminar",
    "block_launch": "boing con whoosh de aire", "stroke": "swish agudo y aireado", "obstacle_launch": "whoosh de cristal (89 % de energía sobre 4 kHz)",
    "gold_spawn": "99 % de la energía por encima de 4 kHz (centroide 10 kHz)", "gummy_break": "estallido húmedo con crujido agudo (centroide 6 kHz)",
    "hard_candy_break": "cristales rotos muy agudos (centroide 9 kHz)", "coin_reward": "tintineos de moneda muy agudos (centroide 5–12 kHz)",
    "jackpot": "tragaperras con cascada de monedas muy brillante (77 % sobre 4 kHz) y a −19 dB RMS", "streak_milestone": "barrido de campanas muy agudo (centroide 7,9 kHz)",
    "run_success": "fanfarria con trompetas, poco cozy", "run_failure": "trombón cómico descendente", "special_order": "alarma con redoble de caja",
    "trail_select": "destello de 11 kHz", "unlock": "brillo de 11 kHz", "purchase": "caja registradora brillante (50 % sobre 4 kHz)",
    "card_deal": "mezcla de papel muy aguda", "card_select": "golpe de carta con destello agudo", "modal_open": "whoosh de aire", "modal_close": "whoosh de aire",
    "button_press": "clics digitales secos", "button_back": "clic digital", "tab_change": "doble tic seco", "chain_pop": "pops agudos (19 % sobre 4 kHz)",
    "prestige_purchase": "campana muy brillante (94 % sobre 4 kHz)", "tool_equip": "clic de gatillo con destello", "countdown_tick": "tic de reloj de madera demasiado seco",
    "gummy_hit": "golpes de caucho algo secos y brillantes en dos variantes", "critical_hit": "chasquido agudo con «ping» de vidrio",
    "hard_candy_hit": "clack vítreo", "streak_break": "squelch cómico muy agudo", "offer_reserve": "tick agudo",
}


def sox_metrics(path: str) -> dict:
    data, sr = sf.read(path)
    if data.ndim > 1:
        data = data.mean(1)
    spectrum = np.abs(np.fft.rfft(data * np.hanning(len(data)))) ** 2
    freq = np.fft.rfftfreq(len(data), 1 / sr)
    total = spectrum.sum() + 1e-12
    return {"dur": len(data) / sr, "peak": 20 * np.log10(np.max(np.abs(data)) + 1e-9),
            "rms": 20 * np.log10(np.sqrt(np.mean(data ** 2)) + 1e-9), "cent": (spectrum * freq).sum() / total,
            "hf": 100 * spectrum[freq > 4000].sum() / total}


def catalog() -> dict:
    text = open(os.path.join(ROOT, "src/audio/audio_catalog.gd")).read()
    block = text[text.index("const SOUNDS"): text.index("const ALIASES")]
    return {m.group(1): (m.group(2), float(m.group(3))) for m in re.finditer(r'"(\w+)": \["(\w+)", (-?[\d.]+)\]', block)}


def files_for(event: str, folder: str) -> list[str]:
    out = [os.path.join(ROOT, "assets/audio", folder, event + ".wav")]
    out += sorted(glob.glob(os.path.join(ROOT, "assets/audio", folder, event + "_[0-9].wav")))
    return [p for p in out if os.path.exists(p)]


def level(db: float) -> str:
    return "%.1f" % db


def main(old_audio: str) -> None:
    cat = catalog()
    lines = []
    w = lines.append
    w("# AUDIO_DESIGN_REPORT — Crazy Gummy v0.5")
    w("")
    w("Referencia oficial del sistema de audio. Se genera con `tools/asset_pipeline/build_audio_report.py` a partir de los archivos reales, "
      "de `src/audio/audio_catalog.gd` y de la especificación `tools/asset_pipeline/audio_spec.py`; si cambias un sonido, regenera este documento.")
    w("")
    w("## 1. Dirección sonora")
    w("")
    w("**Cozy ASMR.** Todo suena cercano, suave y cálido, como una tienda de caramelos tranquila a media tarde. Paleta de materiales: gelatina de silicona, malvavisco, "
      "madera, cerámica, fieltro, papel, caja de música, celesta, arpa, kalimba y marimba. Se evitan los whooshes, los silbatos, el vidrio agudo y los clics digitales secos.")
    w("")
    w("Reglas que cumplen todos los efectos:")
    w("")
    w("- **Sin brillo agresivo:** paso bajo entre 3 y 8 kHz según el sonido y centroide espectral por debajo de 2,8 kHz en todos los efectos salvo dos variantes de `gummy_break` (3,3 y 3,6 kHz); cada archivo lleva su brillo medido en §3.")
    w("- **Un material por sonido** y una duración proporcional a su frecuencia de uso: lo más repetido (cubo lanzado, trazo, botón) es lo más corto y bajo.")
    w("- **Variantes** para lo frecuente (golpe, rotura, moneda, botón, trazo, caída de terrón, crítico, lanzamiento, caramelo duro) con variación de tono, sin repetir la misma dos veces seguidas.")
    w("- **Jerarquía de volumen:** táctil/frecuente < interfaz < recompensas < jackpot < premio mayor.")
    w("")
    w("**Herramienta de generación.** Todo el audio se generó con **ElevenLabs** (efectos: `eleven_text_to_sound_v3`, `prompt_influence` 0,5; música: `eleven_music_v2_5`). "
      "No se usó Suno: no está disponible en este entorno y se acordó trabajar solo con ElevenLabs.")
    w("")
    w("## 2. Auditoría de partida (antes de esta renovación)")
    w("")
    w("Se midieron los 62 efectos y las 4 músicas. Hallazgos que motivaron el trabajo:")
    w("")
    w("- 14 efectos tenían más del 60 % de su energía por encima de 4 kHz (`gold_spawn`, `coin_reward` ×2, `jackpot`, `streak_milestone`, `trail_select`, `unlock`, `hard_candy_break`, `gummy_break`, `prestige_purchase`…), con centroides de 6 a 12 kHz: demasiado brillantes para un juego cozy.")
    w("- Casi todas las recompensas estaban a −19/−20 dB RMS, muy por encima de la música (−28 dB).")
    w("- `block_miss` (la caída del cubo) era un silbato deslizante; `block_launch` y los paneles usaban whooshes de aire.")
    w("- `run_success` usaba trompetas y `special_order` un redoble de caja: poco acogedores.")
    w("- La música ya era cozy: 62–99 BPM, centroides de 190–400 Hz, variación de volumen de 0,7 a 6 dB y sin picos; se **conserva**.")
    w("")
    w("## 3. Inventario de sonidos finales")
    w("")
    w("Columnas de nivel: **RMS** y **pico** del archivo (dBFS); **vol. catálogo** es el ajuste en dB de `audio_catalog.gd` (mezcla relativa). "
      "**Brillo** = centroide espectral en Hz (menor = más cálido).")
    w("")
    groups = [("Gameplay", "gameplay"), ("Recompensas", "rewards"), ("Interfaz", "ui"), ("Cartas", "cards"), ("Prestigio", "prestige")]
    new_total = edit_total = 0
    for title, folder in groups:
        w("### %s" % title)
        w("")
        for event, (where, action, desc, feel, status) in EVENTS.items():
            if event not in cat or cat[event][0] != folder:
                continue
            paths = files_for(event, folder)
            if not paths:
                continue
            m = sox_metrics(paths[0])
            durs = "%.2f s" % m["dur"] if len(paths) == 1 else "%.2f–%.2f s" % (min(sox_metrics(p)["dur"] for p in paths), max(sox_metrics(p)["dur"] for p in paths))
            rel = ", ".join("`assets/audio/%s/%s`" % (folder, os.path.basename(p)) for p in paths)
            if status.startswith("Nuevo"):
                new_total += 1
            else:
                edit_total += 1
            w("#### `%s`" % event)
            w("")
            w("- **Archivos:** %s" % rel)
            w("- **Dónde suena:** %s" % where)
            w("- **Acción que representa:** %s" % action)
            w("- **Cómo debe escucharse:** %s" % desc)
            w("- **Textura / intensidad / duración:** RMS %s dB, pico %s dB, %s; brillo %d Hz (%.0f %% de la energía sobre 4 kHz); vol. catálogo %s dB." % (
                level(m["rms"]), level(m["peak"]), durs, m["cent"], m["hf"], level(cat[event][1])))
            w("- **Sensación:** %s" % feel)
            w("- **Estado:** %s" % status)
            if event in spec.FINAL or event in spec.LAYERED:
                prompts = []
                if event in spec.LAYERED:
                    prompts = [(k, spec.GEN[k][0]) for k, _, _ in spec.LAYERED[event][3]]
                elif event in spec.FINAL:
                    prompts = [(k, spec.GEN[k][0]) for k in spec.FINAL[event][1]]
                if prompts:
                    w("- **Descripción de generación (punto de partida para rehacerlo):**")
                    for key, prompt in prompts:
                        extra = ""
                        if event in spec.SLOW:
                            extra = " Después se reproduce a 0,5× (una octava más grave)."
                        if event in spec.LAYERED:
                            layer = [l for l in spec.LAYERED[event][3] if l[0] == key][0]
                            extra = " Capa a +%.1f s, %+.0f dB." % (layer[1], layer[2])
                        w("  - `%s` (%.1f s): «%s».%s" % (key, spec.GEN[key][1], prompt, extra))
                    if event in spec.FINAL:
                        w("  - Proceso: selección de la toma más cálida, paso bajo %d Hz, RMS objetivo %.0f dB (+ compensación de nivel), limitador suave a −1,5 dBFS." % (spec.FINAL[event][4], spec.FINAL[event][3]))
                    elif event in spec.LAYERED:
                        w("  - Proceso: mezcla de capas, paso bajo %d Hz, RMS objetivo %.0f dB, limitador suave a −1,5 dBFS." % (spec.LAYERED[event][2], spec.LAYERED[event][1]))
            w("")
    w("Resumen: %d sonidos nuevos y %d conservados y editados (solo nivel y paso bajo)." % (new_total, edit_total))
    w("")
    w("### Alias (eventos que reutilizan otro sonido)")
    w("")
    text = open(os.path.join(ROOT, "src/audio/audio_catalog.gd")).read()
    block = text[text.index("const ALIASES"): text.index("## Eventos muy repetidos")]
    pairs = re.findall(r'"(\w+)": "(\w+)"', block)
    w(", ".join("`%s` → `%s`" % p for p in pairs) + ".")
    w("")
    w("## 4. Música y ambiente por sección")
    w("")
    w("La música se **conserva**: la auditoría la confirma como cozy (ver §2) y se mantiene el sistema de contextos con fundido cruzado de 1,1 s. "
      "Los archivos no se regeneraron en esta renovación; abajo, sus mediciones y la descripción de uso para poder rehacerlos.")
    w("")
    w("| Sección | Archivo | Duración | BPM aprox. | Brillo (Hz) | Papel |")
    w("|---|---|---|---|---|---|")
    ff = os.environ.get("FFMPEG", "")
    if not ff:
        import imageio_ffmpeg
        ff = imageio_ffmpeg.get_ffmpeg_exe()
    info = {"menu_music": ("Menú principal", "~99", "Cálido y relajante: acompaña sin presionar"),
            "market_music": ("Mercado y elección de comodín", "~92", "Acogedor, para navegar sin distraer"),
            "game_music": ("Partida", "~62", "Lento y estable (variación 0,7 dB) para sesiones largas"),
            "bonus_music": ("Bonus tras la meta", "~68", "Un poco más luminoso, sin urgencia")}
    for mid, (sect, bpm, role) in info.items():
        path = os.path.join(ROOT, "assets/audio/music", mid + ".ogg")
        raw = subprocess.run([ff, "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", "22050", "-"], capture_output=True, check=True).stdout
        d = np.frombuffer(raw, np.float32)
        spectrum = np.abs(np.fft.rfft(d[: 22050 * 20])) ** 2
        freq = np.fft.rfftfreq(min(len(d), 22050 * 20), 1 / 22050)
        w("| %s | `assets/audio/music/%s.ogg` | %.0f s | %s | %d | %s |" % (sect, mid, len(d) / 22050, bpm, (spectrum * freq).sum() / spectrum.sum(), role))
    w("")
    w("Ambientes bajo la música (bucle de 18,5 s, ~−33 dB RMS): `ambient_menu.ogg` (menú y mercado, murmullo cálido de tienda) y `ambient_game.ogg` (partida y bonus).")
    w("")
    w("Reglas de uso: menú → `menu_music`; partida (y cada día nuevo) → `game_music`; meta alcanzada → `bonus_music`; elegir comodín y mercado → `market_music`. "
      "La música baja unos 7 dB bajo los jingles (`DUCKING`) y en la pausa se cierra con un filtro paso bajo a 900 Hz.")
    w("")
    w("## 5. Configuración de volúmenes y mezcla")
    w("")
    w("- **Buses:** `Music`, `SFX` (ajustables por el jugador) y `Master` con limitador duro de seguridad.")
    w("- **Constantes (`sound_manager.gd`):** música −8 dB, ambiente −3 dB, ducking de música a −15 dB bajo jingles, fundido de 1,1 s, filtro de pausa 900 Hz, pool de 12 voces.")
    w("- **Anti-metralleta:** separación mínima entre repeticiones (`MIN_INTERVAL`: lanzamiento 0,09 s, caída 0,25 s, trazo 0,05 s, botón 0,04 s…) y variación de tono (`PITCH_VARIATION`, 2–6 %).")
    w("- **Duraciones de ducking:** jackpot 2,6 s y premio mayor 4,6 s, para que la música no tape el jingle.")
    w("")
    w("### Medición en el juego real")
    w("")
    w("Sesión grabada con el motor (`tools/validation/record_audio_session.gd`) y medida con `analyze_audio_session.py`. "
      "«Sobre el lecho» es el RMS del evento (ventana de 160 ms alrededor del pico) menos el RMS de música + ambiente de su sección.")
    w("")
    measure = os.path.join(ROOT, "tools/validation/audio_session_measure.txt")
    if os.path.exists(measure):
        w("```text")
        w(open(measure).read().rstrip())
        w("```")
        w("")
    w("### Tabla de volúmenes por evento (`audio_catalog.gd`)")
    w("")
    w("| Evento | Carpeta | dB |")
    w("|---|---|---|")
    for event, (folder, db) in cat.items():
        if folder in ("music", "ambient"):
            continue
        w("| `%s` | %s | %s |" % (event, folder, level(db)))
    w("")
    w("## 6. Recursos descartados y motivo")
    w("")
    w("Se sustituyeron todos los efectos de la versión anterior (ElevenLabs v0.041) salvo los 13 conservados. Esa versión solo existe en la copia `~/Descargas/CrazyGummy_audio_backup_v2/` "
      "(no estaba commiteada); el commit `644d0a7` conserva la primera versión sintetizada.")
    w("")
    w("| Evento | Motivo de la sustitución | Antes (centroide / % sobre 4 kHz) | Ahora |")
    w("|---|---|---|---|")
    for event, reason in OLD_REASONS.items():
        if event not in cat:
            continue
        folder = cat[event][0]
        old = os.path.join(old_audio, "audio", folder, event + ".wav")
        new = os.path.join(ROOT, "assets/audio", folder, event + ".wav")
        if os.path.exists(old) and os.path.exists(new):
            a, b = sox_metrics(old), sox_metrics(new)
            w("| `%s` | %s | %d Hz / %.0f %% | %d Hz / %.0f %% |" % (event, reason, a["cent"], a["hf"], b["cent"], b["hf"]))
    w("")
    w("También se descartó `warning_short.wav` (sin uso). Los archivos intermedios de generación (tomas no elegidas) no se conservan en el repositorio: se pueden regenerar con los prompts de §3.")
    w("")
    w("## 7. Pendientes y limitaciones")
    w("")
    w("- **Suno no se utilizó:** no hay integración disponible en este entorno; todo se hizo con ElevenLabs.")
    w("- **Sin escucha humana:** la selección de tomas y el ajuste de mezcla se hicieron por análisis (espectro, picos, nivel frente a la música en una sesión grabada del juego real). Conviene una pasada de oído, sobre todo a `gummy_break`, `jackpot` frente a `jackpot_grand`, y las variantes de `block_miss`.")
    w("- `gummy_break` y `prestige_purchase` conservan algo de energía aguda (ver §3) por la naturaleza del material; se suavizaron con paso bajo, pero siguen siendo los más brillantes de su categoría.")
    w("- `trail_select` (destello burbujeante) es lo más cercano a un «shhh» de ruido: si resulta molesto, sustituirlo por una nota única de celesta muy baja.")
    w("- La música no se regeneró: se conserva por la auditoría, pero el prompt original no se guardó; las descripciones de §4 son las de uso y medición.")
    w("- El panel de depuración temporal del menú sigue siendo visible solo en debug y no tiene sonidos propios.")
    w("")
    w("## 8. Cómo regenerar o añadir un sonido")
    w("")
    w("1. Añadir el prompt a `GEN` y la receta a `FINAL`/`LAYERED` en `tools/asset_pipeline/audio_spec.py`.")
    w("2. Generar las tomas con ElevenLabs (nodo `sfx`, `eleven_text_to_sound_v3`, duración ≥ 0,5 s) y guardarlas como `<clave>_<n>.mp3` en una carpeta.")
    w("3. `python3 tools/asset_pipeline/process_audio.py <carpeta> assets/audio` (selección de toma, paso bajo, nivel, limitador).")
    w("4. Registrar el evento en `src/audio/audio_catalog.gd` y comprobar con `tests/integration/test_audio_system.gd`.")
    w("5. Medir la mezcla con `record_audio_session.gd` + `analyze_audio_session.py` y ajustar el dB del catálogo.")
    w("6. Regenerar este informe con `build_audio_report.py`.")
    open(os.path.join(ROOT, "AUDIO_DESIGN_REPORT.md"), "w").write("\n".join(lines) + "\n")
    print("AUDIO_DESIGN_REPORT.md: %d líneas" % len(lines))


if __name__ == "__main__":
    main(sys.argv[1])
