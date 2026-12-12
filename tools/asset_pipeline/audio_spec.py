"""Especificación del audio "cozy ASMR" de Crazy Gummy (v0.5).

Dirección: cercano, suave y cálido. Materiales: gelatina de silicona, malvavisco,
madera, cerámica, fieltro, caja de música, celesta y arpa. Nada de whooshes, silbatos,
vidrio agudo ni clics digitales. Cada toma se genera con ElevenLabs
(eleven_text_to_sound_v3, prompt_influence 0.5) y process_audio.py la limpia.

GEN: clave -> (prompt, duración s, tomas a generar). Los prompts son los realmente enviados.
FINAL: id de evento -> receta de mezcla. Cada receta indica:
  take:     claves de GEN de las que salen las variantes (la mejor toma según el análisis).
  variants: nº de archivos finales (<id>.wav, <id>_2.wav ...).
  rms:      nivel RMS objetivo (dBFS) del archivo final; peak: techo.
  lp:       paso bajo (Hz) que quita el brillo residual (calidez).
  max_len:  duración máxima final (s).
  layers:   (clave GEN, retardo s, ganancia dB) para mezclar capas (jackpot y premio mayor).
Los eventos 'keep' conservan el audio de la versión anterior (solo se reajusta nivel y se aplica el paso bajo).
"""

GEN = {
    # --- Gameplay --------------------------------------------------------------------
    "stroke": ("Fingertip sliding slowly over soft glossy silicone jelly, gentle smooth rubbing, no squeak, close-mic ASMR", 0.6, 3),
    "gummy_hit": ("Finger pressing into thick soft jelly, low rounded squishy thud, wet silicone, close-mic ASMR", 0.5, 4),
    "critical_squish": ("Jelly cube pressed firmly and released, deep creamy squish with a soft wet pop, close-mic ASMR", 0.7, 3),
    "critical_ting": ("Single soft celesta note, warm round tone, short gentle sparkle", 0.9, 2),
    "gummy_break": ("Soft jelly gummy cube splitting open with a creamy wet squelch and a sticky release, close-mic ASMR", 0.8, 4),
    "hard_candy_hit": ("Small hard candy tapped on a wooden table, soft dull tock", 0.4, 3),
    "hard_candy_break": ("Hard rock candy cracking with a soft muffled crunch, like biting a sugar crystal, close-mic ASMR", 0.8, 3),
    "gold_spawn": ("Soft music box, three gentle rising twinkling notes, warm, magical", 1.3, 3),
    "block_launch": ("Soft muffled marshmallow fwump, a jelly cube gently tossed upward, low and rounded, no whoosh, no air", 0.4, 4),
    "sugar_fall": ("Small sugar cube dropped onto a wooden table, short compact soft tock with a faint crystalline crunch and one tiny bounce", 0.7, 5),
    "obstacle_launch": ("Hard candy thrown, low muffled thump, short, no whoosh", 0.5, 2),
    "streak_break": ("Soft jelly deflating, gentle downward squish sigh, small", 0.8, 2),
    "chain_pop": ("Three tiny soft bubble pops in a row, wet and gentle, close-mic", 0.6, 3),
    "tool_equip": ("Wooden handle sliding into a soft felt pouch, gentle rustle and soft thump", 0.6, 2),
    "countdown_tick": ("Single soft wooden tap, warm marimba-like tick", 0.3, 3),
    # --- Recompensas -----------------------------------------------------------------
    "coin_reward": ("A small wooden bead dropping into a ceramic bowl, soft warm clink, gentle", 0.7, 4),
    "jackpot_chime": ("Gentle harp glissando rising, followed by soft glockenspiel chimes, warm shimmering tail, cozy", 2.8, 3),
    "jackpot_coins": ("Coins pouring gently into a ceramic bowl, soft warm clinks", 2.0, 2),
    "grand_harp": ("Long warm harp glissando rising through two octaves, magical, gentle", 3.5, 2),
    "grand_bells": ("Soft celesta and glockenspiel melody, four ascending notes, finishing on a warm held chord with gentle shimmer", 4.0, 3),
    "grand_swell": ("Warm soft pad swell rising and fading, gentle and cozy, no percussion", 4.5, 2),
    "grand_sparkle": ("Soft shower of fine sparkling chimes, gentle glitter dust, warm", 3.0, 2),
    "streak_milestone": ("Two soft rising celesta notes with a warm gentle shimmer", 1.2, 3),
    "run_success": ("Warm cozy music box and marimba, short happy melody, gentle celebration, no brass", 4.0, 3),
    "run_failure": ("Soft gentle descending three notes on a kalimba, calm and comforting", 2.0, 3),
    # --- Interfaz --------------------------------------------------------------------
    "button_press": ("Soft rounded tap on a squishy marshmallow, gentle muffled pop, very short, ASMR", 0.3, 5),
    "button_back": ("Lower softer pillow tap, gentle muffled thump, very short", 0.3, 3),
    "tab_change": ("Soft wooden tap with a tiny round click, gentle, short", 0.3, 3),
    "modal_open": ("Soft cloth and paper rustle with a gentle pillow thump, a small panel opening", 0.6, 3),
    "modal_close": ("Soft cloth rustle closing with a gentle low thump, small", 0.5, 3),
    "purchase": ("Small coins dropped into a ceramic jar followed by a soft warm chime", 1.0, 3),
    "unlock": ("Gentle music box two note rising twinkle, soft and warm", 1.2, 3),
    "offer_reserve": ("Small sticker pressed onto paper, soft tap and gentle peel", 0.4, 3),
    "special_order": ("Gentle shop door bell, soft two-tone ding-dong, warm", 1.5, 3),
    "trail_select": ("Quiet soft fizzy sparkle, gentle fine bubbles, short, warm", 0.7, 3),
    # --- Cartas y prestigio ------------------------------------------------------------
    "card_select": ("A playing card placed down softly on green felt with a tiny soft chime", 0.8, 3),
    "card_deal": ("Playing cards softly sliding across felt", 0.9, 3),
    "reroll": ("Deck of cards shuffled slowly and softly on felt", 1.0, 3),
    "prestige_purchase": ("Soft deep warm bell, one gentle strike with a calm long shimmer", 1.2, 3),
}

# Eventos que se conservan de la versión anterior (medidos cálidos): solo reajuste de nivel.
KEEP = {
    # id: (rms objetivo dBFS, paso bajo Hz, duración máx s)
    "warning": (-27.0, 5000, 0.7), "low_energy": (-27.0, 5000, 1.0), "combo": (-24.0, 6000, 0.9),
    "day_start": (-24.0, 6000, 1.8), "pause_in": (-27.0, 5000, 0.7), "resume_out": (-27.0, 5000, 0.6),
    "card_flip": (-27.0, 6000, 0.3), "family_complete": (-24.0, 6000, 1.5), "action_success": (-26.0, 6000, 0.9),
    "bonus_start": (-23.0, 6000, 1.3), "day_complete": (-23.0, 6000, 2.0), "achievement": (-24.0, 6000, 1.9),
    "prestige_earned": (-23.0, 6000, 1.8),
}

# id final: (carpeta, claves GEN de origen, variantes, rms dBFS, paso bajo Hz, duración máx s)
FINAL = {
    "stroke": ("gameplay", ["stroke"], 2, -33.0, 7000, 0.45),
    "gummy_hit": ("gameplay", ["gummy_hit"], 3, -27.0, 4500, 0.4),
    "gummy_break": ("gameplay", ["gummy_break"], 3, -25.0, 4000, 0.7),
    "hard_candy_hit": ("gameplay", ["hard_candy_hit"], 2, -28.0, 6500, 0.35),
    "hard_candy_break": ("gameplay", ["hard_candy_break"], 2, -26.0, 4500, 0.7),
    "gold_spawn": ("gameplay", ["gold_spawn"], 2, -26.0, 6000, 1.3),
    "block_launch": ("gameplay", ["block_launch"], 3, -31.0, 5000, 0.3),
    "block_miss": ("gameplay", ["sugar_fall"], 3, -28.0, 5500, 0.6),
    "obstacle_launch": ("gameplay", ["obstacle_launch"], 1, -28.0, 4500, 0.45),
    "streak_break": ("gameplay", ["streak_break"], 1, -27.0, 5000, 0.8),
    "chain_pop": ("gameplay", ["chain_pop"], 1, -28.0, 6500, 0.55),
    "tool_equip": ("gameplay", ["tool_equip"], 1, -28.0, 4200, 0.55),
    "countdown_tick": ("gameplay", ["countdown_tick"], 1, -28.0, 5500, 0.25),
    "coin_reward": ("rewards", ["coin_reward"], 3, -27.0, 6500, 0.6),
    "streak_milestone": ("rewards", ["streak_milestone"], 1, -25.0, 6500, 1.2),
    "run_success": ("rewards", ["run_success"], 1, -24.0, 6500, 4.0),
    "run_failure": ("rewards", ["run_failure"], 1, -26.0, 5500, 2.0),
    "button_press": ("ui", ["button_press"], 3, -29.0, 6000, 0.2),
    "button_back": ("ui", ["button_back"], 1, -29.0, 5000, 0.2),
    "tab_change": ("ui", ["tab_change"], 1, -30.0, 6000, 0.2),
    "modal_open": ("ui", ["modal_open"], 1, -28.0, 5500, 0.5),
    "modal_close": ("ui", ["modal_close"], 1, -29.0, 5500, 0.45),
    "purchase": ("ui", ["purchase"], 1, -25.0, 4500, 1.0),
    "unlock": ("ui", ["unlock"], 1, -25.0, 6500, 1.2),
    "offer_reserve": ("ui", ["offer_reserve"], 1, -29.0, 4000, 0.35),
    "special_order": ("ui", ["special_order"], 1, -26.0, 6000, 1.5),
    "trail_select": ("ui", ["trail_select"], 1, -30.0, 3000, 0.6),
    "card_select": ("cards", ["card_select"], 1, -27.0, 6500, 0.8),
    "card_deal": ("cards", ["card_deal"], 1, -28.0, 5000, 0.9),
    "reroll": ("cards", ["reroll"], 1, -28.0, 6000, 1.0),
    "prestige_purchase": ("prestige", ["prestige_purchase"], 1, -28.0, 5000, 2.2),
}

# Mezclas por capas: id -> (carpeta, rms dBFS, paso bajo, [(clave GEN, retardo s, ganancia dB), ...], duración máx s, variantes)
LAYERED = {
    # Golpe crítico: apretón cremoso de gelatina + un "ting" de celesta muy suave por encima. 2 variantes (tomas distintas del apretón).
    "critical_hit": ("gameplay", -25.0, 6000, [("critical_squish", 0.0, 0.0), ("critical_ting", 0.04, -11.0)], 0.7, 2),
    # Jackpot: arpa ascendente + carillón suave y un chorro de monedas. ~3 s.
    "jackpot": ("rewards", -22.0, 7500, [("jackpot_chime", 0.0, 0.0), ("jackpot_coins", 0.25, -6.0)], 3.2, 1),
    # Premio mayor (gomita dorada): arpa larga + melodía de celesta + oleada cálida + polvo de destellos. ~5 s.
    "jackpot_grand": ("rewards", -20.0, 8000, [("grand_swell", 0.0, -4.0), ("grand_harp", 0.0, 0.0), ("grand_bells", 1.2, 0.0),
                                                ("grand_sparkle", 1.6, -8.0), ("jackpot_coins", 2.2, -7.0)], 5.6, 1),
}

# Cambio de velocidad (0.5 = una octava más grave y el doble de larga) aplicado a la toma antes de procesarla.
SLOW = {"prestige_purchase": 0.5}
