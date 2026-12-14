extends SceneTree
var checks := 0
var failures := 0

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
	var save: Node = root.get_node("SaveManager")
	var game: Node = root.get_node("GameManager")
	var achievements: Node = root.get_node("AchievementManager")
	root.get_node("SoundManager").is_sound_enabled = false
	settings.set_master_volume(0.65)
	settings._process(1)
	var settings_before := FileAccess.get_file_as_bytes(settings.SETTINGS_FILE)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	for frame in range(6): await process_frame
	var debug: Control = main.get_node("MainMenu/PrestigeDebugPanel")
	# Repro independiente: la sesión comienza DURANTE una partida real.
	main._on_start_game_requested()
	game.set_process(false)
	var state_before: Dictionary = save.save_data.duplicate(true)
	var disk_before := FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH)
	var time_before: float = game.round_time_left
	var recent_before: Array = achievements._recent_unlocks.duplicate()
	debug.session.begin()
	settings.set_master_volume(0.1)
	settings.mark_tutorial_seen()
	settings.set_trail("debug_test")
	settings._process(1)
	settings._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(FileAccess.get_file_as_bytes(settings.SETTINGS_FILE) == settings_before, "Ajustes sandbox no escriben disco ni al suspender")
	achievements._recent_unlocks.append("logro_de_prueba")
	debug.session.access_overrides(false, true, true)
	debug.session.funds("prestige", "set", 100000)
	debug.session.restore_all()
	_check(main.game_world.visible and main.hud.visible and not main.main_menu.visible, "Restaurar vuelve al gameplay original, no al menú con reloj oculto")
	_check(game.is_round_active and game.round_time_left == time_before, "Reloj/estado original conservado")
	_check(is_equal_approx(settings.get_master_volume(), 0.65), "Volumen restaurado")
	_check(achievements._recent_unlocks == recent_before, "Cola de logros restaurada")
	_check(save.save_data == state_before and FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH) == disk_before, "Progreso original intacto")
	_check(FileAccess.get_file_as_bytes(settings.SETTINGS_FILE) == settings_before, "Ajustes originales intactos tras restaurar")
	# El consumo usa end_reason, incluso tras alcanzar la meta principal.
	for pair: Array in [["quit", false, 4], ["quit", true, 4], ["failed", false, 3], ["failed", true, 2]]:
		main._on_run_ended({"run_id": "isolation:%s:%s" % [pair[0], pair[1]], "end_reason": pair[0], "successful": pair[1]})
		_check(main.session_access.tickets == pair[2], "Tiquetes por motivo real: %s" % str(pair))
	main.queue_free()
	await process_frame
	print("Aislamiento Debug: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
