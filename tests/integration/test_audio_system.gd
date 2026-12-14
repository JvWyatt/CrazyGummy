extends SceneTree
## Sistema de audio: archivos reales, variantes, bucles, mezcla, música por
## contexto, pausa y enganches con el juego. Sin ventana de audio real.

const CATALOG: Script = preload("res://src/audio/audio_catalog.gd")

var checks: int = 0
var failures: int = 0

func _streams(sound: Node, ids: Array) -> Array:
	var streams: Array = []
	for id: String in ids:
		streams.append(sound.stream_for(id))
	return streams

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _run() -> void:
	var sound: Node = root.get_node("SoundManager")
	var game: Node = root.get_node("GameManager")
	await _frames(3)

	# --- Archivos: todos presentes, con duración razonable y sin huérfanos ---
	var referenced: Dictionary = {}
	for id: String in CATALOG.SOUNDS:
		var streamed: bool = CATALOG.is_streamed(id)
		var stream: AudioStream = sound.stream_for(id)
		_check(stream != null, "Existe el audio de " + id)
		if stream == null:
			continue
		var length: float = stream.get_length()
		if streamed:
			_check(length > 40.0 and length < 120.0, "Duración de pista de %s: %.1fs" % [id, length])
			_check(stream is AudioStreamOggVorbis and (stream as AudioStreamOggVorbis).loop, "Bucle activo en " + id)
		else:
			_check(length >= 0.08 and length <= 2.0, "Efecto de %s dura como máximo 2 s: %.2fs" % [id, length])
			_check(stream is AudioStreamWAV, "Efecto WAV: " + id)
		for variant in range(1, CATALOG.MAX_VARIANTS + 1):
			var path: String = CATALOG.path_for(id, variant)
			if ResourceLoader.exists(path, "AudioStream"):
				referenced[path] = true
	var orphans: Array[String] = []
	var folders: Array[String] = ["res://assets/audio"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub in DirAccess.get_directories_at(folder):
			folders.append(folder + "/" + sub)
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".wav") or file.ends_with(".ogg"):
				if not referenced.has(folder + "/" + file):
					orphans.append(folder + "/" + file)
	_check(orphans.is_empty(), "Sin archivos de audio huérfanos: " + str(orphans))
	for alias: String in CATALOG.ALIASES:
		_check(CATALOG.SOUNDS.has(CATALOG.canonical_id(alias)), "Alias válido: " + alias)

	# --- Identidad: ningún evento comparte archivo con otro ---
	var seen: Dictionary = {}
	for id: String in CATALOG.SOUNDS:
		var path: String = CATALOG.path_for(id)
		_check(not seen.has(path), "Archivo exclusivo de " + id)
		seen[path] = id

	# --- Variantes: se alternan sin repetir seguidas ---
	var expected_variants: Dictionary = {"gummy_hit": 3, "critical_hit": 2, "gummy_break": 3, "hard_candy_hit": 2, "hard_candy_break": 2, "coin_reward": 2, "button_press": 2}
	for id: String in CATALOG.SOUNDS:
		if not CATALOG.is_streamed(id):
			_check(sound.stream_for(id) != null and sound._variants[id].size() == int(expected_variants.get(id, 1)), "Variantes de %s: %d" % [id, sound._variants[id].size()])
	for retired: String in ["gold_spawn", "block_miss", "day_start", "prestige_earned", "family_complete", "periodic_gift", "ambient_menu", "ambient_game", "block_launch", "obstacle_launch"]:
		_check(not CATALOG.SOUNDS.has(retired) and not CATALOG.ALIASES.has(retired), "Evento retirado: " + retired)
	_check(CATALOG.SOUNDS.size() == 48, "Inventario de 48 sonidos y pistas: %d" % CATALOG.SOUNDS.size())
	var run_of_repeats: int = 0
	var last: AudioStream = null
	for i in 40:
		var pick: AudioStream = sound._pick_variant("gummy_hit")
		if pick == last:
			run_of_repeats += 1
		last = pick
	_check(run_of_repeats == 0, "Las variantes no se repiten seguidas")

	# --- Mezcla: buses, limitador y volúmenes ---
	_check(AudioServer.get_bus_index("Music") > 0 and AudioServer.get_bus_index("SFX") > 0, "Buses Music y SFX")
	var has_limiter: bool = false
	for index in AudioServer.get_bus_effect_count(0):
		has_limiter = has_limiter or AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter
	_check(has_limiter, "Limitador en Master")
	_check(sound.music_player.bus == &"Music", "Música en su bus")
	for id: String in CATALOG.SOUNDS:
		var db: float = float(CATALOG.SOUNDS[id][1])
		# Los efectos cozy se normalizan bajos (picos de -8 a -15 dBFS): unos pocos eventos
		# importantes suben hasta +3 dB con margen de sobra y el limitador de Master protege el techo.
		_check(db <= 1.0 and db >= -12.0, "Volumen razonable de " + id)

	# --- Separación mínima entre repeticiones ---
	sound.is_sound_enabled = true
	sound._last_play_ms.clear()
	var first = sound._play_sfx("button_press")
	var second = sound._play_sfx("button_press")
	_check(first != null and second == null, "Evento repetitivo con separación mínima")
	_check(sound._play_sfx("jackpot") != null, "Un evento sin límite suena siempre")

	# --- Música por contexto con fundido cruzado ---
	sound.stop_music()
	sound.play_menu_music()
	await _frames(5)
	var menu_player: AudioStreamPlayer = sound.music_player
	_check(menu_player.playing and menu_player.stream in _streams(sound, sound.MENU_TRACKS), "Suena un tema de menú")
	await _wait(1.9)
	_check(menu_player.volume_db > sound.MUSIC_FADE_FROM_DB + 20.0, "El fundido de entrada sube el volumen")
	sound.play_game_music()
	await _frames(5)
	_check(sound.music_player != menu_player and sound.music_player.stream in _streams(sound, sound.GAME_TRACKS), "La partida usa el otro reproductor")
	_check(menu_player.playing, "El tema anterior sigue durante el fundido cruzado")
	await _wait(sound.MUSIC_FADE_SECONDS + 0.6)
	_check(not menu_player.playing, "Terminado el fundido, el tema anterior se detiene")
	_check(absf(sound.music_player.volume_db - sound.MUSIC_DB) < 0.5, "La música llega a su volumen base")
	# Rotación: menú alterna entre dos temas; la partida cambia cada tres días entre tres.
	_check(sound.MENU_TRACKS.size() == 2 and sound.GAME_TRACKS.size() == 3, "Hay 2 temas de menú y 3 de partida")
	for id: String in sound.MENU_TRACKS + sound.GAME_TRACKS:
		_check(sound.stream_for(id) != null, "Existe y carga el tema " + id)
	for day: int in [1, 3, 4, 6, 7, 9, 10]:
		sound.stop_music()
		sound.play_game_music(day)
		var expected: String = sound.GAME_TRACKS[((day - 1) / sound.GAME_TRACK_DAYS) % sound.GAME_TRACKS.size()]
		_check(sound.music_player.stream == sound.stream_for(expected), "Tema de partida del día %d: %s" % [day, expected])
	sound.stop_music()
	sound.play_menu_music()
	var first_menu: AudioStream = sound.music_player.stream
	sound.play_menu_music()
	_check(sound.music_player.stream == first_menu, "Pedir otra vez el menú no cambia de tema")
	sound.stop_music()
	sound.play_menu_music()
	_check(sound.music_player.stream != first_menu, "Al volver al menú se alterna el tema")
	for context: String in ["bonus_music", "market_music"]:
		sound.play_music(context)
		await _frames(3)
		_check(sound.music_player.stream == sound.stream_for(context) and sound.music_player.playing, "Contexto " + context)
	sound.play_music("market_music")
	var same: AudioStreamPlayer = sound.music_player
	sound.play_music("market_music")
	_check(sound.music_player == same, "Pedir el mismo contexto no reinicia la música")

	# --- Ducking bajo los jingles ---
	sound.play_game_music()
	await _wait(sound.MUSIC_FADE_SECONDS + 0.3)
	var base: float = sound.music_player.volume_db
	sound._play_sfx("day_complete")
	await _wait(0.4)
	_check(sound.music_player.volume_db < base - 3.0, "La música baja bajo un jingle")
	await _wait(3.2)
	_check(absf(sound.music_player.volume_db - base) < 1.0, "La música se recupera tras el jingle")

	# --- Pausa: filtro paso bajo ---
	sound.set_paused_mix(true)
	await _wait(0.5)
	_check(sound._music_filter.cutoff_hz < 2000.0, "La pausa apaga los agudos de la música")
	sound.set_paused_mix(false)
	await _wait(0.5)
	_check(sound._music_filter.cutoff_hz > 15000.0, "Al reanudar el filtro se abre")

	# --- Enganches con el juego ---
	sound._stream_cache.clear()
	sound._variants.clear()
	game.streak_broken.emit()
	_check(sound._stream_cache.has("streak_break"), "Perder la racha suena")
	game.order_goal_reached.emit(5.0)
	await _frames(3)
	_check(sound._stream_cache.has("bonus_start") and sound._current_context == "bonus_music", "Meta alcanzada: jingle y música de bonus")
	game.day_started.emit(2)
	await _frames(3)
	_check(sound._current_context == "game_music", "Un día nuevo devuelve la música de partida")

	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)
	var shop: Control = main.run_upgrade_modal
	shop.hide()
	shop.show()
	await _frames(4)
	_check(sound._current_context == "market_music", "Abrir el mercado cambia a su música")
	shop.hide()
	main.hud.show()
	var pause: Control = main.hud.pause_panel
	pause.hide()
	pause.show()
	await _frames(4)
	_check(sound._stream_cache.has("pause_in"), "Abrir la pausa suena")
	pause.hide()
	await _frames(4)
	_check(sound._stream_cache.has("resume_out"), "Cerrar la pausa suena")
	main.queue_free()
	await _frames(3)

	sound.stop_music()
	for player: AudioStreamPlayer in sound.player_pool:
		player.stop()
	print("Sistema de audio: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
