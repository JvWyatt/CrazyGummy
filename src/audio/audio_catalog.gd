extends RefCounted
## Registro único de sonidos. Ver assets/audio/AUDIO_MAP.md.
## SFX WAV PCM; música y ambientes OGG Vorbis. Todo el audio se generó con
## ElevenLabs (efectos: eleven_text_to_sound_v3; música: eleven_music_v2_5) y se
## procesó con tools/asset_pipeline/process_audio.py y process_music.py.
## Un evento puede tener variantes (<id>.wav, <id>_2.wav, <id>_3.wav): se
## elige una al azar sin repetir la anterior.

const ROOT: String = "res://assets/audio/"
const MAX_VARIANTS: int = 3
## id -> [carpeta, volumen_db]. Los niveles base ya están igualados por RMS en
## los archivos; estos dB solo fijan la mezcla relativa entre eventos.
const SOUNDS: Dictionary = {
	# Gameplay
	"stroke": ["gameplay", -3.0],
	"gummy_hit": ["gameplay", -4.0],
	"critical_hit": ["gameplay", -0.5],
	"gummy_break": ["gameplay", -7.0],
	"hard_candy_hit": ["gameplay", -2.0],
	"hard_candy_break": ["gameplay", 0.5],
	"gold_spawn": ["gameplay", -5.0],
	"warning": ["gameplay", -1.5],
	"tool_equip": ["gameplay", -2.0],
	"countdown_tick": ["gameplay", -4.0],
	"day_start": ["gameplay", 0.0],
	"combo": ["gameplay", -1.0],
	"block_launch": ["gameplay", -2.0],
	"block_miss": ["gameplay", -3.0],
	"obstacle_launch": ["gameplay", -2.0],
	"streak_break": ["gameplay", -5.0],
	"low_energy": ["gameplay", 0.0],
	"chain_pop": ["gameplay", -1.0],
	# Recompensas
	"coin_reward": ["rewards", -6.0],
	"bonus_start": ["rewards", -2.5],
	"jackpot": ["rewards", -1.8],
	"jackpot_grand": ["rewards", 1.6],
	"streak_milestone": ["rewards", -4.5],
	"day_complete": ["rewards", -2.5],
	"run_success": ["rewards", -6.5],
	"run_failure": ["rewards", -5.0],
	"achievement": ["rewards", -3.0],
	# Interfaz
	"purchase": ["ui", -9.0],
	"unlock": ["ui", -11.5],
	"button_press": ["ui", -3.0],
	"button_back": ["ui", -5.0],
	"tab_change": ["ui", -2.0],
	"modal_open": ["ui", -5.0],
	"modal_close": ["ui", -7.5],
	"action_success": ["ui", -2.5],
	"pause_in": ["ui", -1.5],
	"resume_out": ["ui", 0.0],
	"offer_reserve": ["ui", -3.0],
	"special_order": ["ui", -3.0],
	"trail_select": ["ui", -4.0],
	# Cartas
	"card_flip": ["cards", 0.0],
	"card_select": ["cards", -1.5],
	"card_deal": ["cards", -0.5],
	"reroll": ["cards", -2.5],
	"family_complete": ["cards", -2.0],
	# Prestigio
	"prestige_purchase": ["prestige", 1.0],
	"prestige_earned": ["prestige", -3.0],
	# Música y ambientes (los gestiona SoundManager; el volumen real son sus constantes)
	"menu_music": ["music", 0.0],
	"game_music": ["music", 0.0],
	"bonus_music": ["music", 0.0],
	"market_music": ["music", 0.0],
	"ambient_menu": ["ambient", 0.0],
	"ambient_game": ["ambient", 0.0],
}
const ALIASES: Dictionary = {
	"gummy_reveal": "gummy_break", "fragments": "gummy_break",
	"gold_reward": "jackpot", "hard_candy_protected": "hard_candy_hit",
	"time_warning": "warning",
	"recipe_unlock": "unlock", "tool_unlock": "unlock",
	"navigation": "button_press", "confirm": "button_press",
	"pause": "pause_in", "resume": "resume_out",
	"cancel": "button_back", "settings_feedback": "button_press",
	"save_success": "action_success", "reset_success": "action_success",
	"run_quit": "modal_open", "credits": "day_complete",
}

## Eventos muy repetidos: separación mínima entre dos reproducciones (s).
const MIN_INTERVAL: Dictionary = {
	"block_launch": 0.09, "block_miss": 0.25, "chain_pop": 0.07, "stroke": 0.05,
	"button_press": 0.04, "tab_change": 0.05, "countdown_tick": 0.2, "gummy_hit": 0.03, "gummy_break": 0.04,
}
## Pequeña variación de tono en eventos repetitivos (evita el efecto metralleta).
const PITCH_VARIATION: Dictionary = {
	"gummy_hit": 0.05, "gummy_break": 0.05, "coin_reward": 0.03, "hard_candy_hit": 0.04,
	"button_press": 0.02, "block_launch": 0.06, "chain_pop": 0.05, "card_flip": 0.03,
	"stroke": 0.04, "tab_change": 0.03, "block_miss": 0.05,
}
## Jingles ante los que la música se aparta un momento (segundos).
const DUCKING: Dictionary = {
	"day_complete": 2.0, "run_success": 4.0, "run_failure": 2.2, "jackpot": 2.6, "jackpot_grand": 4.6,
	"achievement": 1.2, "bonus_start": 1.2, "special_order": 1.2, "family_complete": 0.9,
	"prestige_earned": 1.5, "prestige_purchase": 1.2, "day_start": 1.0,
}
## Música -> ambiente que la acompaña.
const MUSIC_AMBIENT: Dictionary = {
	"menu_music": "ambient_menu", "market_music": "ambient_menu",
	"game_music": "ambient_game", "bonus_music": "ambient_game",
}

static func canonical_id(event_id: String) -> String:
	return str(ALIASES.get(event_id, event_id))

static func is_streamed(id: String) -> bool:
	return SOUNDS.has(id) and SOUNDS[id][0] in ["music", "ambient"]

static func path_for(event_id: String, variant: int = 1) -> String:
	var id := canonical_id(event_id)
	if not SOUNDS.has(id):
		return ""
	var folder: String = SOUNDS[id][0]
	var suffix: String = "" if variant <= 1 else "_%d" % variant
	return ROOT + folder + "/" + id + suffix + (".ogg" if is_streamed(id) else ".wav")
