extends RefCounted
## Registro único de archivos finales. Ver assets/audio/AUDIO_MAP.md.
## SFX WAV PCM; música OGG Vorbis. Archivos idénticos compartidos por evento.
## warning_short, countdown_tick, day_start y combo son síntesis propia
## (tools/asset_pipeline/synthesize_audio.py).

const ROOT: String = "res://assets/audio/"
const SOUNDS: Dictionary = {
	"stroke": ["gameplay", -8.0],
	"gummy_hit": ["gameplay", -6.0],
	"critical_hit": ["gameplay", -3.0],
	"gummy_break": ["gameplay", -6.0],
	"hard_candy_hit": ["gameplay", -4.0],
	"hard_candy_break": ["gameplay", -4.0],
	"gold_spawn": ["gameplay", -5.0],
	"warning": ["gameplay", -8.0],
	"tool_equip": ["gameplay", -6.0],
	"countdown_tick": ["gameplay", -7.0],
	"day_start": ["gameplay", -8.0],
	"combo": ["gameplay", -6.0],
	"coin_reward": ["rewards", -7.0],
	"bonus_start": ["rewards", -4.0],
	"jackpot": ["rewards", -2.0],
	"streak_milestone": ["rewards", -5.0],
	"day_complete": ["rewards", -3.0],
	"run_success": ["rewards", -3.0],
	"run_failure": ["rewards", -2.0],
	"achievement": ["rewards", -3.0],
	"purchase": ["ui", -6.0],
	"unlock": ["ui", -5.0],
	"button_press": ["ui", -8.0],
	"modal_open": ["ui", -8.0],
	"modal_close": ["ui", -8.0],
	"action_success": ["ui", -6.0],
	"card_flip": ["cards", -8.0],
	"card_select": ["cards", -4.0],
	"prestige_purchase": ["prestige", -4.0],
	"prestige_earned": ["prestige", -6.0],
	"menu_music": ["music", 0.0],
	"game_music": ["music", 0.0],
}
const ALIASES: Dictionary = {
	"gummy_reveal": "gummy_break", "fragments": "gummy_break",
	"gold_reward": "jackpot", "hard_candy_protected": "hard_candy_hit",
	"streak_break": "hard_candy_hit", "low_energy": "warning", "time_warning": "warning",
	"recipe_unlock": "unlock", "tool_unlock": "unlock",
	"navigation": "button_press", "tab_change": "button_press",
	"pause": "button_press", "resume": "button_press", "confirm": "button_press",
	"cancel": "button_press", "settings_feedback": "button_press",
	"save_success": "action_success", "reset_success": "action_success",
	"run_quit": "modal_open", "credits": "day_complete",
}

# Eventos distintos conservan su volumen; el archivo idéntico se comparte.
const SHARED_FILES: Dictionary = {
	"button_press": "gameplay/gummy_hit.wav",
	"unlock": "rewards/achievement.wav",
	# El warning.wav original dura 10 s y se acumulaba al repetirse.
	"warning": "gameplay/warning_short.wav",
}

# Varios archivos empiezan con silencio: arrancar junto al ataque audible
# para que la respuesta llegue en el mismo instante que la imagen.
const PLAYBACK_OFFSETS: Dictionary = {
	"stroke": 0.37, "critical_hit": 0.25, "jackpot": 0.25, "day_complete": 0.22,
	"card_flip": 0.18, "card_select": 0.2,
}

# Eventos repetitivos: pequeña variación de tono para evitar el efecto metralleta.
const PITCH_VARIATION: Dictionary = {
	"gummy_hit": 0.08, "gummy_break": 0.07, "coin_reward": 0.04,
	"hard_candy_hit": 0.05, "button_press": 0.03,
}
# Jingles ante los que la música se aparta un momento (segundos).
const DUCKING: Dictionary = {
	"day_complete": 2.0, "run_success": 3.0, "run_failure": 1.4, "jackpot": 0.9,
	"achievement": 0.8, "bonus_start": 1.2,
}

static func canonical_id(event_id: String) -> String:
	return str(ALIASES.get(event_id, event_id))

static func path_for(event_id: String) -> String:
	var id := canonical_id(event_id)
	if not SOUNDS.has(id):
		return ""
	if SHARED_FILES.has(id):
		return ROOT + str(SHARED_FILES[id])
	return ROOT + str(SOUNDS[id][0]) + "/" + id + (".ogg" if SOUNDS[id][0] == "music" else ".wav")
