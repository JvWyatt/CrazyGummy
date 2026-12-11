extends Node
## Audio por archivos finales; los eventos sin archivo quedan en silencio.
## Mantiene el autoload, buses, pool y API usados por las escenas actuales.

const CATALOG: Script = preload("res://src/audio/audio_catalog.gd")
const UI_BINDINGS: Script = preload("res://src/audio/audio_feedback_bindings.gd")
const POOL_SIZE: int = 8
const MUSIC_DB: float = -6.0
const MUSIC_DUCK_DB: float = -14.0
const MUSIC_FADE_FROM_DB: float = -30.0

var is_sound_enabled: bool = true
var player_pool: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var _stream_cache: Dictionary = {}
var _current_context: String = ""
var _reward_after_break: Dictionary = {}
var _music_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_master_limiter()
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	# La música base suena al 50% del volumen (-6 dB ≈ lineal 0.5).
	music_player.volume_db = MUSIC_DB
	add_child(music_player)
	for index in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		player_pool.append(player)
		player.finished.connect(_on_sfx_finished.bind(player))
	add_child(UI_BINDINGS.new())
	_connect_game_events.call_deferred()
	# Precargar los cues inmediatos antes de que llegue el primer gesto.
	for id: String in ["stroke", "gummy_hit", "critical_hit", "gummy_break", "coin_reward", "jackpot"]:
		stream_for(id)
	play_menu_music()

func _connect_game_events() -> void:
	GameManager.order_goal_reached.connect(func(_bonus: float): play_event("bonus_start"))
	GameManager.streak_milestone.connect(func(_milestone: int): play_event("streak_milestone"))
	# La ruptura de racha comparte el impacto de caramelo, ya emitido por SwipeController.

# Red de seguridad: ocho voces + música pueden superar 0 dBFS en un trazo múltiple.
func _ensure_master_limiter() -> void:
	for index in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func _get_available_player() -> AudioStreamPlayer:
	for player in player_pool:
		if not player.playing:
			return player
	# Evitar cortar una rotura que todavía debe dar paso a su recompensa.
	for player in player_pool:
		if not _reward_after_break.has(player):
			return player
	return player_pool[0]

func stream_for(event_id: String) -> AudioStream:
	var id: String = CATALOG.canonical_id(event_id)
	if not _stream_cache.has(id):
		var path: String = CATALOG.path_for(id)
		var stream: AudioStream = null
		if not path.is_empty() and ResourceLoader.exists(path, "AudioStream"):
			stream = load(path) as AudioStream
		# También cachea ausencias para no consultar disco en cada golpe.
		_stream_cache[id] = stream
	return _stream_cache[id] as AudioStream

func play_event(event_id: String, pitch: float = 1.0) -> void:
	_play_sfx(event_id, pitch)

func _play_sfx(event_id: String, pitch: float = 1.0) -> AudioStreamPlayer:
	if not is_sound_enabled or player_pool.is_empty():
		return null
	var id: String = CATALOG.canonical_id(event_id)
	if not CATALOG.SOUNDS.has(id) or CATALOG.SOUNDS[id][0] == "music":
		return null
	var stream := stream_for(id)
	if stream == null:
		return null
	if id in ["gummy_hit", "critical_hit", "hard_candy_hit", "hard_candy_break"]:
		_stop_stroke()
	var player := _get_available_player()
	# Si el pool se satura, la voz reutilizada no conserva una recompensa antigua.
	_reward_after_break.erase(player)
	player.stream = stream
	player.set_meta("sound_event", id)
	player.volume_db = float(CATALOG.SOUNDS[id][1])
	var variation: float = float(CATALOG.PITCH_VARIATION.get(id, 0.0))
	player.pitch_scale = pitch * randf_range(1.0 - variation, 1.0 + variation)
	player.play(float(CATALOG.PLAYBACK_OFFSETS.get(id, 0.0)))
	if CATALOG.DUCKING.has(id):
		_duck_music(float(CATALOG.DUCKING[id]))
	return player

func _stop_stroke() -> void:
	for player in player_pool:
		if player.playing and player.get_meta("sound_event", "") == "stroke":
			player.stop()

func play_break_reward(reward_event: String) -> void:
	if not is_sound_enabled:
		return
	var player := _play_sfx("gummy_break")
	if player == null:
		# La ausencia del archivo de rotura no debe silenciar la recompensa.
		play_event(reward_event)
	elif stream_for(reward_event) != null:
		_reward_after_break[player] = CATALOG.canonical_id(reward_event)

func _on_sfx_finished(player: AudioStreamPlayer) -> void:
	var reward_event: String = str(_reward_after_break.get(player, ""))
	_reward_after_break.erase(player)
	if not reward_event.is_empty():
		play_event(reward_event)

func play_menu_music() -> void:
	_play_context("menu_music")

func play_game_music() -> void:
	_play_context("game_music")

func _play_context(context: String) -> void:
	if music_player == null or (_current_context == context and music_player.playing):
		return
	_current_context = context
	music_player.stop()
	music_player.stream = stream_for(context)
	if music_player.stream != null:
		music_player.volume_db = MUSIC_FADE_FROM_DB
		music_player.play()
		_tween_music().tween_property(music_player, "volume_db", MUSIC_DB, 0.9)

# La música baja bajo los jingles. Actúa sobre el reproductor, nunca sobre el
# bus, para no pisar el volumen elegido por el jugador.
func _duck_music(seconds: float) -> void:
	if music_player == null or not music_player.playing:
		return
	var tween := _tween_music()
	tween.tween_property(music_player, "volume_db", MUSIC_DUCK_DB, 0.12)
	tween.tween_interval(seconds)
	tween.tween_property(music_player, "volume_db", MUSIC_DB, 0.6)

func _tween_music() -> Tween:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_ignore_time_scale(true)
	return _music_tween

# API existente: todas las rutas se resuelven exclusivamente en AudioCatalog.
func play_stroke() -> void:
	play_event("stroke")

func play_hit() -> void:
	play_event("gummy_hit")

func play_thud() -> void:
	play_event("hard_candy_hit")

func play_coin() -> void:
	play_event("coin_reward")

func play_jackpot() -> void:
	play_event("jackpot")

func play_crit() -> void:
	play_event("critical_hit")

func play_click() -> void:
	play_event("button_press")

func play_victory() -> void:
	play_event("day_complete")

func play_game_over() -> void:
	play_event("run_failure")

func play_achievement() -> void:
	play_event("achievement")
