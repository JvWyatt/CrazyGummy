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
	game.start_new_run()
	game.current_order = 5
	game.run_money = 10000.0
	game.order_target = 10.0
	game.order_progress = 20.0
	game.current_state = game.GameState.ORDER_CLEARED_CARD_SELECT
	var old: Dictionary = game.capture_run_state()
	game._on_day_completed()
	var balance: float = save.get_prestige_points()
	_check(game.checkpoint_phase == "cards", "Cierre conserva selección pendiente")
	_check(game.pending_boosts.is_empty(), "El quinto día ya no entrega ayudas automáticas")
	_check(game.pay_day_tax_once(), "Impuesto se paga")
	var funds: float = game.run_money
	_check(game.pay_day_tax_once() and game.run_money == funds, "Reabrir no vuelve a cobrar impuesto")
	game.pending_boosts.assign(["cafe", "cafe", "seguro", "seguro"])
	game.pending_card_ids.assign(["card_puño_firme"])
	var snap: Dictionary = game.capture_run_state()
	_check(game.restore_run_state(snap), "Checkpoint actual restaura")
	_check(game.pending_boosts == ["cafe", "cafe", "seguro", "seguro"], "Restaurar conserva compras repetidas")
	game._apply_day_effects()
	_check(is_equal_approx(root.get_node("StatsManager").day_effect("insurance"), 0.85), "Seguro repetido no inutiliza protección")
	_check(game.restore_run_state(old), "Snapshot anterior restaura")
	game._on_day_completed()
	_check(save.get_prestige_points() == balance, "Repetir día ya liquidado no paga reputación")
	_check(not game.spend_run_money(-10.0) and not game.spend_run_money(INF), "Cobros inválidos rechazados")
	game.start_new_run()
	game.round_time_left = 1.0
	for i in 100:
		game._apply_break_perks("worm_premium")
	_check(game.recovered_time_today <= game.MAX_RECOVERED_TIME and game.round_time_left <= 16.0, "Recuperación de tiempo limitada por día")
	print("Checkpoints diarios: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
