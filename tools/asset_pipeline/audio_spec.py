"""Especificación del audio de Crazy Gummy (rediseño v0.6, «confitería cozy con personalidad»).

Dirección: cálido, limpio y satisfactorio. Los golpes, roturas y premios tienen cuerpo y carácter; lo
frecuente es muy corto. Sin whooshes agresivos, sin silbatos, sin vidrio agudo y sin colas largas.
Los cubos no suenan al salir ni al caer sin romperse; los cubos dorados no tienen sonido propio.

Los efectos se generan con ElevenLabs (`eleven_text_to_sound_v3`, prompt_influence 0,5) y `process_audio.py`
los posprocesa. La música ya no sale de ElevenLabs: la compone `compose_music.py` de forma procedural (los
textos de MUSIC describen cada pieza compuesta a mano; `process_music.py` queda para tomas externas).

GEN: evento -> (prompt, duración pedida s, duración máxima final s, variantes finales, RMS objetivo dBFS,
                paso bajo Hz, carpeta). Los prompts son los realmente enviados.
MUSIC: id -> (prompt, duración s, BPM orientativo).
"""

# Efectos. Variantes: solo donde aportan en acciones frecuentes (ver §14 del encargo).
GEN = {
    # --- Gameplay ---------------------------------------------------------------------------------
    "stroke": ("Soft light whoosh of a fingertip sliding through the air, gentle smooth airy swish, very short, no whistle, no sword slash, no wet sounds", 0.5, 0.30, 1, -26.0, 7000, "gameplay"),
    "gummy_hit": ("Short soft thump of a finger pressing into a bouncy gelatin cube, elastic muffled pop, squishy contact, clean, no splash", 0.4, 0.30, 3, -21.0, 6500, "gameplay"),
    "critical_hit": ("Bouncy jelly impact with a bigger punchy elastic pop and a tiny inner crunchy snap, satisfying and powerful but friendly, short, not an explosion", 0.6, 0.45, 2, -18.0, 7500, "gameplay"),
    "gummy_break": ("Satisfying jelly cube bursting, quick wet splash and squish with a cheerful candy pop, clean and short, no glass", 0.7, 0.55, 3, -19.0, 7500, "gameplay"),
    "hard_candy_hit": ("Dry short tap of a sugar cube hitting a wooden table, hollow dry tock, no ring, no metal", 0.4, 0.25, 2, -22.0, 6500, "gameplay"),
    "hard_candy_break": ("Sugar cube crumbling, dry granular crunch of compacted sugar disintegrating, short, not glass, not ceramic, not an explosion", 0.7, 0.50, 2, -20.0, 7500, "gameplay"),
    "chain_pop": ("Quick sequence of four tiny bubble pops rising in pitch, cascading chain reaction, cute and bouncy, short", 0.7, 0.55, 1, -21.0, 7500, "gameplay"),
    "combo": ("Cheerful quick ascending three-note flourish on marimba and glockenspiel, rewarding, warm, short", 0.9, 0.70, 1, -19.0, 8000, "gameplay"),
    "streak_break": ("Small soft thud followed by a single descending muted note, gentle disappointment, not harsh, not sad", 0.9, 0.70, 1, -21.0, 6500, "gameplay"),
    "low_energy": ("Two slow soft low heartbeat thumps, deep gentle pulse, very short", 1.0, 0.90, 1, -22.0, 3500, "gameplay"),
    "warning": ("Two warm gentle wooden mallet taps, calm discreet reminder, not an alarm", 0.8, 0.60, 1, -21.0, 6000, "gameplay"),
    "countdown_tick": ("Single very short clean muted wooden tick, soft click", 0.3, 0.15, 1, -24.0, 6000, "gameplay"),
    "tool_equip": ("Wooden tool handle snapping into place with a soft solid click, satisfying fit, short", 0.5, 0.40, 1, -21.0, 6500, "gameplay"),
    # --- Recompensas y resultados -----------------------------------------------------------------
    "coin_reward": ("Single small gold coin scoring, short warm metallic ting with a tiny bounce, bright but soft, extremely short", 0.4, 0.30, 2, -21.0, 5800, "rewards"),
    "jackpot": ("A handful of coins scoring like a slot machine payout, bright warm coin cascade with a cheerful chime, cozy and short", 1.2, 1.20, 1, -17.0, 8500, "rewards"),
    "jackpot_grand": ("Short triumphant cozy celebration: a coin cascade with a bright rising melody of bells and glockenspiel ending on a warm held chord, joyful, no alarm, not harsh", 2.0, 2.00, 1, -16.0, 9000, "rewards"),
    "streak_milestone": ("Two clean ascending bright bell notes, short rewarding ding-ding", 0.7, 0.70, 1, -19.0, 8500, "rewards"),
    "bonus_start": ("Warm cheerful ascending chime confirming a goal reached, celesta and marimba, uplifting, short, does not sound like an ending", 1.2, 1.20, 1, -18.0, 8500, "rewards"),
    "day_complete": ("Short warm conclusive melody of objective completed, marimba piano and music box, resolving on a pleasant final chord", 1.8, 1.80, 1, -18.0, 8500, "rewards"),
    "run_success": ("Joyful short triumphant melody, bright bells piano and marimba, victory, warm and cozy, ends on a bright resolved chord", 2.0, 2.00, 1, -17.0, 8500, "rewards"),
    "run_failure": ("Gentle descending soft melody of three notes, comforting and calm, kalimba and piano, not comical, not dramatic", 2.0, 2.00, 1, -21.0, 7000, "rewards"),
    "achievement": ("Short positive two-note musical pop notification, bright pleasant chime slightly high pitched, clear and rewarding", 0.8, 0.80, 1, -19.0, 9000, "rewards"),
    # --- Interfaz ---------------------------------------------------------------------------------
    "button_press": ("Short rounded tactile pop, soft bubble tap, clean", 0.3, 0.15, 2, -23.0, 7000, "ui"),
    "button_back": ("Short soft lower-pitched rounded pop, gentle tap", 0.3, 0.18, 1, -23.0, 6500, "ui"),
    "tab_change": ("Soft light wooden click, short and clean", 0.25, 0.15, 1, -24.0, 6500, "ui"),
    "modal_open": ("Light soft swish sliding with a gentle tap at the end, a small panel appearing", 0.5, 0.40, 1, -23.0, 7000, "ui"),
    "modal_close": ("Reverse soft swish with a very light muted tap, a small panel closing", 0.5, 0.35, 1, -24.0, 6500, "ui"),
    "pause_in": ("Muffled soft dull tap, gentle interruption", 0.5, 0.40, 1, -22.0, 4500, "ui"),
    "resume_out": ("Short soft rising bubbly pop, resuming", 0.4, 0.30, 1, -22.0, 7000, "ui"),
    "action_success": ("Short positive two-note soft chime confirmation, warm", 0.7, 0.60, 1, -21.0, 8000, "ui"),
    "trail_select": ("Small soft sparkle fizz, tiny bubbles twinkling, short", 0.6, 0.50, 1, -24.0, 5500, "ui"),
    # --- Mercado, herramientas y compras ---------------------------------------------------------
    "purchase": ("Small warm cash register ka-ching, cute short bell and drawer, cozy, not harsh", 0.9, 0.90, 1, -19.0, 8500, "ui"),
    "unlock": ("Satisfying small mechanical padlock unlocking, crisp metallic latch click and clack, short", 0.6, 0.50, 1, -20.0, 8000, "ui"),
    "offer_reserve": ("Small rubber stamp pressed onto paper, soft light thump and paper rustle", 0.4, 0.30, 1, -23.0, 6500, "ui"),
    "special_order": ("Warm gentle shop door bell ding-dong, a customer arriving, cozy", 1.4, 1.30, 1, -19.0, 8500, "ui"),
    "prestige_purchase": ("A short soft confirmation tap followed by a warm sparkling celesta and chime twinkle, magical star purchase", 1.4, 1.30, 1, -19.0, 5500, "prestige"),
    # --- Cartas y comodines ----------------------------------------------------------------------
    "card_deal": ("Several playing cards sliding and being dealt onto a soft felt surface, quick soft swishes", 0.8, 0.70, 1, -22.0, 7000, "cards"),
    "card_flip": ("A single playing card quick light flick on felt, short paper flap", 0.3, 0.20, 1, -23.0, 7000, "cards"),
    "card_select": ("A playing card placed firmly onto felt with a soft thump and a tiny positive chime", 0.6, 0.50, 1, -20.0, 8000, "cards"),
    "reroll": ("A deck of cards riffle shuffled, quick soft shuffling", 0.9, 0.80, 1, -22.0, 7000, "cards"),
    "offer_reroll": ("Paper price tags and little labels rustling and reshuffling, light papery shuffle with tiny taps", 0.8, 0.70, 1, -22.0, 7000, "ui"),
}

# Música (eleven_music_v2_5, instrumental): id -> (prompt, duración s, BPM orientativo).
# Identidad común: jazz cozy de cafetería, mismo tono (Fa mayor), piano de fieltro, contrabajo y escobillas.
MUSIC = {
    # Compuesta a mano y renderizada con tools/asset_pipeline/compose_music.py (ya no con ElevenLabs).
    "menu_music": ("Mañana de azúcar — do mayor, 76 bpm. Caja de música y glockenspiel con eco sobre pad cálido, arpegios de campanilla y bajo suave; sin batería; armonía de séptimas; forma A B A", 76, 76),
    "menu_music_2": ("Nube de algodón — fa mayor, 68 bpm. Piano eléctrico suave sobre pad amplio con shaker leve y chispas de campanilla; forma A B A", 85, 68),
    "game_music": ("Fiebre de gominola — sol mayor, 128 bpm. Marimba con toque de onda cuadrada, arpegios saltarines, bajo pulsado sincopado, kick suave, palmada y shaker; intro, A, A con glockenspiel, B, puente y B final", 75, 128),
    "game_music_2": ("Turno de noche — re menor, 138 bpm. Marimba y cuadrada suave sobre bajo en octavas y kick sincopado; algo más tenso", 70, 138),
    "game_music_3": ("Caramelo exprés — si bemol mayor, 118 bpm. Acordes de séptima funky, marimba juguetona, piano eléctrico arpegiado y bloque de madera", 81, 118),
    "bonus_music": ("¡Meta alcanzada! — do mayor, 150 bpm. Festiva: arpegios rápidos, marimba y glockenspiel, kick a negras", 58, 150),
    "market_music": ("Tienda de dulces — fa mayor, 104 bpm. Ligera y juguetona: marimba, bajo saltarín, bloque de madera y brisa de shaker", 55, 104),
}

# Ventana de brillo esperada (centroide espectral, Hz) para los efectos en los que las tomas generadas
# pueden salir con una identidad equivocada (retumbo en lugar de aire, tintineo en lugar de golpe seco…).
CENTROID = {
    "stroke": (1200, 6000),
    "hard_candy_hit": (600, 3500),
    "hard_candy_break": (1500, 6000),
    "gummy_hit": (400, 3500),
    "countdown_tick": (700, 5000),
    "pause_in": (80, 900),
}
