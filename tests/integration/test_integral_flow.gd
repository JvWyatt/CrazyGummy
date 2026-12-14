extends SceneTree
var checks: int = 0
var failures: int = 0
func _initialize() -> void:
	_run.call_deferred()
func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func _run() -> void:
	await process_frame
	var game: Node = root.get_node("GameManager")
	var save: Node = root.get_node("SaveManager")
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var access: SessionAccess = main.session_access
	_check(not access.is_unlimited() and access.tickets == 5, "El editor inicia como Básico: 5 tickets, sin infinitos")
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 0})
	main._on_start_game_requested()
	_check(main.access_modal.visible and not main.game_world.visible, "Sin tickets abre acceso, no inicia negocio")
	main.access_modal.close_modal()
	access.set_debug_overrides(false, true, true)
	main._on_start_game_requested()
	_check(main.game_world.visible and game.is_round_active, "Premium inicia sin tickets")
	_check(access.request_ad(SessionAccess.REWARDED).is_empty(), "Premium nunca recibe anuncios")
	game.set_process(false)
	game.current_order = 5
	game.run_money = 10000.0
	game.order_target = 10.0
	game.order_progress = 20.0
	game.current_state = game.GameState.ORDER_CLEARED_CARD_SELECT
	game._on_day_completed()
	main.card_selection_modal.open_modal(5)
	var funds: float = game.run_money
	var ids: Array = game.pending_card_ids.duplicate()
	main._autosave_run()
	main.card_selection_modal.hide()
	main._on_continue_run_requested()
	_check(main.card_selection_modal.visible and game.run_money == funds, "Continuar selección no salta cartas ni duplica impuesto")
	_check(game.pending_card_ids == ids, "Continuar mantiene la misma mano")
	main.card_selection_modal.select_card(main.card_selection_modal.cards_container.get_child(0).data)
	main.card_selection_modal._on_choose_pressed()
	_check(game.checkpoint_phase == "market" and main.run_upgrade_modal.visible, "Elegir pasa a mercado persistible")
	_check(save.get_active_run_snapshot().get("checkpoint_phase", "") == "market", "Checkpoint conserva mercado")
	main.run_upgrade_modal.hide()
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 2})
	game.end_run_failed()
	_check(access.tickets == 1, "Derrota consume un ticket integrado")
	game.end_run_failed()
	_check(access.tickets == 1, "Final duplicado no consume otro ticket")
	print("Flujo integral: %d comprobaciones, %d fallos" % [checks, failures])
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
