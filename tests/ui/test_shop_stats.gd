extends SceneTree
# Regresión de tiendas sin dependencias de addons.
# Ejecutar con un XDG_DATA_HOME aislado para no tocar la partida del jugador:
# XDG_DATA_HOME=/tmp/crazy-gummy-tests godot --headless --path . --script tests/ui/test_shop_stats.gd

var stats: Node
var save: Node
var game: Node
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

# Compra un nivel resolviendo la elección de especialización si el nivel la exige.
func _buy(upgrade_id: String) -> void:
	var tier: int = stats.run_upgrade_requires_choice(upgrade_id)
	var pick: String = stats.get_choice_offers(upgrade_id, tier)[0].id if tier > 0 else ""
	stats.buy_run_upgrade(upgrade_id, pick)

func _near(actual: float, expected: float, message: String) -> void:
	_check(absf(actual - expected) < 0.000000001, message + ": %s != %s" % [actual, expected])

func _reset() -> void:
	save.save_data["prestige_levels"] = {}
	game.run_equipped_tool = "tool_fists"
	stats.reset_run_stats()

func _run() -> void:
	stats = root.get_node("StatsManager")
	save = root.get_node("SaveManager")
	game = root.get_node("GameManager")
	# Estos checks cubren la matemática base por nivel: las especializaciones (cada 5 niveles) tienen su
	# propio test (tests/gameplay/test_run_upgrades.gd) y aquí se retiran para aislarla.
	stats._milestone_index = {}
	_reset()
	var market: Control = load("res://src/ui/modals/run_upgrade_modal.tscn").instantiate()
	root.add_child(market)
	var damage_preview: Dictionary = stats.preview_run_upgrade("damage")
	_check(str(damage_preview["text"]).contains("golpes") and int(damage_preview["after"]) <= int(damage_preview["before"]), "La vista previa muestra golpes antes → después")
	_near(stats.get_final_damage(), 5.0, "Daño inicial")
	for expected: float in [6.0, 7.0, 8.0, 9.0, 10.0, 10.6, 11.236, 11.91016]:
		_buy("damage")
		_near(stats.get_final_damage(), expected, "Mínimo solo debajo de 10 y precisión acumulada")
	_check(str(stats.preview_run_upgrade("luck")["text"]).begins_with("Jackpot 1.0% → 1.5%"), "Jackpot del mercado muestra el cambio en porcentaje")

	_reset()
	stats.card_damage_multiplier = 1.99
	stats.invalidate_stat_cache()
	_buy("damage")
	_near(stats.get_final_damage(), 10.95, "Compra que cruza el umbral")
	_buy("damage")
	_near(stats.get_final_damage(), 11.607, "Porcentaje tras cruzar el umbral")

	_reset()
	save.save_data["prestige_levels"] = {"experience": 8}
	stats.invalidate_stat_cache()
	_near(stats.get_final_damage(), 7.11121265723663, "Prestigio B1 sitúa el daño inicial por debajo del mínimo")
	_buy("damage")
	_near(stats.get_final_damage(), 8.11121265723663, "Bajo el mínimo el prestigio aplica +1, no el 6%")

	_reset()
	stats.card_damage_multiplier = 0.5
	stats.invalidate_stat_cache()
	_buy("damage")
	_near(stats.get_final_damage(), 3.5, "Mínimo exacto aun con modificadores")

	_reset()
	stats.card_money_multiplier = 2.513
	stats.card_energy_multiplier = 0.02513
	stats.card_launch_rate_multiplier = 2.513
	stats.invalidate_stat_cache()
	for key: String in ["money", "energy_max", "launch_rate"]:
		_buy(key)
	_near(stats.get_final_money_multiplier(), 2.6396552, "Dinero sobre valor real (Ritmo también paga)")
	_near(stats.get_final_max_energy(), 2.61352, "Resistencia sobre valor real")
	_near(stats.get_final_launch_rate(), 2.61352, "Frecuencia sobre valor real")
	for key: String in ["money", "energy_max", "launch_rate"]:
		_buy(key)
	_near(stats.get_final_money_multiplier(), 2.77269382208, "Dinero conserva decimales entre compras")
	_near(stats.get_final_max_energy(), 2.7180608, "Resistencia conserva decimales entre compras")
	_near(stats.get_final_launch_rate(), 2.7180608, "Frecuencia conserva decimales entre compras")

	_reset()
	_near(stats.get_final_jackpot_bonus(), 0.01, "Jackpot base del 1% sin mejoras")
	for expected: float in [0.0149175849277, 0.01967395224526, 0.02427438729461]:
		_buy("luck")
		_near(stats.get_final_jackpot_bonus(), expected, "Mercado suma con rendimientos decrecientes por nivel")
	stats.apply_card_upgrade("jackpot_test", "jackpot", 0.003)
	_near(stats.get_final_jackpot_bonus(), 0.02727438729461, "Jackpot conserva los bonos de comodines sin modificarlos")
	save.save_data["prestige_points"] = 10000.0
	for expected: float in [0.02977438729461, 0.03227438729461, 0.03477438729461]:
		_check(stats.buy_prestige_upgrade("good_fortune"), "Compra de Jackpot combinado")
		_near(stats.get_final_jackpot_bonus(), expected, "Base, mercado, prestigio y comodines se suman una sola vez")

	_reset()
	save.save_data["prestige_points"] = 10000.0
	var shop: Control = load("res://src/ui/modals/prestige_shop_modal.tscn").instantiate()
	root.add_child(shop)
	# Contaminar todas las estadísticas de la run y sus cachés antes de perder.
	for key: String in ["damage", "energy_max", "money", "luck", "launch_rate"]:
		_buy(key)
	stats.apply_card_upgrade("test", "multi", [
		{"type": "damage", "value": 1.0}, {"type": "energy_max", "value": 1.0},
		{"type": "money", "value": 1.0}, {"type": "jackpot", "value": 0.1},
		{"type": "launch_rate", "value": 1.0}
	])
	var tool_ids: Array[String] = stats.get_sorted_tool_ids()
	game.run_equipped_tool = tool_ids.back()
	stats.invalidate_stat_cache()
	stats.get_final_damage()
	stats.get_final_max_energy()
	stats.get_final_money_multiplier()
	stats.get_final_jackpot_bonus()
	stats.get_final_launch_rate()
	game.end_run_failed()
	shop.open_modal()
	var expected_base: Dictionary = {"experience": 5.0, "expert_hand": 100.0, "good_provider": 1.0, "good_fortune": 0.01, "launch_speed": 1.0}
	# B1: rendimientos decrecientes sin techo para Potencia, Resistencia y Ganancias.
	var expected_level_1: Dictionary = {"experience": 5.4, "expert_hand": 105.0, "good_provider": 1.06, "good_fortune": 0.0125, "launch_speed": 1.03}
	var expected_level_2: Dictionary = {"experience": 5.696440450636899, "expert_hand": 108.40896415253715, "good_provider": 1.1009075698304458, "good_fortune": 0.015, "launch_speed": 1.06}
	var base_labels: Dictionary = {"experience": "Potencia: 5.0", "expert_hand": "Resistencia: 100.0", "good_provider": "Ganancias: x1.0", "good_fortune": "Jackpot: 1.0%", "launch_speed": "Ritmo: 1.0 cubos/s"}
	var purchased_labels: Dictionary = {"experience": "Potencia: 5.4", "expert_hand": "Resistencia: 105.0", "good_provider": "Ganancias: x1.1", "good_fortune": "Jackpot: 1.3%", "launch_speed": "Ritmo: 1.0 cubos/s"}
	for key: String in expected_base:
		_near(stats.get_permanent_stat(key), expected_base[key], "Prestigio sin restos temporales: " + key)
		var card: Node = shop._upgrade_cards[key]
		var before_text: String = card.current_stat_label.text
		_check(before_text == base_labels[key], "Valor visual base tras perder: " + key)
		_check(stats.buy_prestige_upgrade(key), "Compra permanente: " + key)
		_near(stats.get_permanent_stat(key), expected_level_1[key], "Efecto permanente exacto: " + key)
		# Ritmo Veloz +3% en nivel 1 se redondea a "1.0": el texto recién cambia en nivel 2.
		if purchased_labels[key] != before_text:
			_check(card.current_stat_label.text != before_text, "Tarjeta actualizada en el mismo momento: " + key)
		_check(card.current_stat_label.text == purchased_labels[key], "Valor visual exacto tras comprar: " + key)
		_check(shop._upgrade_cards[key] == card, "Se actualiza la tarjeta existente: " + key)
		_check(stats.buy_prestige_upgrade(key), "Segunda compra permanente: " + key)
		_near(stats.get_permanent_stat(key), expected_level_2[key], "Porcentaje permanente repetido: " + key)

	game.start_new_run()
	_near(stats.get_final_damage(), stats.get_permanent_stat("experience"), "Nueva run coincide con daño mostrado en prestigio")
	_near(stats.get_final_max_energy(), stats.get_permanent_stat("expert_hand"), "Nueva run coincide con resistencia permanente")
	_near(stats.get_final_money_multiplier(), stats.get_permanent_stat("good_provider"), "Nueva run coincide con dinero permanente")
	_near(stats.get_final_jackpot_bonus(), stats.get_permanent_stat("good_fortune"), "Nueva run coincide con jackpot permanente")
	_near(stats.get_final_launch_rate(), stats.get_permanent_stat("launch_speed"), "Nueva run coincide con frecuencia permanente")
	# Las características de herramientas/cubos ya no incorporan coste ni jackpot.
	var expected_cost: float = stats.balance.base_energy_cost * stats.balance.resistance_cost_multiplier
	var expected_chance: float = stats.get_final_jackpot_bonus()
	for tool_id: String in stats.get_sorted_tool_ids():
		game.run_equipped_tool = tool_id
		stats.invalidate_stat_cache()
		_near(stats.get_final_energy_cost(), expected_cost * stats.tools_db[tool_id].energy_mult, "Coste global, salvo el rasgo Ligero: " + tool_id)
		_near(stats.get_final_jackpot_bonus(), expected_chance, "Cambiar arma no cambia el jackpot global")
	stats.apply_card_upgrade("cost_test", "energy_cost", -0.12, "Corte Eficiente")
	for tool_id: String in stats.get_sorted_tool_ids():
		game.run_equipped_tool = tool_id
		stats.invalidate_stat_cache()
		_near(stats.get_final_energy_cost(), expected_cost * 0.88 * stats.tools_db[tool_id].energy_mult, "La bonificación se aplica a todas las armas")
	shop.queue_free()
	market.queue_free()
	# Detener el sonido de derrota antes de cerrar el servidor de audio.
	for child: Node in root.get_node("SoundManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	await process_frame
	await process_frame
	print("Tiendas: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)
