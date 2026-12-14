extends RefCounted
## Registro único de sonidos. Ver assets/audio/AUDIO_MAP.md.
## SFX WAV PCM; música OGG Vorbis. Todo el audio se generó con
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
	"stroke": ["gameplay", -6.0],
	"gummy_hit": ["gameplay", -4.0],
	"critical_hit": ["gameplay", -2.0],
	"gummy_break": ["gameplay", -5.0],
	"hard_candy_hit": ["gameplay", -3.0],
	"hard_candy_break": ["gameplay", -2.0],
	"chain_pop": ["gameplay", -4.0],
	"combo": ["gameplay", -5.0],
	"streak_break": ["gameplay", -3.0],
	"low_energy": ["gameplay", -5.0],
	"warning": ["gameplay", -5.0],
	"countdown_tick": ["gameplay", -6.0],
	"tool_equip": ["gameplay", -6.0],
	# Recompensas y resultados
	"coin_reward": ["rewards", -8.0],
	"jackpot": ["rewards", -4.0],
	"jackpot_grand": ["rewards", -1.0],
	"streak_milestone": ["rewards", -6.0],
	"bonus_start": ["rewards", -5.0],
	"day_complete": ["rewards", -6.0],
	"run_success": ["rewards", -6.0],
	"run_failure": ["rewards", -5.0],
	"achievement": ["rewards", -6.0],
	# Interfaz
	"button_press": ["ui", -5.0],
	"button_back": ["ui", -6.0],
	"tab_change": ["ui", -7.0],
	"modal_open": ["ui", -7.0],
	"modal_close": ["ui", -8.0],
	"pause_in": ["ui", -5.0],
	"resume_out": ["ui", -6.0],
	"action_success": ["ui", -7.0],
	"trail_select": ["ui", -8.0],
	# Mercado
	"purchase": ["ui", -5.0],
	"unlock": ["ui", -5.0],
	"offer_reserve": ["ui", -7.0],
	"special_order": ["ui", -5.0],
	"prestige_purchase": ["prestige", -5.0],
	# Cartas
	"card_deal": ["cards", -6.0],
	"card_flip": ["cards", -6.0],
	"card_select": ["cards", -5.0],
	"reroll": ["cards", -6.0],
	"offer_reroll": ["ui", -6.0],
	# Música (la gestiona SoundManager; el volumen real son sus constantes)
	"menu_music": ["music", 0.0],
	"menu_music_2": ["music", 0.0],
	"game_music": ["music", 0.0],
	"game_music_2": ["music", 0.0],
	"game_music_3": ["music", 0.0],
	"bonus_music": ["music", 0.0],
	"market_music": ["music", 0.0],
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
	"chain_pop": 0.12, "stroke": 0.08, "button_press": 0.04, "tab_change": 0.05, "countdown_tick": 0.2,
	"gummy_hit": 0.03, "gummy_break": 0.04, "coin_reward": 0.06, "critical_hit": 0.06, "low_energy": 1.5,
	"combo": 0.5, "streak_milestone": 1.2, "streak_break": 0.4, "hard_candy_hit": 0.12,
	"card_flip": 0.12, "modal_open": 0.1, "modal_close": 0.1,
}
## Una sola fanfarria a la vez. Una superior puede reemplazar a una inferior; las de igual rango no se
## reinician. Los jackpots (y lo que está por encima) nunca se descartan por intervalo mínimo.
const FANFARE_PRIORITY: Dictionary = {
	"achievement": 100, "prestige_purchase": 120, "special_order": 120,
	"bonus_start": 140, "jackpot": 160, "jackpot_grand": 180,
	"day_complete": 220, "run_success": 300, "run_failure": 300,
}
const FANFARE_MIN_INTERVAL: float = 0.8
## Evita reinicios de una misma fanfarria; los jackpots pueden encadenarse más deprisa.
const FANFARE_REPEAT_INTERVAL: float = 3.0
const FANFARE_REPEAT_OVERRIDE: Dictionary = {"jackpot": 0.35, "jackpot_grand": 0.6}
const MAX_EVENT_VOICES: int = 3

static func priority_for(id: String) -> int:
	if FANFARE_PRIORITY.has(id):
		return int(FANFARE_PRIORITY[id])
	if id in ["streak_break", "warning", "low_energy", "hard_candy_hit", "hard_candy_break"]:
		return 50
	if id == "gummy_break":
		return 40
	if id in ["gummy_hit", "critical_hit", "coin_reward", "chain_pop", "combo"]:
		return 30
	return 10
## Pequeña variación de tono en eventos repetitivos (evita el efecto metralleta).
const PITCH_VARIATION: Dictionary = {
	"gummy_hit": 0.04, "gummy_break": 0.04, "coin_reward": 0.03, "hard_candy_hit": 0.03,
	"button_press": 0.02, "chain_pop": 0.03, "card_flip": 0.03, "stroke": 0.03, "tab_change": 0.03,
}
## Jingles ante los que la música se aparta un momento (segundos).
const DUCKING: Dictionary = {
	"day_complete": 2.0, "run_success": 3.0, "run_failure": 2.2, "jackpot": 1.0, "jackpot_grand": 1.8,
	"achievement": 1.0, "bonus_start": 1.0, "special_order": 1.0, "prestige_purchase": 0.8,
}

static func canonical_id(event_id: String) -> String:
	return str(ALIASES.get(event_id, event_id))

static func is_streamed(id: String) -> bool:
	return SOUNDS.has(id) and SOUNDS[id][0] == "music"

static func path_for(event_id: String, variant: int = 1) -> String:
	var id := canonical_id(event_id)
	if not SOUNDS.has(id):
		return ""
	var folder: String = SOUNDS[id][0]
	var suffix: String = "" if variant <= 1 else "_%d" % variant
	return ROOT + folder + "/" + id + suffix + (".ogg" if is_streamed(id) else ".wav")
