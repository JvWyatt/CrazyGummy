extends SceneTree
## Ofertas raras de calendario (Día libre, Feriado, Vacaciones): requieren la ventaja de prestigio,
## saltan días sin jugarlos y nunca cruzan el día de victoria.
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
	# Sin la ventaja de prestigio nunca aparece ninguna.
	var seen_without: int = 0
	for day in range(8, 99):
		seen_without += 0 if game.holiday_offer_for(day).is_empty() else 1
	_check(seen_without == 0, "Sin Calendario de feriados no hay ofertas de salto")
	save.save_data["prestige_levels"]["perk_calendario"] = 1
	game.start_new_run()
	var appearances: int = 0
	var kinds: Dictionary = {}
	for day in range(1, 8):
		_check(game.holiday_offer_for(day).is_empty(), "Antes del día 8 no hay ofertas de salto: %d" % day)
	for day in range(8, 98):
		var offer_id: String = game.holiday_offer_for(day)
		if not offer_id.is_empty():
			appearances += 1
			kinds[offer_id] = true
			_check(game.holiday_offer_for(day) == offer_id, "La oferta del día es determinista: %d" % day)
	_check(appearances > 5 and appearances < 40, "Son raras pero aparecen (%d de 90 días)" % appearances)
	_check(kinds.size() >= 2, "Salen varias variantes")
	for id: String in ["dia_libre", "feriado", "vacaciones"]:
		_check(ShopOffers.kind_of(id) == "holiday" and not ShopOffers.find(id).is_empty(), "Catálogo de calendario: " + id)
	# Compra y salto.
	game.current_order = 10
	game.run_money = 1.0e9
	var bought_day: int = -1
	for probe in range(9, 60):
		game.run_seed = probe * 31
		if not game.holiday_offer_for(11).is_empty():
			break
	var holiday_id: String = game.holiday_offer_for(11)
	_check(not holiday_id.is_empty(), "Se encontró una semilla con oferta el día 11")
	game.shop_offers.assign([{"id": holiday_id, "sold": false}, {"id": "cafe", "sold": false}])
	var funds: float = game.run_money
	var skip: int = int(ShopOffers.find(holiday_id)["effects"]["skip_days"])
	_check(game.buy_offer(0) and game.pending_skip_days == skip and game.run_money < funds, "Comprar cobra y programa el salto")
	game.shop_offers[0]["sold"] = false
	_check(not game.buy_offer(0), "No se acumulan saltos pendientes")
	var before_orders: int = game.completed_orders_run
	var earned: float = game.prestige_earned_this_run
	game.advance_to_next_order()
	_check(game.current_order == 10 + skip + 1 and game.pending_skip_days == 0, "Se juega el día tras los saltados")
	_check(game.completed_orders_run == 10 + skip and game.completed_orders_run > before_orders, "Los días saltados cuentan como completados")
	_check(game.prestige_earned_this_run == earned, "Saltar días no da reputación diaria (los logros siguen aparte)")
	_check(game.holiday_offer_for(game.current_order + 1).is_empty(), "Enfriamiento tras comprar")
	# Persistencia.
	game.pending_skip_days = 2
	var snapshot: Dictionary = game.capture_run_state()
	game.pending_skip_days = 0
	_check(game.restore_run_state(snapshot) and game.pending_skip_days == 2, "El salto pendiente sobrevive a guardar y restaurar")
	# Nunca cruza el día de victoria.
	game.pending_skip_days = 0
	game.last_skip_purchase_day = 0
	for day in range(game.get_win_day() - 3, game.get_win_day() + 1):
		for probe in 200:
			game.run_seed = probe
			var id2: String = game.holiday_offer_for(day)
			if not id2.is_empty():
				_check(day + int(ShopOffers.find(id2)["effects"]["skip_days"]) < game.get_win_day(), "No cruza el día de victoria: día %d %s" % [day, id2])
	save.save_data["prestige_levels"]["perk_calendario"] = 0
	print("Ofertas de calendario: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
