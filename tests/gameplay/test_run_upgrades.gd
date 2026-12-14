extends SceneTree
## Mejoras del mercado: niveles infinitos, especializaciones cada 5 niveles (dos opciones aleatorias por partida), vista previa pura,
## precio por nivel independiente del día, persistencia y ofertas sin "upgrade:*".

var checks: int = 0
var failures: int = 0
var game: Node
var stats: Node

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

# Fija el nivel (y borra las elecciones previas).
func _set_level(upgrade_id: String, level: int) -> void:
	stats.run_upgrade_levels[upgrade_id] = level
	stats.run_upgrade_choices.erase(upgrade_id)
	stats.invalidate_stat_cache()

func _offer_ids(upgrade_id: String, tier: int) -> Array:
	return stats.get_choice_offers(upgrade_id, tier).map(func(m: RunUpgradeMilestone) -> String: return m.id)

func _expected_cost(upgrade_id: String, level: int, discount: float) -> float:
	var def: RunUpgradeData = stats.run_upgrade_definitions[upgrade_id]
	var raw: float = maxf(def.cost_floor, ceilf(def.base_cost * pow(def.cost_growth, float(level))))
	return roundf(raw * discount * stats.balance.purchase_cost_multiplier)

func _fresh() -> void:
	game.start_new_run()
	game.run_money = 1.0e9

func _run() -> void:
	game = root.get_node("GameManager")
	stats = root.get_node("StatsManager")
	await process_frame
	_fresh()

	# 1) Precio: sigue la fórmula en los días 2, 15 y 40, con y sin descuento de cartas, y respeta el suelo.
	for day: int in [2, 15, 40]:
		game.current_order = day
		for level: int in [0, 4, 9]:
			_set_level("damage", level)
			stats.card_upgrade_price_multiplier = 1.0
			_check(is_equal_approx(stats.get_run_upgrade_cost("damage"), _expected_cost("damage", level, 1.0)), "Precio día %d nivel %d" % [day, level])
			stats.card_upgrade_price_multiplier = 0.8
			_check(is_equal_approx(stats.get_run_upgrade_cost("damage"), _expected_cost("damage", level, 0.8)), "Precio con descuento día %d nivel %d" % [day, level])
	stats.card_upgrade_price_multiplier = -9.0   # el descuento no baja del suelo de 0,7
	_set_level("damage", 0)
	game.current_order = 1
	_check(is_equal_approx(stats.get_run_upgrade_cost("damage"), _expected_cost("damage", 0, 0.7)), "El descuento respeta el suelo de 0,7")
	stats.card_upgrade_price_multiplier = 1.0
	_check(stats.get_run_upgrade_cost("damage") >= 2.0, "Con el suelo de 3 el precio nunca es cero")
	var day_cost_early: float = stats.get_run_upgrade_cost("luck")
	game.current_order = 30
	_check(is_equal_approx(stats.get_run_upgrade_cost("luck"), day_cost_early), "El precio no depende del día")


	# 2) Niveles infinitos: no hay tope ni «Maestría».
	_fresh()
	_set_level("money", 40)
	_check(not stats.is_run_upgrade_maxed("money") and stats.get_run_upgrade_cost("money") > 0.0, "Los niveles son infinitos")

	# 3) El nivel 5 exige elegir una de DOS especializaciones; sin elegir no cobra ni sube.
	_fresh()
	_set_level("luck", 4)
	var funds: float = game.run_money
	var offers5: Array = _offer_ids("luck", 5)
	_check(stats.run_upgrade_requires_choice("luck") == 5, "El nivel 5 exige elegir")
	_check(offers5.size() == 2 and offers5[0] != offers5[1], "Se ofrecen dos opciones distintas")
	_check(_offer_ids("luck", 3).is_empty() and _offer_ids("luck", 7).is_empty(), "Solo hay elecciones en múltiplos de 5")
	_check(not game.try_buy_run_upgrade("luck") and not stats.buy_run_upgrade("luck"), "Sin elegir no se compra el nivel 5")
	_check(stats.run_upgrade_levels["luck"] == 4 and game.run_money == funds, "Sin confirmar: no cobra ni sube")
	var not_offered: String = ""
	for option: RunUpgradeMilestone in stats.get_choice_pool("luck", 5):
		if not option.id in offers5:
			not_offered = option.id
	_check(not game.try_buy_run_upgrade("luck", not_offered) and not game.try_buy_run_upgrade("luck", "damage_firm"), "Una opción no ofrecida o de otra mejora no compra")
	_check(game.try_buy_run_upgrade("luck", offers5[0]), "Con una opción ofrecida se compra el nivel 5")
	_check(stats.run_upgrade_levels["luck"] == 5 and stats.get_run_upgrade_choice("luck", 5) == offers5[0] and game.run_money < funds, "Compra confirmada: cobra, sube y guarda la elección")
	_check(stats.has_milestone(offers5[0]) and not stats.has_milestone(offers5[1]), "Solo la especialización elegida está activa")

	# 4) Segunda elección en el nivel 10, guardado y restauración.
	_set_level("luck", 9)
	stats._set_choice("luck", 5, offers5[0])
	var offers10: Array = _offer_ids("luck", 10)
	_check(game.try_buy_run_upgrade("luck", offers10[1]), "Se compra el nivel 10 eligiendo una opción")
	var snapshot: Dictionary = game.capture_run_state()
	var seed_before: int = game.run_seed
	game.start_new_run()
	_check(game.restore_run_state(snapshot), "La partida con elecciones se restaura")
	_check(game.run_seed == seed_before and stats.get_run_upgrade_choice("luck", 5) == offers5[0] and stats.get_run_upgrade_choice("luck", 10) == offers10[1] and stats.run_upgrade_levels["luck"] == 10, "Elecciones, semilla y nivel sobreviven a guardar y restaurar")
	_check(not stats.choose_run_upgrade_milestone("luck", 5, offers5[1]), "No se puede cambiar una elección ya hecha")

	# 4b) Ofertas deterministas con la semilla, distintas entre partidas y de la categoría correcta.
	_fresh()
	var seeds_seen: Dictionary = {}
	var same_seed_ok: bool = true
	for run_index in 12:
		game.run_seed = 1000 + run_index * 7919
		var first: Array = _offer_ids("damage", 5)
		same_seed_ok = same_seed_ok and first == _offer_ids("damage", 5)
		seeds_seen[str(first)] = true
		for offer_id: String in first:
			same_seed_ok = same_seed_ok and UpgradeSpecializations.has_spec("damage", offer_id)
	_check(same_seed_ok, "Con la misma semilla las ofertas son idénticas y de su categoría")
	_check(seeds_seen.size() >= 4, "Entre partidas las ofertas cambian (%d combinaciones en 12 partidas)" % seeds_seen.size())

	# 5) Repetición por rangos: el efecto se acumula, con tope de rango y sin agotar la mejora.
	_fresh()
	var base_crit: float = stats.get_final_critical_chance()
	_set_level("damage", 15)
	for tier in [5, 10, 15]:
		stats._set_choice("damage", tier, "damage_precise")
	stats.invalidate_stat_cache()
	_check(stats.get_specialization_rank("damage", "damage_precise") == 3, "El rango cuenta las elecciones repetidas")
	_check(is_equal_approx(stats.get_final_critical_chance(), base_crit + 0.03), "Tres rangos de Golpe preciso suman +3% de crítico")
	_check(UpgradeSpecializations.describe(UpgradeSpecializations.find("damage_precise"), 2) == "Crítico: +1% → +2%", "Al repetir se muestra «antes → después»")
	var capped: bool = true
	stats.run_upgrade_levels["damage"] = 30
	for tier in [20, 25, 30]:
		stats._set_choice("damage", tier, "damage_precise")
	stats.invalidate_stat_cache()
	for spec_option: RunUpgradeMilestone in stats.get_choice_pool("damage", 35):
		capped = capped and spec_option.id != "damage_precise"
	_check(capped and stats.get_specialization_rank("damage", "damage_precise") == 6, "Hasta el rango máximo se ofrece; después se descarta")
	_set_level("damage", 0)

	# 5b) Todas las categorías: dos opciones por nivel y cada efecto es una clave real.
	_fresh()
	for upgrade_id: String in stats.run_upgrade_definitions:
		_check(UpgradeSpecializations.specs_for(upgrade_id).size() >= 6, "%s tiene un catálogo suficiente" % upgrade_id)
		for tier: int in [5, 10, 25, 100]:
			_check(_offer_ids(upgrade_id, tier).size() == 2, "%s ofrece 2 opciones en el nivel %d" % [upgrade_id, tier])
	for spec: Dictionary in UpgradeSpecializations.SPECS:
		_check(stats.run_upgrade_definitions.has(spec["up"]) and not (spec["effects"] as Dictionary).is_empty() and not UpgradeSpecializations.describe(spec, 1).is_empty(), "Especialización válida: %s" % spec["id"])

	# 5c) Con una elección pendiente no se activa ninguna especialización de esa mejora.
	_set_level("damage", 5)
	_check(stats.get_pending_choices().size() == 1 and not stats.has_milestone("damage_precise"), "Con elección pendiente no hay efectos activos")
	_set_level("damage", 0)

	# 6) La vista previa no modifica nada.
	_fresh()
	_set_level("damage", 2)
	var levels_before: Dictionary = stats.run_upgrade_levels.duplicate()
	var damage_multiplier_before: float = stats.run_damage_multiplier
	var money_snapshot: float = game.run_money
	var final_damage_before: float = stats.get_final_damage()
	var choices_before: Dictionary = stats.run_upgrade_choices.duplicate(true)
	var cost_before: float = stats.get_run_upgrade_cost("damage")
	for upgrade_id: String in stats.run_upgrade_definitions:
		var preview: Dictionary = stats.preview_run_upgrade(upgrade_id)
		_check(str(preview["text"]) != "" or int(preview.get("choice_tier", 0)) > 0, "La vista previa de %s describe el cambio" % upgrade_id)
		stats.preview_run_upgrade(upgrade_id, 3)
	_check(stats.run_upgrade_levels == levels_before and stats.run_upgrade_choices == choices_before, "La vista previa no cambia niveles ni elecciones")
	_check(stats.run_damage_multiplier == damage_multiplier_before and is_equal_approx(stats.get_final_damage(), final_damage_before), "La vista previa no cambia la potencia")
	_check(game.run_money == money_snapshot and is_equal_approx(stats.get_run_upgrade_cost("damage"), cost_before), "La vista previa no cambia dinero ni precio")
	_check(int(stats.preview_run_upgrade("damage", 3).get("choice_tier", 0)) == 5, "El nivel 5 anuncia la elección")
	_check(int(stats.preview_run_upgrade("damage").get("choice_tier", 0)) == 0 and not (stats.preview_run_upgrade("damage")["chips"] as Array).is_empty(), "Un nivel normal trae fichas de cifras")
	_set_level("damage", 0)

	# 7) Las ofertas del mercado ya no incluyen mejoras ("upgrade:*").
	_fresh()
	game.prepare_shop()
	_check(not game.shop_offers.is_empty() and not game.shop_offers.any(func(offer: Dictionary) -> bool: return str(offer["id"]).begins_with("upgrade:")), "Las ofertas no contienen upgrade:*")

	# 8) Partida guardada con ofertas upgrade:* antiguas.
	var legacy: Dictionary = game.capture_run_state()
	legacy["shop_offers"] = [{"id": "upgrade:damage", "sold": false}, {"id": "cafe", "sold": true}]
	legacy["reserved_offer"] = "upgrade:damage"
	legacy["shop_rerolls"] = 2
	_check(game.restore_run_state(legacy), "Se restaura una partida con ofertas upgrade:*")
	_check(game.reserved_offer == "", "La reserva upgrade:* se borra")
	var restored_ids: Array = game.shop_offers.map(func(offer: Dictionary) -> String: return offer["id"])
	_check(restored_ids.size() == 2 and "cafe" in restored_ids and not restored_ids.any(func(id: String) -> bool: return id.begins_with("upgrade:")), "El hueco retirado se rellena sin upgrade:*")
	var cafe_offer: Dictionary = game.shop_offers.filter(func(offer: Dictionary) -> bool: return offer["id"] == "cafe")[0]
	_check(cafe_offer["sold"] == true and game.shop_rerolls == int(legacy["shop_rerolls"]), "Lo comprado se conserva y no se cobra reroll")

	# 10) Partida con hitos antiguos (niveles 3/6/10): se descartan y las elecciones ganadas quedan pendientes.
	_fresh()
	var old: Dictionary = game.capture_run_state()
	old["stats"]["run_upgrade_levels"]["damage"] = 12
	old["stats"]["run_upgrade_levels"]["luck"] = 4
	old["stats"]["run_upgrade_choices"] = {"damage": {"3": "damage_3a", "6": "damage_6b"}}
	old["stats"].erase("milestone_state")
	old["stats"].erase("card_streak_bonus")   # un escalar ausente no invalida la partida
	_check(game.restore_run_state(old), "La partida antigua se restaura")
	_check(stats.run_upgrade_levels["damage"] == 12 and stats.run_upgrade_choices.get("damage", {}).is_empty(), "El nivel se conserva y los hitos antiguos se descartan")
	var pending_ids: Array = stats.get_pending_choices().map(func(entry: Dictionary) -> String: return "%s:%d" % [entry["id"], entry["tier"]])
	_check(pending_ids == ["damage:5"], "El nivel de elección alcanzado queda pendiente: %s" % str(pending_ids))
	_check(stats.card_streak_bonus == 0.0, "El escalar ausente es neutro")
	_check(stats.choose_run_upgrade_milestone("damage", 5, _offer_ids("damage", 5)[0]), "Elegir (gratis) resuelve una elección pendiente")
	_check(stats.get_pending_choices().size() == 1 and stats.get_pending_choices()[0]["tier"] == 10, "Sigue pendiente el nivel 10")
	_check(not stats.choose_run_upgrade_milestone("damage", 10, "luck_golden"), "No se acepta una opción de otra mejora")
	_check(stats.choose_run_upgrade_milestone("damage", 10, _offer_ids("damage", 10)[0]) and stats.get_pending_choices().is_empty(), "Tras elegir ambos niveles no queda nada pendiente")

	# 11) Mecánicas reales de las especializaciones.
	_fresh()
	var damage_plain: float = stats.get_final_damage()
	var energy_plain: float = stats.get_final_energy_cost()
	_set_level("energy_max", 10)
	stats._set_choice("energy_max", 5, "energy_endurance")
	stats._set_choice("energy_max", 10, "energy_endurance")
	stats.invalidate_stat_cache()
	_check(is_equal_approx(stats.get_final_energy_cost(), energy_plain * 0.96), "Aguante x2: −4% de coste por golpe")
	_set_level("energy_max", 0)
	_set_level("damage", 5)
	stats._set_choice("damage", 5, "damage_impulse")
	stats.invalidate_stat_cache()
	stats.reset_round_milestones()
	_check(is_zero_approx(stats.milestone_take_impulse()), "Impulso no actúa antes de romper un cubo")
	stats.milestone_on_gummy_produced(false)
	_check(is_equal_approx(stats.milestone_take_impulse(), 0.05) and is_zero_approx(stats.milestone_take_impulse()), "Impulso: el siguiente golpe tras romper hace +5% una sola vez")
	_set_level("damage", 0)
	_set_level("energy_max", 10)
	stats._set_choice("energy_max", 5, "energy_wind")
	stats._set_choice("energy_max", 10, "energy_wind")
	stats.invalidate_stat_cache()
	stats.reset_round_milestones()
	var winds: int = 0
	for attempt in 4:
		if stats.milestone_take_second_wind(5.0, 100.0) > 0.0:
			winds += 1
	_check(winds == 2 and stats.milestone_take_second_wind(50.0, 100.0) == 0.0, "Segundo aire II: dos veces por ronda y solo bajo el 20%")
	_set_level("energy_max", 0)
	_set_level("money", 5)
	stats._set_choice("money", 5, "money_bonus")
	stats.invalidate_stat_cache()
	game.start_new_run()
	stats.run_upgrade_levels["money"] = 5
	stats._set_choice("money", 5, "money_bonus")
	stats.invalidate_stat_cache()
	game.order_target = 100.0
	game.order_progress = 100.0
	var recipes: Script = load("res://src/models/catalogs/recipe_database.gd")
	var bear: RecipeData = recipes.get_recipe_data("bear_classic")
	var paid: float = game.register_gummy_produced(bear, 10.0, false)
	var plain_reward: float = 10.0 * stats.get_final_money_multiplier() * game.get_streak_multiplier()
	_check(is_equal_approx(paid, plain_reward * 1.05), "Monopolio: lo que supera la meta se paga +5%%")

	print("Mejoras del mercado: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)
