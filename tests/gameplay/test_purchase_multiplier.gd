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

func _costs(stats: Node, game: Node) -> Array:
	return [stats.get_tool_price(100), stats.get_recipe_price(100), stats.get_run_upgrade_cost("damage"), stats.get_prestige_upgrade_cost("experience"), game.get_offer_price(ShopOffers.SPECIALTIES[0].id), game.get_reroll_price(), game.get_card_reroll_price()]

func _run() -> void:
	await process_frame
	var stats: Node = root.get_node("StatsManager")
	var game: Node = root.get_node("GameManager")
	stats.balance = stats.balance.duplicate()
	_check(is_equal_approx(stats.balance.purchase_cost_multiplier, 1.30), "Experimento activo exactamente 1,30")
	game.start_new_run()
	for day: int in [1, 20, 50, 100, 101, 200]:
		game.current_order = day
		for level: int in [0, 3, 10, 25]:
			stats.run_upgrade_levels.damage = level
			stats.balance.purchase_cost_multiplier = 1.0
			var before: Array = _costs(stats, game)
			var target: float = game.get_order_target_for(day)
			var reward: float = stats.get_recipe_max_reward_multiplier()
			stats.balance.purchase_cost_multiplier = 1.30
			var after: Array = _costs(stats, game)
			for index: int in before.size():
				var step := 1.0 if index < 3 else 0.01
				_check(absf(float(after[index]) - snappedf(float(before[index]) * 1.30, step)) <= step, "Escalado único compra %d día %d nivel %d" % [index, day, level])
			_check(after == _costs(stats, game), "Lecturas repetidas no acumulan incremento")
			_check(target == game.get_order_target_for(day) and reward == stats.get_recipe_max_reward_multiplier(), "Metas y premios intactos")
	stats.balance.purchase_cost_multiplier = 1.0
	_check(stats.get_tool_price(100) == 100, "Reversión central sin editar catálogo")
	stats.balance.purchase_cost_multiplier = 1.30
	_check(stats.get_tool_price(0) == 0 and stats.get_recipe_price(0) == 0, "Contenido inicial gratis")
	print("Multiplicador de compras: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
