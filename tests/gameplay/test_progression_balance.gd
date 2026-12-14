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
	var stats: Node = root.get_node("StatsManager")
	game.start_new_run()
	var previous: float = 0.0
	for day: int in [1, 2, 5, 20, 50, 99, 100, 101, 200, 500, 10000, 1000000000]:
		var target: float = stats.get_base_order_target(day)
		_check(is_finite(target) and target >= previous and target <= stats.balance.numeric_limit, "Meta finita y creciente: %d" % day)
		previous = target
	_check(stats.get_base_order_target(100) < stats.balance.numeric_limit and stats.get_base_order_target(101) > stats.get_base_order_target(100), "La meta de 100 es finita y el endless continúa creciendo")
	for key: String in stats.run_upgrade_levels:
		stats.run_upgrade_levels[key] = 1000000
	stats.invalidate_stat_cache()
	for value: float in [stats.get_final_damage(), stats.get_final_max_energy(), stats.get_final_money_multiplier(), stats.get_final_launch_rate(), stats.get_run_upgrade_cost("damage")]:
		_check(is_finite(value) and value >= 0.0, "Stats extremas permanecen finitas")
	game.start_new_run()
	for offer: Dictionary in ShopOffers.SPECIALTIES:
		game.specialty_counts[offer["id"]] = 1
	game.prepare_shop()
	_check(not game.shop_offers.any(func(offer: Dictionary) -> bool: return ShopOffers.kind_of(offer["id"]) == "specialty"), "No se ofrecen inversiones agotadas")
	var original_money: float = game.run_money
	game.shop_offers.assign([{"id": "receta_secreta", "sold": false}])
	_check(not game.buy_offer(0) and game.run_money == original_money, "Compra agotada no cobra")
	game.start_new_run()
	var snap: Dictionary = game.capture_run_state()
	snap["stats"]["card_damage_multiplier"] = INF
	_check(not game.restore_run_state(snap), "Restauración rechaza infinitos en estadísticas")
	print("Progresión y balance: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
