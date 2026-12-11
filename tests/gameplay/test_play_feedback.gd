extends SceneTree
## Pausa real, último golpe, sorteo de comodines, tutorial, Atrás y feedback.
## Ejecutar con XDG_DATA_HOME aislado, como el resto de pruebas.

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _settle() -> void:
	for frame in 6:
		await process_frame

func _run() -> void:
	var game := root.get_node("GameManager")
	var save := root.get_node("SaveManager")
	var stats := root.get_node("StatsManager")
	var settings := root.get_node("SettingsManager")
	save.reset_save()
	# Reejecutable: la guía debe contar como no vista aunque exista settings.cfg.
	settings._cfg.set_value("help", "tutorial_seen", false)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await _settle()

	# Primera partida: JUGAR enseña la guía y la guía arranca el negocio.
	main.main_menu._on_play_pressed()
	_check(main.how_to_play_modal.visible and not main.game_world.visible, "La primera partida muestra la guía antes de jugar")
	main.how_to_play_modal.action_button.pressed.emit()
	_check(main.game_world.visible and game.is_round_active, "La guía arranca la partida")
	_check(settings.has_seen_tutorial(), "La guía queda marcada como vista")

	# Pausa: la física se congela de verdad.
	main.block_spawner._launch_block()
	var block: Node2D = main.block_spawner.active_blocks.back()
	main._handle_back(false)
	_check(main.hud.pause_panel.visible and not game.is_round_active, "Atrás pausa la partida")
	await _settle()
	var frozen_at: Vector2 = block.position
	await create_timer(0.25).timeout
	_check(block.position == frozen_at, "En pausa los cubos no se mueven")
	main._handle_back(false)
	_check(not main.hud.pause_panel.visible and game.is_round_active, "Atrás reanuda desde la pausa")
	await create_timer(0.25).timeout
	_check(block.position != frozen_at, "Al reanudar la física continúa")

	# Paso a segundo plano: pausa y conserva la partida.
	main._suspend()
	_check(main.hud.pause_panel.visible and save.has_active_run(), "Segundo plano pausa y autoguarda")
	main._handle_back(false)

	# El último golpe posible cuenta antes de validar el día.
	main.block_spawner.disable_spawning()
	main.block_spawner.clear_all()
	await _settle()
	game.order_target = 0.01
	game.order_progress = 0.0
	game.current_energy = stats.get_final_energy_cost()
	main.block_spawner._launch_block()
	var last: Node2D = main.block_spawner.active_blocks.back()
	last.ballistic.stop()
	last.global_position = Vector2(360, 700)
	last.current_hp = 0.5
	var completed := {"value": 0}
	game.order_completed.connect(func(_day: int): completed.value += 1)
	main.swipe_controller._start_drag(Vector2(100, 700))
	main.swipe_controller._process_drag(Vector2(600, 700))
	main.swipe_controller._end_drag()
	_check(completed.value == 1 and game.current_state == game.GameState.ORDER_CLEARED_CARD_SELECT, "Romper con la última resistencia completa la meta")
	await _settle()
	_check(main.block_spawner.process_mode == Node.PROCESS_MODE_INHERIT, "Cerrar el día no deja la física congelada")
	_check(is_equal_approx(Engine.time_scale, 1.0), "El tiempo vuelve a la normalidad")

	# Sorteo: un efecto booleano ya activo no vuelve a salir.
	var card_database: GDScript = load("res://src/models/catalogs/card_database.gd")
	var owned: Array[String] = ["streak_keep", "first_candy_free"]
	var total: int = card_database.ALL_CARDS.size()
	var offered: Array = card_database.get_random_cards(total, owned)
	_check(offered.size() == total - 2, "Se excluyen exactamente las dos cartas inertes")
	for card: Dictionary in offered:
		_check(not card["effect_type"] in owned, "Sin repetición inerte: " + str(card["id"]))

	# Resultados: la derrota explica el motivo.
	game.advance_to_next_order()
	game.order_target = 1000.0
	game.round_time_left = 0.0
	game._end_round_and_validate()
	await _settle()
	_check(main.results_modal.visible and main.results_modal.reason_label.text.begins_with("Se acabó el tiempo"), "Resultados explica que faltó tiempo")
	main._handle_back(false)
	_check(main.main_menu.visible, "Atrás sale de resultados al menú")
	_check(not main.projectile3d_layer.visible, "El espejo 3D no se dibuja sobre el menú")

	# Con la guía ya vista, JUGAR entra directo.
	main.main_menu._on_play_pressed()
	_check(main.game_world.visible and not main.how_to_play_modal.visible, "La guía no se repite")

	main.queue_free()
	await _settle()
	print("Flujo y feedback: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
