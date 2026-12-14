extends SceneTree
## Regresiones del bloque audio. Ejecutar con XDG_DATA_HOME aislado.

var checks: int = 0
var failures: int = 0
const CATALOG: Script = preload("res://src/audio/audio_catalog.gd")

func _reset_voices(sound: Node) -> void:
	for player: AudioStreamPlayer in sound.player_pool:
		player.stop()
	sound._reward_after_break.clear()
	sound._last_play_ms.clear()
	sound._last_fanfare_ms = -100000

func _count_fanfares(sound: Node) -> int:
	var count: int = 0
	for player: AudioStreamPlayer in sound.player_pool:
		if player.playing and CATALOG.FANFARE_PRIORITY.has(str(player.get_meta("sound_event", ""))):
			count += 1
	return count

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	await process_frame
	var settings: Node = root.get_node("SettingsManager")
	var sound: Node = root.get_node("SoundManager")
	_check(not settings.has_method("is_ambient_enabled") and not sound.has_method("set_ambient_enabled"), "El ambiente sonoro independiente ya no existe")
	# Misma ruta que el arranque: ConfigFile cargado -> aplicación a buses.
	settings._cfg.set_value("audio", "master", 0.2)
	settings._cfg.set_value("audio", "music", 0.4)
	settings._cfg.set_value("audio", "sfx", 0.0)
	settings._apply_audio()
	_check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.2)), "Arranque aplica Master persistido")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.4)), "Arranque aplica Music persistido")
	_check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) <= -80.0, "Arranque aplica silencio SFX persistido")
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "Cero silencia realmente el bus")
	# Segundo arranque real de SettingsManager con archivo en directorio aislado.
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", 0.3)
	cfg.set_value("audio", "music", 0.6)
	cfg.set_value("audio", "sfx", 0.25)
	_check(cfg.save("user://settings.cfg") == OK, "Fixture de ajustes escrito en user aislado")
	var cold: Node = load("res://src/services/settings_manager.gd").new()
	root.add_child(cold)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.3)), "_ready carga y aplica Master")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.6)), "_ready carga y aplica Music")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")), linear_to_db(0.25)), "_ready carga y aplica SFX")
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "Recargar valor positivo desmutea")
	_check(not cold._save_pending, "Aplicación inicial no programa escritura")
	cold.queue_free()
	settings.set_master_volume(1.0)
	settings.set_music_volume(1.0)
	settings.set_sfx_volume(1.0)
	settings._save_pending = false

	# Reproducir, elegir variante y modular pitch no avanzan RNG global.
	_reset_voices(sound)
	seed(24680)
	var expected: int = randi()
	seed(24680)
	for index in 20:
		sound._pick_variant("gummy_hit")
		sound._last_play_ms.clear()
		sound._play_sfx("button_press")
	_check(randi() == expected, "Variantes y pitch no consumen RNG de gameplay")
	var previous: AudioStream = null
	for index in 15:
		var selected: AudioStream = sound._pick_variant("gummy_hit")
		_check(selected != previous, "Variante sin repetición inmediata")
		previous = selected

	# Aliases y archivos: ningún ID se retira y todos siguen cargando.
	for id: String in CATALOG.SOUNDS:
		_check(sound.stream_for(id) != null, "Archivo presente: " + id)
	for alias: String in CATALOG.ALIASES:
		_check(sound.stream_for(alias) == sound.stream_for(CATALOG.canonical_id(alias)), "Alias conservado: " + alias)

	# Saturación: una fanfarria no se roba para reproducir interfaz.
	_reset_voices(sound)
	var jingle: AudioStreamPlayer = sound._play_sfx("jackpot_grand")
	_check(jingle != null, "Premio mayor obtiene voz")
	for player: AudioStreamPlayer in sound.player_pool:
		if player != jingle:
			player.stream = sound.stream_for("gummy_hit")
			player.set_meta("sound_event", "gummy_hit")
			player.play()
	_check(sound._play_sfx("button_press") == null, "Click se descarta si solo hay voces superiores")
	_check(jingle.playing and jingle.get_meta("sound_event") == "jackpot_grand", "Premio mayor no se interrumpe")
	_check(sound._play_sfx("achievement") == null, "Logro no tapa premio mayor")
	_check(sound._play_sfx("jackpot_grand") == null, "Repetición no reinicia premio mayor")
	var terminal: AudioStreamPlayer = sound._play_sfx("run_failure")
	_check(terminal == jingle and terminal.get_meta("sound_event") == "run_failure", "Derrota reemplaza premio menor aun con pool lleno")
	_check(_count_fanfares(sound) == 1, "Máximo una fanfarria tras preempción")
	_check(sound._play_sfx("run_success") == null, "Fanfarria del mismo rango no reinicia otra")

	# La fanfarria puede robar un click cuando el pool está lleno.
	_reset_voices(sound)
	for player: AudioStreamPlayer in sound.player_pool:
		player.stream = sound.stream_for("button_press")
		player.set_meta("sound_event", "button_press")
		player.play()
	_check(sound._play_sfx("day_complete") != null, "Fin de día desplaza interfaz saturada")
	_check(sound._play_sfx("achievement") == null, "Fin de día absorbe una fanfarria inferior (logro)")
	_check(_count_fanfares(sound) == 1, "Una fanfarria en cierre diario")

	# Separación global entre fanfarrias y cooldown por identidad canónica.
	_reset_voices(sound)
	var first: AudioStreamPlayer = sound._play_sfx("achievement")
	first.stop()
	_check(sound._play_sfx("prestige_purchase") == null, "Separación mínima global incluso tras parar una voz")
	sound._last_fanfare_ms = -100000
	_check(sound._play_sfx("achievement") == null, "Cooldown de evento sobrevive a interrupción")
	sound._last_play_ms["achievement"] = -100000
	_check(sound._play_sfx("achievement") != null, "Evento vuelve a estar disponible tras cooldown")
	_reset_voices(sound)
	first = sound._play_sfx("achievement")
	first.stop()
	_check(sound._play_sfx("run_failure") != null, "Separación global no oculta resultados definitivos")
	_reset_voices(sound)
	_check(sound._play_sfx("day_complete") != null, "Fin de día disponible tras reinicio de fixture")
	_check(sound._play_sfx("credits") == null, "Alias de créditos comparte cooldown con fin de día")

	# Jackpots: nunca se descartan por el intervalo de fanfarrias y prevalecen sobre la moneda normal.
	_reset_voices(sound)
	_check(sound._play_sfx("coin_reward") != null, "Moneda normal obtiene voz")
	_check(sound._play_sfx("jackpot") != null, "Jackpot suena aunque haya una moneda sonando")
	sound._last_play_ms["jackpot"] = Time.get_ticks_msec() - 400
	_check(sound._play_sfx("jackpot") != null, "Un segundo jackpot puede encadenarse sin esperar a que acabe el primero")
	_reset_voices(sound)
	sound._last_fanfare_ms = Time.get_ticks_msec()
	_check(sound._play_sfx("jackpot") != null, "El jackpot no depende del intervalo mínimo entre fanfarrias")
	_check(sound._play_sfx("jackpot_grand") != null, "El premio mayor sustituye al jackpot normal")
	_check(sound._play_sfx("jackpot") == null, "Un jackpot normal no tapa al premio mayor")

	# Prueba de estrés: ráfagas de eventos nunca superan el pool ni dejan más de una fanfarria.
	_reset_voices(sound)
	for index in 400:
		sound._last_play_ms.erase("gummy_hit")
		for id: String in ["gummy_hit", "gummy_break", "coin_reward", "chain_pop", "button_press", "jackpot", "achievement"]:
			sound._play_sfx(id)
	var busy: int = 0
	for player: AudioStreamPlayer in sound.player_pool:
		busy += 1 if player.playing else 0
	_check(busy <= sound.POOL_SIZE and _count_fanfares(sound) <= 1, "Estrés: pool acotado y una sola fanfarria (%d voces)" % busy)

	# Límites de ráfaga sin depender del reloj/driver de audio.
	_reset_voices(sound)
	for index in CATALOG.MAX_EVENT_VOICES:
		sound._last_play_ms.clear()
		_check(sound._play_sfx("coin_reward") != null, "Voz de recompensa admitida dentro del cupo")
	sound._last_play_ms.clear()
	_check(sound._play_sfx("coin_reward") == null, "Cupo por evento limita monedas simultáneas")
	_reset_voices(sound)
	_check(sound._play_sfx("coin_reward") != null and sound._play_sfx("coin_reward") == null, "Cooldown de monedas agrupa ráfagas")
	_reset_voices(sound)
	sound.play_break_reward("coin_reward")
	_check(sound._reward_after_break.size() == 1, "Rotura conserva recompensa diferida")
	var breaking: AudioStreamPlayer = sound._reward_after_break.keys()[0]
	breaking.stop()
	sound._on_sfx_finished(breaking)
	_check(sound._reward_after_break.is_empty(), "Recompensa diferida se consume una sola vez")
	_check(breaking.playing and breaking.get_meta("sound_event") == "coin_reward", "Recompensa suena al terminar rotura")

	# Migración: la preferencia guardada de ambiente sonoro se descarta al cargar los ajustes.
	var legacy := ConfigFile.new()
	legacy.set_value("audio", "ambient_enabled", true)
	legacy.set_value("audio", "music", 0.5)
	legacy.save("user://settings.cfg")
	var migrated: Node = load("res://src/services/settings_manager.gd").new()
	root.add_child(migrated)
	_check(not migrated._cfg.has_section_key("audio", "ambient_enabled") and is_equal_approx(migrated.get_music_volume(), 0.5), "Se descarta ambient_enabled y se conservan los demás ajustes")
	migrated.queue_free()
	sound.stop_music()
	settings._save_pending = false
	_reset_voices(sound)
	sound.play_game_music()
	settings.set_music_volume(0.4)
	sound._duck_music(0.01)
	await create_timer(1.5).timeout
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.4)), "Crossfade y ducking conservan slider del jugador")
	_check(absf(sound.music_player.volume_db - sound.MUSIC_DB) < 0.1, "Música recupera nivel tras ducking")
	_check(sound._play_sfx("button_press", NAN) == null, "Pitch no finito no llega al mezclador")
	sound.stop_music()
	settings._save_pending = false
	await process_frame
	print("Audio integral: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
