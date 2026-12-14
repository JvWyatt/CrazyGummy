extends Node
## Audio por archivos finales (ver assets/audio/AUDIO_MAP.md y AudioCatalog).
## Efectos: pool de voces con variantes aleatorias y separación mínima entre
## repeticiones. Música: cuatro contextos (menú, partida, bonus, mercado) con
## fundido cruzado entre dos reproductores.
## Ducking: la música se aparta bajo los jingles. Pausa: filtro paso bajo.
## Una sola fanfarria a la vez, protegida frente a clicks y ráfagas.

const CATALOG: Script = preload("res://src/audio/audio_catalog.gd")
const UI_BINDINGS: Script = preload("res://src/audio/audio_feedback_bindings.gd")
const POOL_SIZE: int = 12
const MUSIC_DB: float = -8.0
const MUSIC_DUCK_DB: float = -15.0
const MUSIC_FADE_FROM_DB: float = -40.0
const MUSIC_FADE_SECONDS: float = 1.1
const PAUSE_CUTOFF_HZ: float = 900.0
const OPEN_CUTOFF_HZ: float = 20500.0

var is_sound_enabled: bool = true
var _audio_rng := RandomNumberGenerator.new()
var _last_fanfare_ms: int = -100000
var player_pool: Array[AudioStreamPlayer] = []
## Reproductor de música activo (el que suena ahora o sonó último).
var music_player: AudioStreamPlayer
var _music_players: Array[AudioStreamPlayer] = []
var _stream_cache: Dictionary = {}   # id -> primer stream (o null si falta)
var _variants: Dictionary = {}       # id -> Array[AudioStream]
var _last_variant: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _current_context: String = ""
var _reward_after_break: Dictionary = {}
var _fade_tween: Tween
var _duck_tween: Tween
var _filter_tween: Tween
var _duck_db: float = 0.0
var _music_filter: AudioEffectLowPassFilter

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_audio_rng.randomize()
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_master_limiter()
	_ensure_music_filter()
	for index in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = MUSIC_FADE_FROM_DB
		player.set_meta("fade_db", MUSIC_FADE_FROM_DB)
		add_child(player)
		_music_players.append(player)
	music_player = _music_players[0]
	for index in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		player_pool.append(player)
		player.finished.connect(_on_sfx_finished.bind(player))
	add_child(UI_BINDINGS.new())
	_connect_game_events.call_deferred()
	# Precargar los cues inmediatos antes de que llegue el primer gesto.
	for id: String in ["stroke", "gummy_hit", "critical_hit", "gummy_break", "coin_reward", "jackpot", "button_press"]:
		stream_for(id)
	play_menu_music()

func _connect_game_events() -> void:
	GameManager.order_goal_reached.connect(func(_bonus: float):
		play_event("bonus_start")
		play_bonus_music())
	GameManager.streak_milestone.connect(func(_milestone: int): play_event("streak_milestone"))
	GameManager.streak_broken.connect(func(): play_event("streak_break"))
	# Cada día vuelve la música de partida (tras el bonus o el mercado).
	GameManager.day_started.connect(func(day: int): play_game_music(day))

# Red de seguridad: doce voces + música pueden superar 0 dBFS en un trazo múltiple.
func _ensure_master_limiter() -> void:
	for index in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)

# Filtro paso bajo siempre activo en el bus de música: abierto (20,5 kHz) no se
# nota; la pausa lo cierra para que el juego "suene detrás de una pared".
func _ensure_music_filter() -> void:
	var bus := AudioServer.get_bus_index("Music")
	for index in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, index) is AudioEffectLowPassFilter:
			_music_filter = AudioServer.get_bus_effect(bus, index)
			return
	_music_filter = AudioEffectLowPassFilter.new()
	_music_filter.cutoff_hz = OPEN_CUTOFF_HZ
	AudioServer.add_bus_effect(bus, _music_filter)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func _get_available_player(event_id: String = "button_press") -> AudioStreamPlayer:
	for player in player_pool:
		if not player.playing:
			return player
	var candidate: AudioStreamPlayer = null
	var priority: int = CATALOG.priority_for(event_id)
	# Robar solo voces de rango inferior; nunca una fanfarria para un click.
	for player in player_pool:
		var active_id: String = str(player.get_meta("sound_event", ""))
		if CATALOG.priority_for(active_id) >= priority:
			continue
		if _reward_after_break.has(player) and not CATALOG.FANFARE_PRIORITY.has(event_id):
			continue
		if candidate == null or CATALOG.priority_for(active_id) < CATALOG.priority_for(str(candidate.get_meta("sound_event", ""))):
			candidate = player
	return candidate

func _active_fanfare() -> AudioStreamPlayer:
	for player in player_pool:
		if player.playing and CATALOG.FANFARE_PRIORITY.has(str(player.get_meta("sound_event", ""))):
			return player
	return null

# ---------------------------------------------------------------------------
# Streams
# ---------------------------------------------------------------------------

## Primer stream del evento (o null). Las variantes se eligen al reproducir.
func stream_for(event_id: String) -> AudioStream:
	var id: String = CATALOG.canonical_id(event_id)
	if not _stream_cache.has(id):
		var found: Array[AudioStream] = []
		if CATALOG.SOUNDS.has(id):
			for variant in range(1, CATALOG.MAX_VARIANTS + 1):
				var path: String = CATALOG.path_for(id, variant)
				if ResourceLoader.exists(path, "AudioStream"):
					var stream := load(path) as AudioStream
					if stream != null:
						if CATALOG.is_streamed(id) and stream is AudioStreamOggVorbis:
							(stream as AudioStreamOggVorbis).loop = true
						found.append(stream)
				if CATALOG.is_streamed(id):
					break
		_variants[id] = found
		# También cachea ausencias para no consultar disco en cada golpe.
		_stream_cache[id] = found[0] if not found.is_empty() else null
	return _stream_cache[id] as AudioStream

func _pick_variant(id: String) -> AudioStream:
	var first := stream_for(id)
	var options: Array = _variants.get(id, [])
	if options.size() <= 1:
		return first
	var index: int = _audio_rng.randi_range(0, options.size() - 1)
	if index == int(_last_variant.get(id, -1)):
		index = (index + 1) % options.size()
	_last_variant[id] = index
	return options[index] as AudioStream

# ---------------------------------------------------------------------------
# Efectos
# ---------------------------------------------------------------------------

func play_event(event_id: String, pitch: float = 1.0) -> void:
	_play_sfx(event_id, pitch)

func _play_sfx(event_id: String, pitch: float = 1.0) -> AudioStreamPlayer:
	if not is_sound_enabled or player_pool.is_empty() or not is_finite(pitch):
		return null
	var id: String = CATALOG.canonical_id(event_id)
	if not CATALOG.SOUNDS.has(id) or CATALOG.is_streamed(id):
		return null
	var now: int = Time.get_ticks_msec()
	var gap: float = float(CATALOG.MIN_INTERVAL.get(id, 0.0))
	var fanfare: bool = CATALOG.FANFARE_PRIORITY.has(id)
	if fanfare:
		gap = maxf(gap, float(CATALOG.FANFARE_REPEAT_OVERRIDE.get(id, CATALOG.FANFARE_REPEAT_INTERVAL)))
	if gap > 0.0 and now - int(_last_play_ms.get(id, -100000)) < int(gap * 1000.0):
		return null
	var active_fanfare: AudioStreamPlayer = _active_fanfare() if fanfare else null
	if fanfare:
		if active_fanfare != null:
			var active_id: String = str(active_fanfare.get_meta("sound_event", ""))
			# Una fanfarria igual puede reiniciarse pasado su intervalo; otra de rango igual o menor se descarta.
			if id != active_id and CATALOG.priority_for(id) <= CATALOG.priority_for(active_id):
				return null
		elif CATALOG.priority_for(id) < CATALOG.priority_for("jackpot") and now - _last_fanfare_ms < int(CATALOG.FANFARE_MIN_INTERVAL * 1000.0):
			return null
	var voices: int = 0
	for voice in player_pool:
		if voice.playing and voice.get_meta("sound_event", "") == id:
			voices += 1
	if voices >= CATALOG.MAX_EVENT_VOICES:
		return null
	var stream := _pick_variant(id)
	if stream == null:
		return null
	if id in ["gummy_hit", "critical_hit", "hard_candy_hit", "hard_candy_break"]:
		_stop_stroke()
	var player: AudioStreamPlayer = active_fanfare if active_fanfare != null else _get_available_player(id)
	if player == null:
		return null
	_last_play_ms[id] = now
	if fanfare:
		_last_fanfare_ms = now
	# Si el pool se satura, la voz reutilizada no conserva una recompensa antigua.
	_reward_after_break.erase(player)
	player.stop()
	player.stream = stream
	player.set_meta("sound_event", id)
	player.volume_db = float(CATALOG.SOUNDS[id][1])
	var variation: float = float(CATALOG.PITCH_VARIATION.get(id, 0.0))
	player.pitch_scale = clampf(pitch, 0.25, 4.0) * _audio_rng.randf_range(1.0 - variation, 1.0 + variation)
	player.play()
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

# ---------------------------------------------------------------------------
# Música
# ---------------------------------------------------------------------------

## Menús: dos temas tranquilos que se alternan cada vez que se vuelve al menú.
const MENU_TRACKS: Array[String] = ["menu_music", "menu_music_2"]
## Partida: tres temas arcade; el tema cambia cada GAME_TRACK_DAYS días (determinista por día).
const GAME_TRACKS: Array[String] = ["game_music", "game_music_2", "game_music_3"]
const GAME_TRACK_DAYS: int = 3
var _menu_visits: int = 0

func play_menu_music() -> void:
	# Ya suena un tema de menú: no reiniciar ni alternar.
	if MENU_TRACKS.has(_current_context) and music_player != null and music_player.playing:
		return
	_play_context(MENU_TRACKS[_menu_visits % MENU_TRACKS.size()])
	_menu_visits += 1

func play_game_music(day: int = 0) -> void:
	var current_day: int = maxi(1, day if day > 0 else GameManager.current_order)
	_play_context(GAME_TRACKS[((current_day - 1) / GAME_TRACK_DAYS) % GAME_TRACKS.size()])

func play_bonus_music() -> void:
	_play_context("bonus_music")

func play_market_music() -> void:
	_play_context("market_music")

## Cambia a cualquier contexto de música por id (menu_music[_2], game_music[_2|_3], bonus_music, market_music).
func play_music(context: String) -> void:
	_play_context(context)

func _play_context(context: String) -> void:
	if music_player == null or (_current_context == context and music_player.playing):
		return
	var stream := stream_for(context)
	if stream == null:
		return
	_current_context = context
	var previous: AudioStreamPlayer = music_player
	var next: AudioStreamPlayer = _music_players[1] if previous == _music_players[0] else _music_players[0]
	next.stream = stream
	_set_fade(MUSIC_FADE_FROM_DB, next)
	next.play()
	music_player = next
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	_fade_tween.tween_method(_set_fade.bind(next), MUSIC_FADE_FROM_DB, MUSIC_DB, MUSIC_FADE_SECONDS)
	if previous.playing:
		_fade_tween.tween_method(_set_fade.bind(previous), float(previous.get_meta("fade_db", MUSIC_DB)), MUSIC_FADE_FROM_DB, MUSIC_FADE_SECONDS)
		_fade_tween.chain().tween_callback(previous.stop)

func _set_fade(db: float, player: AudioStreamPlayer) -> void:
	player.set_meta("fade_db", db)
	player.volume_db = db + _duck_db

func stop_music() -> void:
	# No dejar callbacks de fundido capaces de reactivar la música tras parar.
	for tween: Tween in [_fade_tween, _duck_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_duck_db = 0.0
	for player in _music_players:
		player.stop()
	_current_context = ""

# La música baja bajo los jingles. Actúa sobre los reproductores, nunca sobre
# el bus, para no pisar el volumen elegido por el jugador.
func _duck_music(seconds: float) -> void:
	if music_player == null or not music_player.playing:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_ignore_time_scale(true)
	_duck_tween.tween_method(_apply_duck, _duck_db, MUSIC_DUCK_DB - MUSIC_DB, 0.12)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_method(_apply_duck, MUSIC_DUCK_DB - MUSIC_DB, 0.0, 0.7)

func _apply_duck(offset_db: float) -> void:
	_duck_db = offset_db
	for player in _music_players:
		player.volume_db = float(player.get_meta("fade_db", MUSIC_FADE_FROM_DB)) + _duck_db

## Pausa: la música suena apagada, como detrás de una puerta.
func set_paused_mix(paused: bool) -> void:
	if _music_filter == null:
		return
	if _filter_tween != null and _filter_tween.is_valid():
		_filter_tween.kill()
	_filter_tween = create_tween().set_ignore_time_scale(true)
	_filter_tween.tween_property(_music_filter, "cutoff_hz", PAUSE_CUTOFF_HZ if paused else OPEN_CUTOFF_HZ, 0.35)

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

func play_back() -> void:
	play_event("button_back")

func play_victory() -> void:
	play_event("day_complete")

func play_game_over() -> void:
	play_event("run_failure")

func play_achievement() -> void:
	play_event("achievement")
