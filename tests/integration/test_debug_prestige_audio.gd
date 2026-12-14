extends SceneTree
# Ejecutar con XDG_DATA_HOME aislado. No genera ni simula audio.
# -- --capture guarda el panel abierto en /tmp/opencode.

const CATALOG: Script = preload("res://src/audio/audio_catalog.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var save: Node = root.get_node("SaveManager")
	var stats: Node = root.get_node("StatsManager")
	var sound: Node = root.get_node("SoundManager")
	var game: Node = root.get_node("GameManager")
	game.set_process(false)
	save.reset_save()
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var debug: Control = main.get_node("MainMenu/PrestigeDebugPanel")
	var input: LineEdit = debug.get_node("Content/Row/Amount")
	var button: Button = debug.get_node("Content/Row/AddButton")
	_check(debug.visible and debug.folded, "Panel temporal disponible y plegado en menú real")
	var expected: float = 0.0
	for text: String in ["+1", "+10", "+100", "+1000", "1000000000", "1e12", "2,5"]:
		input.text = text
		button.pressed.emit()
		expected = snappedf(expected + text.replace(",", ".").to_float(), 0.01)
		_check(is_equal_approx(save.get_prestige_points(), expected), "Suma real sin tope pequeño: " + text)
	var status: Label = debug.get_node("Content/Status")
	for text: String in ["", "texto", "-1", "0", "nan", "inf", "1e308"]:
		input.text = text
		button.pressed.emit()
		_check(save.get_prestige_points() == expected and status.text.begins_with("Introduce"), "Entrada inválida no modifica guardado: " + text)
	input.text = "3.5"
	input.text_submitted.emit(input.text)
	expected = snappedf(expected + 3.5, 0.01)
	_check(save.get_prestige_points() == expected, "Enter añade exactamente una vez")
	save.load_data()
	_check(save.get_prestige_points() == 0.0, "Sandbox no persiste los puntos de prueba")
	_check(debug.session.active, "La edición de prestigio inicia sandbox")
	input.text = str(expected)
	button.pressed.emit()
	var shop: Control = main.get_node("Modals/PrestigeShopModal")
	shop.open_modal()
	var cost: float = stats.get_prestige_upgrade_cost("experience")
	var card: Control = shop._upgrade_cards["experience"]
	_check(not card.action_button.disabled, "Los puntos de testing habilitan la tienda real")
	card.action_button.pressed.emit()
	_check(save.get_prestige_level("experience") == 1, "Compra real incrementa nivel permanente")
	_check(is_equal_approx(save.get_prestige_points(), expected - cost), "Compra real descuenta su precio")
	_check(stats.get_prestige_upgrade_cost("experience") > cost, "Escalado de precio permanece activo")
	_check(debug.get_node("Content/Balance").text.contains(root.get_node("UiTheme").format_money(save.get_prestige_points())), "Saldo del componente se refresca tras compra")
	shop.hide()
	save.reset_save()
	_check(debug.get_node("Content/Balance").text.contains("0"), "Saldo se refresca tras reinicio")
	for id: String in CATALOG.SOUNDS:
		var path: String = CATALOG.path_for(id)
		_check(ResourceLoader.exists(path, "AudioStream"), "Archivo real para " + id)
		_check(sound.stream_for(id) is AudioStream, "Audio importado disponible: " + id)
		sound.play_event(id)
	# Cada evento tiene su propio archivo y su volumen del catálogo.
	for id: String in ["button_press", "gummy_hit", "unlock", "achievement"]:
		for player: AudioStreamPlayer in sound.player_pool:
			player.stop()
		sound._last_play_ms.clear()
		sound._last_fanfare_ms = -100000
		sound.play_event(id)
		_check(is_equal_approx(sound.player_pool[0].volume_db, CATALOG.SOUNDS[id][1]), "Volumen del catálogo aplicado: " + id)
	_check(CATALOG.path_for("button_press") != CATALOG.path_for("gummy_hit"), "Los botones ya no comparten el golpe de gomita")
	for id: String in CATALOG.ALIASES:
		_check(CATALOG.SOUNDS.has(CATALOG.canonical_id(id)), "Alias resuelve sonido registrado: " + id)
		sound.play_event(id)
	sound.play_event("id_inexistente")
	_check(sound.stream_for("id_inexistente") == null, "Evento desconocido permanece en silencio")
	sound.play_menu_music()
	_check(sound.music_player.stream in [sound.stream_for("menu_music"), sound.stream_for("menu_music_2")] and sound.music_player.playing, "Contexto menú usa música real")
	sound.play_game_music()
	_check(sound.music_player.stream in [sound.stream_for("game_music"), sound.stream_for("game_music_2"), sound.stream_for("game_music_3")] and sound.music_player.playing, "Contexto juego usa música real")
	for player: AudioStreamPlayer in sound.player_pool:
		_check(player.stream is AudioStreamWAV, "Pool utiliza archivos SFX WAV importados")
	_check(sound.player_pool.size() == 12, "Conserva pool limitado")
	sound._stream_cache.clear()
	for player: AudioStreamPlayer in sound.player_pool:
		player.stop()
	sound._last_play_ms.clear()
	sound._last_fanfare_ms = -100000
	game.order_goal_reached.emit(10.0)
	for player: AudioStreamPlayer in sound.player_pool:
		player.stop()
	sound._last_fanfare_ms = -100000
	game.streak_milestone.emit(10)
	_check(sound._stream_cache.has("bonus_start") and sound._stream_cache.has("streak_milestone"), "Eventos globales enlazados")
	shop.show()
	shop.hide()
	_check(sound._stream_cache.has("modal_open") and sound._stream_cache.has("modal_close"), "Modal real enlazado")
	var selection: Control = main.card_selection_modal
	selection._deal_cards()
	selection.select_card(selection.cards_container.get_child(0).data)
	_check(sound._stream_cache.has("card_flip"), "Seleccionar un comodín suena")
	selection.hide()
	if "--capture" in OS.get_cmdline_user_args():
		# La compra de prueba disparó un logro real; despeja su toast solo para
		# inspeccionar el componente, sin modificar la UI de producción.
		main.hud.ach_toast.hide()
		debug.folded = false
		for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280)]:
			root.size = resolution
			root.content_scale_size = resolution
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			_check(debug.get_global_rect().end.y < float(resolution.y), "Panel abierto dentro del viewport")
			root.get_texture().get_image().save_png("/tmp/opencode/prestige_debug_%dx%d.png" % [resolution.x, resolution.y])
	main.queue_free()
	await process_frame
	print("Debug Prestigio / Audio: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
