extends SceneTree
## Mecánicas nuevas: topes de comodines, familias, Ofertas, pedidos
## especiales, recetario, ventajas de prestigio, rasgos y compatibilidad.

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
	var game := root.get_node("GameManager")
	var stats := root.get_node("StatsManager")
	var save := root.get_node("SaveManager")
	game.start_new_run()
	await process_frame

	# Topes: ningún comodín que reste deja precios, costes o meta en negativo.
	for effect: String in ["energy_cost", "tool_price", "recipe_price", "upgrade_price", "order_target", "block_hardness"]:
		stats.set("card_" + effect + "_multiplier", -5.0)
	stats.invalidate_stat_cache()
	_check(stats.get_final_energy_cost() > 0.0, "Coste por golpe positivo")
	_check(stats.get_tool_price(100) > 0 and stats.get_recipe_price(100) > 0, "Precios positivos")
	_check(stats.get_order_target_multiplier() > 0.0 and stats.get_block_hardness_multiplier() > 0.0, "Meta y dureza positivas")
	_check("energy_cost" in stats.get_exhausted_card_effects(), "Efecto agotado no se vuelve a ofrecer")
	game.start_new_run()

	# Familias: cada tercer comodín concede su bonus.
	var strong: Array = CardDatabase.ALL_CARDS.filter(func(c): return CardDatabase.family_of(c["effect_type"]) == "fuerza")
	_check(strong.size() >= 3, "Hay comodines de fuerza")
	for i in 3:
		stats.apply_card_upgrade("t%d" % i, "damage", 0.0, "t")
	var before: float = stats.card_damage_multiplier
	for i in 3:
		var card: Dictionary = strong[i]
		stats.apply_card_upgrade(card["id"], card["effect_type"], card["effect_value"], card["title"])
	_check(stats.get_family_count("fuerza") == 3, "Tres comodines de la familia")
	_check(stats.card_damage_multiplier > before, "El tercero concede el bonus de familia")
	game.start_new_run()

	# Ofertas: tanda estable, compra, reserva y cambio.
	game.run_money = 100000.0
	game.prepare_shop()
	var first: Array = game.shop_offers.duplicate(true)
	game.prepare_shop()
	_check(first == game.shop_offers and first.size() == game.get_offer_count(), "La tanda no cambia al reabrir")
	var money: float = game.run_money
	var index: int = -1
	for i in game.shop_offers.size():
		if ShopOffers.kind_of(game.shop_offers[i]["id"]) == "boost":
			index = i
			break
	if index >= 0:
		var price: float = game.get_offer_price(game.shop_offers[index]["id"])
		_check(game.buy_offer(index) and game.run_money == money - price, "Comprar descuenta el precio")
		_check(not game.buy_offer(index), "No se compra dos veces")
		_check(game.pending_boosts.size() == 1, "La ayuda queda para mañana")
	var reserved: String = game.shop_offers[game.shop_offers.size() - 1]["id"]
	game.toggle_reserved_offer(reserved)
	_check(game.reserved_offer == reserved, "Reservar marca la oferta")
	_check(game.reroll_offers(), "Cambiar ofertas con dinero")
	_check(game.shop_offers[0]["id"] == reserved, "La reservada se conserva")

	# Pedidos especiales: cada 5 días, deterministas.
	_check(DayOrders.is_special(5) and not DayOrders.is_special(4), "Pedido especial cada 5 días")
	_check(DayOrders.for_day(10, 7) == DayOrders.for_day(10, 7), "El pedido es determinista")
	game.run_seed = 3
	game.current_order = 4
	game.pending_boosts.clear()
	game.advance_to_next_order()
	_check(game.current_order == 5 and not game.get_modifier_for(5).is_empty(), "Día 5 con regla")
	_check(not stats.day_effects.is_empty(), "La regla se aplica a los efectos del día")
	game.advance_to_next_order()
	_check(stats.day_effects.is_empty(), "Al día siguiente la regla desaparece")

	# Recetario: huecos limitados y siempre una en producción.
	game.start_new_run()
	for id: String in ["ring", "worm", "bottle"]:
		game.unlock_recipe_this_run(id)
	_check(game.run_active_recipes.size() <= game.get_recipe_slots(), "Nunca más recetas que huecos")
	var active: Array = game.run_active_recipes.duplicate()
	for id: String in active:
		game.toggle_recipe_active(id)
	_check(game.run_active_recipes.size() >= 1, "Siempre queda una receta")

	# Progresión secuencial de gomitas y armas: solo lo siguiente está disponible.
	game.start_new_run()
	var recipe_ids: Array = load("res://src/models/catalogs/recipe_database.gd").get_sorted_recipe_ids()
	var tool_ids: Array = stats.get_sorted_tool_ids()
	_check(game.get_next_recipe_id() == recipe_ids[1] and game.get_next_tool_id() == tool_ids[1], "Al empezar solo la 2.ª está disponible")
	for r in range(2, recipe_ids.size()):
		_check(not game.is_recipe_available(recipe_ids[r]), "Receta posterior bloqueada: " + recipe_ids[r])
	for t in range(2, tool_ids.size()):
		_check(not game.is_tool_available(tool_ids[t]), "Arma posterior bloqueada: " + tool_ids[t])
	for n in 3:
		game.unlock_recipe_this_run(recipe_ids[n + 1])
		game.unlock_tool_this_run(tool_ids[n + 1])
	_check(game.get_next_recipe_id() == recipe_ids[4] and game.get_next_tool_id() == tool_ids[4], "Con 1-4 comprados solo la 5.ª está disponible")
	_check(not game.is_recipe_available(recipe_ids[5]) and not game.is_tool_available(tool_ids[5]), "La 6.ª sigue bloqueada")
	_check(game.is_recipe_unlocked_this_run(recipe_ids[2]) and game.is_tool_unlocked_this_run(tool_ids[2]), "Lo ya comprado permanece disponible")
	# Un guardado antiguo con hueco (se compró la 4.ª saltando la 3.ª) no abre dos a la vez.
	game.start_new_run()
	game.unlock_recipe_this_run(recipe_ids[1])
	game.unlock_recipe_this_run(recipe_ids[3])
	game.unlock_tool_this_run(tool_ids[3])
	_check(game.get_next_recipe_id() == recipe_ids[2] and game.get_next_tool_id() == tool_ids[1], "Con huecos, solo el primero que falta")
	_check(not game.is_recipe_available(recipe_ids[4]) and not game.is_tool_available(tool_ids[4]), "Nada más allá del hueco")
	_check(game.is_recipe_unlocked_this_run(recipe_ids[3]) and game.is_tool_unlocked_this_run(tool_ids[3]), "Las compras antiguas se conservan")

	# Ventajas de prestigio: requisito de rama y una sola compra.
	save.reset_save()
	stats.invalidate_stat_cache()
	_check(not stats.is_prestige_upgrade_unlocked("perk_recetario"), "Ventaja bloqueada sin niveles de rama")
	save.save_data["prestige_points"] = 100000.0
	for i in 12:
		stats.buy_prestige_upgrade("good_provider")
		stats.buy_prestige_upgrade("launch_speed")
	_check(stats.is_prestige_upgrade_unlocked("perk_recetario"), "Ventaja abierta al subir la rama")
	_check(stats.buy_prestige_upgrade("perk_recetario"), "Se compra una vez")
	_check(not stats.buy_prestige_upgrade("perk_recetario"), "No se compra dos veces")
	_check(game.get_recipe_slots() == game.BASE_RECIPE_SLOTS + 1, "Recetario amplio añade un hueco")

	# Rasgos de herramienta y receta.
	var hammer: ToolData = stats.tools_db["tool_gummy_hammer"]
	_check(hammer.splash > 0.0 and stats.tools_db["tool_hydraulic_hammer"].first_hit_mult == 1.5, "Rasgos de herramienta cargados")
	_check(RecipeTraits.value("ring", "streak") == 1.0 and RecipeTraits.value("ring_premium", "streak") == 2.0, "Rasgos de receta por variante")

	# Compatibilidad: una instantánea sin claves nuevas se restaura.
	game.start_new_run()
	var snapshot: Dictionary = stats.capture_run_stats()
	snapshot.erase("day_effects")
	_check(stats.restore_run_stats(snapshot) and stats.day_effects.is_empty(), "Instantánea antigua restaurable")

	print("Mecánicas nuevas: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
