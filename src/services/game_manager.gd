extends Node
# ============================================================================
# GameManager (Autoload / Singleton)
# ----------------------------------------------------------------------------
# Controla el estado de LA PARTIDA ACTUAL ("el negocio"): dinero de la
# partida, día actual, resistencia, y qué recetas y herramientas se han
# desbloqueado/equipado SOLO durante este negocio (se reinician si el negocio
# quiebra). Para el progreso PERMANENTE (prestigio, reputación, desbloqueos
# históricos) revisa SaveManager.gd en su lugar.
#
# La ronda dura como máximo get_round_time() (límite FIJO no mejorable): si
# se agota el tiempo, pasa lo mismo que si se agota la resistencia (se valida
# si se cumplió el objetivo). No existe mejora que lo modifique.
# Otros scripts escuchan las señales de aquí (money_changed, energy_changed,
# etc.) para actualizar la interfaz (HUD.gd) sin tener que consultar estas
# variables todo el tiempo.
# ============================================================================

signal money_changed(current_money: float)
signal order_progress_changed(progress: float, target: float)
signal order_completed(order_num: int)
# Se emite UNA sola vez al cruzar la cuota del día: a partir de ahí el resto del
# dinero del día es ganancia extra (fase de BONUS). Llega el bonus ya calculado
# (el dinero generado por encima de la cuota en ese instante).
signal order_goal_reached(bonus: float)
signal energy_changed(current_energy: float, max_energy: float)
signal round_time_changed(time_left: float)
signal run_started
signal run_ended(summary: Dictionary)
signal gummy_produced_event(recipe_data: RecipeData, reward: float, is_jackpot: bool)
signal run_tool_equipped(tool_id: String)
signal streak_changed(current_streak: int, multiplier: float)
signal streak_milestone(milestone: int)
signal streak_broken
# Comienza un día jugable (negocio nuevo o siguiente día).
signal day_started(day: int)
# La ronda se detiene o reanuda; Main congela la física al pausar.
signal round_active_changed(active: bool)

# Cuánto dinero hay que ganar para completar cada día/pedido (pedido 1, 2, 3...).
# NO es una tabla fija: los días son infinitos y la cuota se calcula con una
# fórmula geométrica sencilla (ver get_order_target_for). El día 1 es de regalo
# (objetivo $0: basta con terminar la ronda) y desde el día 2 la cuota arranca
# en balance.base_order_target y crece × order_target_growth por día,
# con una rampa que se acelera desde order_target_ramp_start. Cada día es alcanzable con la cubo/herramienta del día
# anterior y deja un excedente para comprar mejoras.
# Los valores de la cuota, la duración de la ronda (round_time_seconds) y el
# día de victoria (win_day) se editan VISUALMENTE en res://data/config/game_balance.tres
# (recurso BalanceData), igual que el resto del balance del juego.

# OBJETIVO DEL JUEGO: llegar a balance.win_day (día 100 por defecto). Al
# completarlo se muestran los créditos (con un "Continuar" para seguir
# haciendo récords). La cuota crece de forma geométrica: día 1 = $0 (regalo) y
# día N = base × growth^(N-2). Como el juego es de días infinitos, no existe
# una tabla: la fórmula cubre todos los días.

# Estados posibles de la partida: qué pantalla/momento del flujo estamos.
enum GameState {
	MENU,
	PLAYING,
	ORDER_CLEARED_CARD_SELECT,
	RUN_UPGRADES_OPEN,
	STATS_OPEN,
	RESULTS
}

var current_state: GameState = GameState.MENU

# --- Estado del negocio actual (se resetea en start_new_run) ---
var current_order: int = 1        # Pedido/día actual (1, 2, 3...)
var order_target: float = 0.0                      # Dinero necesario para completar el pedido actual
var order_progress: float = 0.0   # Dinero ganado hasta ahora en este pedido
# La cuota del día ya se ha alcanzado AL MENOS una vez en esta ronda. Desde ese
# momento todo el dinero que se genere es ganancia extra (BONUS). Se reinicia en
# cada día nuevo (advance_to_next_order) y en cada negocio (start_new_run).
var daily_goal_reached: bool = false
var run_money: float = 0.0        # Dinero disponible para gastar en la tienda (se resetea cada negocio)

var total_money_generated_run: float = 0.0
var total_gummies_produced_run: int = 0
var total_jackpots_run: int = 0
var total_golden_gummies_run: int = 0
var completed_orders_run: int = 0
var _run_has_ended: bool = true

# Duración máxima de cada ronda en segundos (balance.round_time_seconds,
# editable en res://data/config/game_balance.tres). Es un límite FIJO: no depende de
# mejoras (no se puede mejorar), solo se rellena en start_new_run/advance_to_next_order.
func get_round_time() -> float:
	return maxf(20.0, StatsManager.balance.round_time_seconds + StatsManager.day_effect("time") + StatsManager.milestone_sum("round_time"))

# Día en el que el juego se considera completado (se muestran los créditos).
# Editable en res://data/config/game_balance.tres (campo win_day).
func get_win_day() -> int:
	return int(StatsManager.balance.win_day)

# --- Mercado y pedidos especiales (se guardan con el negocio) ----------------
const BASE_RECIPE_SLOTS: int = 3
const BASE_OFFERS: int = 3
var run_seed: int = 0
var run_id: String = ""
# Fase explícita para recuperar selección/créditos sin saltarlos ni cobrar dos veces.
var checkpoint_phase: String = "playing"
var pending_card_ids: Array[String] = []
var tax_paid_day: int = 0
var specialty_counts: Dictionary = {}
# Días que se saltarán al abrir el próximo (oferta rara de calendario) y último día en que se compró una.
var pending_skip_days: int = 0
var last_skip_purchase_day: int = 0
const HOLIDAY_CHANCE: float = 0.15
const HOLIDAY_COOLDOWN_DAYS: int = 8
var run_play_seconds: float = 0.0
var recovered_time_today: float = 0.0
const MAX_RECOVERED_TIME: float = 10.0
# Recetas que el lanzador usa de verdad (máximo get_recipe_slots()).
var run_active_recipes: Array[String] = ["bear_classic"]
var shop_offers: Array[Dictionary] = [] # {"id": String, "sold": bool}
var shop_day: int = 0
var shop_rerolls: int = 0
var reserved_offer: String = ""
var pending_boosts: Array[String] = []
var card_rerolls_today: int = 0
var free_candies_used: int = 0
var _offer_rng := RandomNumberGenerator.new()

# Estado de la ronda actual: activa mientras se está jugando el día.
var is_round_active: bool = false:
	set(value):
		if value == is_round_active:
			return
		is_round_active = value
		round_active_changed.emit(value)
var current_energy: float = 100.0
var round_time_left: float = 0.0

func _process(delta: float) -> void:
	if not is_round_active or current_state != GameState.PLAYING:
		return
	run_play_seconds += delta
	round_time_left = maxf(0.0, round_time_left - delta)
	emit_signal("round_time_changed", round_time_left)
	if round_time_left <= 0.0:
		_end_round_and_validate()

# Recipes/tools bought during the current run only - reset on start_new_run(), like run upgrades and cards
var run_unlocked_recipes: Array[String] = ["bear_classic"]
var run_unlocked_tools: Array[String] = ["tool_fists"]
var run_equipped_tool: String = "tool_fists"

# ----------------------------------------------------------------------------
# RACHA DE GOMITAS (identificadores históricos conservados)
# ----------------------------------------------------------------------------
# La racha sube de 1 por cada gomita producida y se REINICIA a 0 si el jugador
# toca una caramelo endurecido/obstáculo. El multiplicador de monedas aplicado corresponde
# al último hito alcanzado de STREAK_MILESTONES; desde 1000 crece por millares.
var current_streak: int = 0
# Caché del multiplicador del mayor hito de racha alcanzado: se recalcula SOLO
# al CAMBIAR la racha (ver _refresh_streak_multiplier), para que
# get_streak_multiplier() haga O(1) en el hot path de cada golpe.
var _streak_mult: float = 1.0

# --- Tracking de logros por día/negocio (se resetea) -----------------------
var _candies_hit_this_day: int = 0
# True cuando la "primera caramelo endurecido gratis" del día ya se consumió (ver comodín
# raro first_candy_free). Se resetea al empezar cada día.
var _first_candy_consumed_this_day: bool = false
var _crits_this_day: int = 0
var _golden_gummies_this_day: int = 0
var _normal_gummies_this_day: int = 0
var _recipes_this_day_set: Dictionary = {}
var _upgrades_bought_this_run: int = 0
var _fists_productions_this_run: int = 0
# Prestigio (reputación) ganado durante ESTE negocio: 1 ⭐ por día + bonus de
# comodines ACTIVOS. Se acumula en _on_day_completed y se muestra en el
# resumen final SIN sumarse de nuevo (ya se añadió a SaveManager día a día).
var prestige_earned_this_run: float = 0.0
# "Hachero Total": se marca al cambiar de herramienta y se evalúa al completar el día
# (la ventana cubre también la tienda entre días: ver _on_day_completed).
var _tool_changed_this_day: bool = false

# Hitos de racha -> multiplicador de monedas. La racha empieza a otorgar
# multiplicador a partir de 10 cubos consecutivas; el multiplicador activo es
# el del mayor hito alcanzado (ver get_streak_multiplier). A partir de 1000,
# cada 1000 cubos adicionales suma +1.00 al multiplicador (2000 → ×3.50,
# 3000 → ×4.50...). NO existen incrementos intermedios fuera de estos hitos.
const STREAK_MILESTONES: Dictionary = {
	10: 1.10,
	50: 1.20,
	100: 1.30,
	250: 1.50,
	500: 2.00,
	1000: 2.50,
}

# Multiplicador según el número de cubos consecutivas procesadas: el del mayor
# hito alcanzado MÁS el bonus ADITIVO acumulado por comodines de racha.
func get_streak_multiplier() -> float:
	return maxf(_streak_mult, 1.0) + StatsManager.get_streak_bonus()

# Recalcula _streak_mult recorriendo los hitos de racha. Solo se llama cuando
# cambia la racha (incremento, ruptura o reseteo de día), no en cada golpe.
func _refresh_streak_multiplier() -> void:
	var mult: float = 1.0
	for m in STREAK_MILESTONES:
		if current_streak >= int(m):
			mult = STREAK_MILESTONES[m]
	# A partir del último hito (1000), cada 1000 cubos adicionales suma +1.00.
	var last_m: int = 1000
	if current_streak >= last_m:
		var bands: int = int((current_streak - last_m) / 1000)
		mult = float(STREAK_MILESTONES[1000]) + float(bands) * 1.0
	_streak_mult = mult

# Incrementa la racha al procesar una cubo (llamado desde register_gummy_produced).
func _increment_streak() -> void:
	var next_streak: int = current_streak + 1
	# Es un hito si está en la tabla fija (10..500 en el rango 1000) o si es un
	# múltiplo de 1000 por encima del último hito (2000, 3000...).
	var reached_milestone: bool = STREAK_MILESTONES.has(next_streak) or (next_streak > 1000 and next_streak % 1000 == 0)
	current_streak = next_streak
	_refresh_streak_multiplier()
	var mult: float = get_streak_multiplier()
	emit_signal("streak_changed", current_streak, mult)
	if reached_milestone:
		emit_signal("streak_milestone", next_streak)
	if current_streak > AchievementManager.get_metric("max_streak"):
		AchievementManager.set_metric("max_streak", current_streak)
	if current_streak == 15:
		AchievementManager.set_flag("blind_streak")

# Reinicia la racha a 0 y el multiplicador a x1.00 (al tocar una caramelo endurecido).
func break_streak() -> void:
	if current_streak != 0:
		current_streak = 0
		_refresh_streak_multiplier()
		emit_signal("streak_changed", 0, 1.0)
		emit_signal("streak_broken")
		AchievementManager.record_metric("streak_broke", 1)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func get_order_target_for(order_num: int) -> float:
	# Día 1 es de regalo: objetivo $0, se completa con terminar la ronda.
	# Desde el día 2 la cuota arranca en balance.base_order_target y crece
	# × order_target_growth por día:
	# día N = base_order_target × order_target_growth^(N-2).
	if order_num <= 1:
		return 0.0
	var balance: BalanceData = StatsManager.balance
	var base: float = StatsManager.get_base_order_target(order_num)
	var modifier: Dictionary = get_modifier_for(order_num)
	var rule_factor: float = 1.0 + float(modifier.get("effects", {}).get("target", 0.0))
	if order_num == current_order and not StatsManager.day_effects.is_empty():
		rule_factor = maxf(0.3, 1.0 + StatsManager.day_effect("target"))
	elif order_num == current_order + 1:
		for offer_id: String in pending_boosts:
			rule_factor += float(ShopOffers.find(offer_id).get("effects", {}).get("target", 0.0))
	rule_factor = maxf(0.3, rule_factor)
	return minf(balance.numeric_limit, base * StatsManager.get_order_target_multiplier() * rule_factor)

# Dinero generado por encima de la cuota del día: la ganancia extra (BONUS) que
# se lleva el jugador si sigue cortando cubo después de cumplir el objetivo.
# Caramelos gratis de hoy (comodín "Pie Firme" y guante de las ofertas).
func use_free_candy() -> bool:
	var allowance: int = (1 if StatsManager.has_first_candy_free() else 0) + int(StatsManager.day_effect("candy_free"))
	if free_candies_used >= allowance:
		return false
	free_candies_used += 1
	_first_candy_consumed_this_day = true
	return true

# --- Pedidos especiales -------------------------------------------------------
func get_modifier_for(day: int) -> Dictionary:
	return DayOrders.for_day(day, run_seed)

# Aplica lo comprado para hoy y la regla del pedido, antes de fijar meta y barras.
func _apply_day_effects() -> void:
	var effects: Dictionary = {}
	var sources: Array = []
	for offer_id: String in pending_boosts:
		sources.append(ShopOffers.find(offer_id).get("effects", {}))
	sources.append(get_modifier_for(current_order).get("effects", {}))
	for source: Dictionary in sources:
		for key: String in source:
			# Los seguros no se suman: se conserva el umbral más favorable.
			if key == "insurance":
				effects[key] = minf(float(effects.get(key, 1.0)), clampf(float(source[key]), 0.1, 1.0))
			else:
				effects[key] = float(effects.get(key, 0.0)) + float(source[key])
	pending_boosts.clear()
	StatsManager.set_day_effects(effects)

# --- Ofertas ---------------------------------------------------------------
func get_offer_count() -> int:
	return BASE_OFFERS + (1 if StatsManager.has_perk("perk_carreta") else 0)

# Una tanda por mercado: reabrirlo o continuar una partida no la cambia.
func prepare_shop() -> void:
	if shop_day == current_order and not shop_offers.is_empty():
		return
	shop_day = current_order
	shop_rerolls = 0
	_roll_offers([])

func _roll_offers(excluded: Array) -> void:
	shop_offers.clear()
	var count: int = get_offer_count()
	var owned: Dictionary = get_owned_offer_counts()
	if not reserved_offer.is_empty() and not ShopOffers.is_available(reserved_offer, current_order + 1, owned):
		reserved_offer = ""
	if not reserved_offer.is_empty():
		shop_offers.append({"id": reserved_offer, "sold": false})
		excluded = excluded + [reserved_offer]
		count -= 1
	for offer_id: String in ShopOffers.roll(count, _offer_rng, excluded, current_order + 1, owned):
		shop_offers.append({"id": offer_id, "sold": false})
	# Oferta rara de calendario: decidida por semilla y día, así que cambiar ofertas no la «pesca».
	var holiday_id: String = holiday_offer_for(current_order + 1)
	if not holiday_id.is_empty() and shop_offers.size() >= 2 and not shop_offers.any(func(entry: Dictionary) -> bool: return entry["id"] == holiday_id):
		var slot: int = shop_offers.size() - 1
		if shop_offers[slot]["id"] == reserved_offer:
			slot -= 1
		shop_offers[slot] = {"id": holiday_id, "sold": false}

func get_offer_price(offer_id: String) -> float:
	var factor: float = float(ShopOffers.find(offer_id).get("price", 1.0))
	return StatsManager.purchase_cost(maxf(2.0, ceilf(get_order_target_for(current_order + 1) * factor)))

func get_reroll_price() -> float:
	if shop_rerolls == 0 and StatsManager.has_perk("perk_regateo"):
		return 0.0
	var paid: int = shop_rerolls - (1 if StatsManager.has_perk("perk_regateo") else 0)
	return StatsManager.purchase_cost(maxf(2.0, ceilf(get_order_target_for(current_order + 1) * 0.12)) * pow(2.0, maxi(paid, 0)))

func reroll_offers() -> bool:
	if not spend_run_money(get_reroll_price()):
		return false
	var current: Array = []
	for offer: Dictionary in shop_offers:
		current.append(offer["id"])
	shop_rerolls += 1
	_roll_offers(current)
	return true

# La oferta reservada vuelve a aparecer en el siguiente mercado (solo una).
func toggle_reserved_offer(offer_id: String) -> void:
	if not ShopOffers.is_available(offer_id, current_order + 1, get_owned_offer_counts()):
		return
	reserved_offer = "" if reserved_offer == offer_id else offer_id

# Oferta de calendario del día (o ""): requiere la ventaja «Calendario de feriados», pasar del día 8,
# no tener otra pendiente ni haber comprado una hace poco, y que el salto no cruce el día de victoria.
func holiday_offer_for(day: int) -> String:
	if not StatsManager.has_perk("perk_calendario") or pending_skip_days > 0 or day < 8:
		return ""
	if last_skip_purchase_day > 0 and day - last_skip_purchase_day < HOLIDAY_COOLDOWN_DAYS:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|holiday|%d" % [run_seed, day])
	if rng.randf() >= HOLIDAY_CHANCE:
		return ""
	var options: Array[String] = []
	for offer: Dictionary in ShopOffers.HOLIDAYS:
		var skip: int = int(offer["effects"]["skip_days"])
		if day + skip < get_win_day() or day > get_win_day():
			options.append(str(offer["id"]))
	return "" if options.is_empty() else options[rng.randi_range(0, options.size() - 1)]

func get_owned_offer_counts() -> Dictionary:
	var owned: Dictionary = specialty_counts.duplicate()
	for offer_id: String in pending_boosts:
		owned[offer_id] = int(owned.get(offer_id, 0)) + 1
	return owned

func buy_offer(index: int) -> bool:
	if index < 0 or index >= shop_offers.size() or shop_offers[index]["sold"]:
		return false
	var offer_id: String = shop_offers[index]["id"]
	if not ShopOffers.is_available(offer_id, current_order + 1, get_owned_offer_counts()):
		return false
	if ShopOffers.kind_of(offer_id) == "holiday" and pending_skip_days > 0:
		return false
	if not spend_run_money(get_offer_price(offer_id)):
		return false
	shop_offers[index]["sold"] = true
	if reserved_offer == offer_id:
		reserved_offer = ""
	match ShopOffers.kind_of(offer_id):
		"holiday":
			pending_skip_days += int(ShopOffers.find(offer_id)["effects"]["skip_days"])
			last_skip_purchase_day = current_order + 1
		"boost":
			pending_boosts.append(offer_id)
		_:
			specialty_counts[offer_id] = int(specialty_counts.get(offer_id, 0)) + 1
			for effect: Array in ShopOffers.find(offer_id)["effects"]:
				StatsManager.apply_run_effect(str(effect[0]), float(effect[1]))
	AchievementManager.record_metric("offers_bought", 1)
	return true

# --- Mejoras del mercado --------------------------------------------------------
# Compra una mejora: valida el tope y la elección, cobra y sube el nivel. Si la compra lleva la
# mejora a un nivel de elección (cada cinco niveles) hace falta `choice_id` (una de las opciones ofrecidas);
# sin ella no cobra ni sube de nivel.
func try_buy_run_upgrade(upgrade_id: String, choice_id: String = "") -> bool:
	if StatsManager.is_run_upgrade_maxed(upgrade_id):
		return false
	if StatsManager.run_upgrade_requires_choice(upgrade_id) > 0 and choice_id.is_empty():
		return false
	var cost: float = StatsManager.get_run_upgrade_cost(upgrade_id)
	if cost < 0.0 or run_money < cost:
		return false
	var tier: int = StatsManager.run_upgrade_requires_choice(upgrade_id)
	if tier > 0:
		var offered: bool = false
		for offer: RunUpgradeMilestone in StatsManager.get_choice_offers(upgrade_id, tier):
			offered = offered or offer.id == choice_id
		if not offered:
			return false
	spend_run_money(cost)
	return StatsManager.buy_run_upgrade(upgrade_id, choice_id)

# --- Comodines ----------------------------------------------------------------
func get_card_reroll_price() -> float:
	if card_rerolls_today == 0 and StatsManager.has_perk("perk_baraja"):
		return 0.0
	var paid: int = card_rerolls_today - (1 if StatsManager.has_perk("perk_baraja") else 0)
	return StatsManager.purchase_cost(maxf(3.0, ceilf(get_order_target_for(current_order + 1) * 0.20)) * pow(2.0, maxi(paid, 0)))

# --- Recetario ----------------------------------------------------------------
func get_recipe_slots() -> int:
	return BASE_RECIPE_SLOTS + (1 if StatsManager.has_perk("perk_recetario") else 0)

func is_recipe_active(recipe_id: String) -> bool:
	return recipe_id in run_active_recipes

# Siempre queda al menos una receta en producción.
func toggle_recipe_active(recipe_id: String) -> bool:
	if not is_recipe_unlocked_this_run(recipe_id):
		return false
	if recipe_id in run_active_recipes:
		if run_active_recipes.size() <= 1:
			return false
		run_active_recipes.erase(recipe_id)
	elif run_active_recipes.size() < get_recipe_slots():
		run_active_recipes.append(recipe_id)
	else:
		return false
	return true

# Una receta recién comprada entra en producción; si no cabe, sale la más antigua.
func _activate_new_recipe(recipe_id: String) -> void:
	run_active_recipes.append(recipe_id)
	var order: Array[String] = RecipeDatabase.get_sorted_recipe_ids()
	while run_active_recipes.size() > get_recipe_slots():
		var weakest: String = run_active_recipes[0]
		for id: String in run_active_recipes:
			if order.find(id) < order.find(weakest):
				weakest = id
		run_active_recipes.erase(weakest)

func get_order_bonus() -> float:
	return maxf(0.0, order_progress - order_target)

# Empieza un negocio nuevo desde cero: reinicia dinero, pedido, energía y
# TAMBIÉN las cubos/herramientas desbloqueadas de la partida anterior (solo el
# progreso permanente en SaveManager sobrevive a esto).
func start_new_run() -> void:
	StatsManager.reset_run_stats()
	run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	checkpoint_phase = "playing"
	pending_card_ids.clear()
	tax_paid_day = 0
	specialty_counts.clear()
	pending_skip_days = 0
	last_skip_purchase_day = 0
	run_play_seconds = 0.0
	recovered_time_today = 0.0
	_offer_rng.randomize()
	run_seed = randi() % 100000
	shop_offers.clear()
	shop_day = 0
	shop_rerolls = 0
	reserved_offer = ""
	pending_boosts.clear()
	card_rerolls_today = 0
	free_candies_used = 0
	run_active_recipes = ["bear_classic"]
	_run_has_ended = false
	completed_orders_run = 0
	current_order = 1
	order_target = get_order_target_for(current_order)
	order_progress = 0.0
	daily_goal_reached = false
	run_money = 0.0
	total_money_generated_run = 0.0
	total_gummies_produced_run = 0
	total_jackpots_run = 0
	total_golden_gummies_run = 0
	current_energy = StatsManager.get_final_max_energy()
	current_state = GameState.PLAYING
	run_unlocked_recipes = ["bear_classic"]
	run_unlocked_tools = ["tool_fists"]
	run_equipped_tool = "tool_fists"
	if StatsManager.has_perk("perk_kit"):
		run_unlocked_tools.append("tool_confectioner_knife")
		run_equipped_tool = "tool_confectioner_knife"
	StatsManager.invalidate_stat_cache()
	current_energy = StatsManager.get_final_max_energy()
	current_streak = 0
	_refresh_streak_multiplier()
	_candies_hit_this_day = 0
	_first_candy_consumed_this_day = false
	_crits_this_day = 0
	_golden_gummies_this_day = 0
	_normal_gummies_this_day = 0
	_recipes_this_day_set = {}
	_upgrades_bought_this_run = 0
	_fists_productions_this_run = 0
	prestige_earned_this_run = 0.0
	_tool_changed_this_day = false
	emit_signal("streak_changed", 0, 1.0)
	emit_signal("run_tool_equipped", run_equipped_tool)
	SaveManager.record_day_started()
	# Un negocio nuevo no puede continuar la partida guardada anterior.
	SaveManager.clear_active_run()
	
	round_time_left = get_round_time()
	emit_signal("round_time_changed", round_time_left)
	emit_signal("run_started")
	emit_signal("money_changed", run_money)
	emit_signal("order_progress_changed", order_progress, order_target)
	emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())

	StatsManager.reset_round_milestones()
	is_round_active = true
	day_started.emit(current_order)

func pause_turn() -> void:
	is_round_active = false

func resume_turn() -> void:
	if current_state == GameState.PLAYING:
		is_round_active = true

# Segundo/Tercer aire (hitos de Resistencia): recupera resistencia al bajar del umbral.
func _try_second_wind() -> bool:
	var max_energy: float = StatsManager.get_final_max_energy()
	var heal: float = StatsManager.milestone_take_second_wind(current_energy, max_energy)
	if heal <= 0.0:
		return false
	current_energy = minf(max_energy, current_energy + heal)
	emit_signal("energy_changed", current_energy, max_energy)
	SoundManager.play_event("action_success")
	return true

func consume_energy(amount: float) -> bool:
	if current_energy < amount:
		if _try_second_wind():
			return false
		current_energy = 0.0
		emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())
		_end_round_and_validate()
		return false

	current_energy -= amount
	_try_second_wind()
	emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())
	if current_energy <= 0.0:
		_end_round_and_validate()
	return true

# Penalización por golpear un obstáculo (caramelo endurecido...): resta una fracción de la
# resistencia MÁXIMA. Devuelve cuánta resistencia se perdió realmente.
func penalize_resistance() -> float:
	var penalty: float = StatsManager.get_obstacle_resistance_penalty()
	var previous: float = current_energy
	current_energy = maxf(0.0, current_energy - penalty)
	_try_second_wind()
	emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())
	if previous > 0.0 and current_energy <= 0.0:
		_end_round_and_validate()
	return previous - current_energy

# Se llama cada vez que un jugador corta una cubo con éxito. Calcula la
# recompensa final (aplicando el multiplicador de dinero) y actualiza el
# progreso del pedido y el dinero disponible en la tienda.
func register_gummy_produced(recipe_data: RecipeData, base_reward: float, is_jackpot: bool, is_golden: bool = false) -> float:
	_increment_streak()
	if recipe_data != null:
		for extra in int(RecipeTraits.value(recipe_data.id, "streak")):
			_increment_streak()
		_apply_break_perks(recipe_data.id)
	var streak_mult: float = get_streak_multiplier()
	var final_reward: float = base_reward * StatsManager.get_final_money_multiplier() * streak_mult
	# Monopolio (Maestría de Negociación): la parte de este premio que supera la meta (el Bonus) se paga extra.
	var bonus_extra: float = StatsManager.milestone_sum("bonus_mult")
	if bonus_extra > 0.0:
		var excess: float = clampf(order_progress + final_reward - maxf(order_target, order_progress), 0.0, final_reward)
		final_reward += excess * bonus_extra
	StatsManager.milestone_on_gummy_produced(is_golden)
	var target_unreached: bool = order_progress < order_target
	run_money += final_reward
	order_progress += final_reward
	# Logro "Rápido y Furioso": ALCANZAR la cuota del día faltando 5s o menos.
	if target_unreached and order_progress >= order_target and round_time_left <= 5.0:
		AchievementManager.set_flag("beat_day_rushed")
	# Fin de la fase de "llegar a la cuota": a partir de aquí todo el dinero del
	# día es ganancia extra. Se avisa UNA sola vez por día. El "> 0" cubre el día
	# 1, cuya cuota es $0 y por tanto ya está "cumplida" antes de procesar nada:
	# el bonus empieza con la primera cubo.
	if not daily_goal_reached and order_progress > 0.0 and order_progress >= order_target:
		daily_goal_reached = true
		emit_signal("order_goal_reached", get_order_bonus())
	total_money_generated_run += final_reward
	total_gummies_produced_run += 1
	if is_jackpot:
		total_jackpots_run += 1
	if is_golden:
		total_golden_gummies_run += 1

	# Logros: métricas globales y por cubo.
	AchievementManager.record_metric("gummies_produced", 1)
	AchievementManager.record_metric("money_total", final_reward)
	var recipe_id: String = str(recipe_data.id) if recipe_data else ""
	if recipe_id != "":
		AchievementManager.record_metric("produced_" + recipe_id, 1)
		_recipes_this_day_set[recipe_id] = true
	if is_jackpot:
		AchievementManager.record_metric("jackpots", 1)
		if is_golden:
			AchievementManager.set_flag("golden_jackpot")
	# "Dulce Contraste": dorada y normal en el mismo día, en cualquier orden.
	if is_golden:
		AchievementManager.record_metric("golden_gummies", 1)
		_golden_gummies_this_day += 1
		if _golden_gummies_this_day >= 2:
			AchievementManager.set_metric("golden_gummies_in_one_day", 2)
		if _normal_gummies_this_day > 0:
			AchievementManager.set_flag("golden_and_normal_day")
	else:
		_normal_gummies_this_day += 1
		if _golden_gummies_this_day > 0:
			AchievementManager.set_flag("golden_and_normal_day")
	# Logro "Origen": producir 100 gomitas con los Puños en este negocio.
	if run_equipped_tool == "tool_fists":
		_fists_productions_this_run += 1
		if _fists_productions_this_run >= 100:
			AchievementManager.set_flag("produced_with_fists")

	emit_signal("money_changed", run_money)
	emit_signal("order_progress_changed", order_progress, order_target)
	emit_signal("gummy_produced_event", recipe_data, final_reward, is_jackpot)

	return final_reward

# Doble o nada (Suerte): un Jackpot que se repite paga otra vez su premio base. No cuenta como otra gomita.
func pay_repeat_reward(base_reward: float) -> float:
	var reward: float = base_reward * StatsManager.get_final_money_multiplier() * get_streak_multiplier()
	run_money += reward
	order_progress += reward
	total_money_generated_run += reward
	AchievementManager.record_metric("money_total", reward)
	if not daily_goal_reached and order_progress > 0.0 and order_progress >= order_target:
		daily_goal_reached = true
		emit_signal("order_goal_reached", get_order_bonus())
	emit_signal("money_changed", run_money)
	emit_signal("order_progress_changed", order_progress, order_target)
	return reward

# Rasgos que devuelven tiempo o resistencia al romper un cubo.
func _apply_break_perks(recipe_id: String) -> void:
	if not is_round_active:
		return
	var time_bonus: float = RecipeTraits.value(recipe_id, "time")
	if time_bonus > 0.0:
		var recovered: float = minf(time_bonus, maxf(0.0, MAX_RECOVERED_TIME - recovered_time_today))
		recovered = minf(recovered, maxf(0.0, get_round_time() - round_time_left))
		recovered_time_today += recovered
		round_time_left += recovered
		emit_signal("round_time_changed", round_time_left)
	var energy_bonus: float = RecipeTraits.value(recipe_id, "energy") + StatsManager.get_equipped_tool_data().energy_on_break + StatsManager.milestone_sum("energy_on_break")
	if energy_bonus > 0.0:
		current_energy = minf(StatsManager.get_final_max_energy(), current_energy + energy_bonus)
		emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())

func spend_run_money(amount: float) -> bool:
	if is_finite(amount) and amount >= 0.0 and run_money >= amount:
		run_money -= amount
		emit_signal("money_changed", run_money)
		return true
	return false

# --- Cubos y herramientas desbloqueadas SOLO en este negocio ---
# (se pierden al quebrar; ver run_unlocked_recipes/run_unlocked_tools arriba)
func is_recipe_unlocked_this_run(recipe_id: String) -> bool:
	return recipe_id in run_unlocked_recipes

func unlock_recipe_this_run(recipe_id: String) -> void:
	if not (recipe_id in run_unlocked_recipes):
		run_unlocked_recipes.append(recipe_id)
		_activate_new_recipe(recipe_id)
		SaveManager.unlock_recipe(recipe_id) # keeps lifetime discovery record for Progress stats
		AchievementManager.set_metric("recipes_unlocked", SaveManager.get_unlocked_recipes().size())

# --- Progresión secuencial de las tiendas -------------------------------------
# Lo ya comprado permanece disponible. De lo que falta solo se puede comprar el
# PRIMERO de la lista; todo lo posterior sigue bloqueado. Así nunca hay dos o tres
# elementos nuevos abiertos a la vez, ni siquiera con partidas guardadas que
# tengan huecos (compras antiguas con salto).
func get_next_recipe_id() -> String:
	for recipe_id: String in RecipeDatabase.get_sorted_recipe_ids():
		if not is_recipe_unlocked_this_run(recipe_id):
			return recipe_id
	return ""

func is_recipe_available(recipe_id: String) -> bool:
	return recipe_id == get_next_recipe_id()

func get_next_tool_id() -> String:
	for tool_id: String in StatsManager.get_sorted_tool_ids():
		if not is_tool_unlocked_this_run(tool_id):
			return tool_id
	return ""

func is_tool_available(tool_id: String) -> bool:
	return tool_id == get_next_tool_id()

func is_tool_unlocked_this_run(tool_id: String) -> bool:
	return tool_id in run_unlocked_tools

func unlock_tool_this_run(tool_id: String) -> void:
	if not (tool_id in run_unlocked_tools):
		run_unlocked_tools.append(tool_id)
		SaveManager.unlock_tool(tool_id) # keeps lifetime discovery record for Progress stats
		AchievementManager.set_metric("tools_owned", SaveManager.get_unlocked_tools().size())

func set_equipped_tool_this_run(tool_id: String) -> void:
	# Equipar el MISMO herramienta no cuenta como cambio para "Hachero Total".
	if tool_id != run_equipped_tool:
		_tool_changed_this_day = true
	run_equipped_tool = tool_id
	StatsManager.invalidate_stat_cache()
	if tool_id == "tool_crazy_hammer":
		AchievementManager.set_flag("equipped_crazy_hammer")
	emit_signal("run_tool_equipped", tool_id)

func _end_round_and_validate() -> void:
	if _run_has_ended or current_state != GameState.PLAYING:
		return
	is_round_active = false
	# Seguro de pedido: quedarse cerca basta; el impuesto es lo conseguido.
	var insurance: float = StatsManager.day_effect("insurance")
	if insurance > 0.0 and order_progress < order_target and order_progress >= order_target * insurance:
		order_target = order_progress
	if order_progress >= order_target:
		# Objective met - round won, continue to comodines/shop
		current_state = GameState.ORDER_CLEARED_CARD_SELECT
		SoundManager.play_event("day_complete")
		_on_day_completed()
		emit_signal("order_completed", current_order)
	else:
		# Objective not met - round lost, business ends
		end_run_failed()

# Registra los logros ligados a completar un día (días, perfecto, estilo).
func _on_day_completed() -> void:
	# El día actual ya está completo incluso antes de continuar al siguiente.
	completed_orders_run = maxi(completed_orders_run, current_order)
	checkpoint_phase = "credits" if current_order == get_win_day() else "cards"
	if run_id.is_empty():
		run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	if int(SaveManager.save_data.get("run_settlements", {}).get(run_id, 0)) >= current_order:
		return
	# Se genera 1 ⭐ de reputación por cada día completado (economía prestigio).
	# Solo los comodines ACTIVOS pueden aumentar la reputación diaria (+bonus);
	# el final del negocio NO vuelve a otorgar puntos (ver end_run_failed).
	var day_prestige: float = 0.20 + 0.03 * float(mini(current_order, 100) - 1) + 0.004 * float(maxi(current_order - 100, 0)) + StatsManager.get_prestige_per_day_bonus()
	if DayOrders.is_special(current_order):
		day_prestige += DayOrders.reputation_reward(current_order)
		AchievementManager.record_metric("special_orders", 1)
	prestige_earned_this_run += day_prestige
	if not SaveManager.settle_day(run_id, current_order, day_prestige, capture_run_state()):
		prestige_earned_this_run -= day_prestige
		push_error("No se pudo confirmar el cierre del día; se conserva el guardado anterior")
		return
	AchievementManager.record_metric("prestige_earned", day_prestige)
	AchievementManager.set_metric("best_day", maxf(AchievementManager.get_metric("best_day"), current_order))
	AchievementManager.record_metric("days_completed_total", 1)
	if _candies_hit_this_day == 0:
		AchievementManager.record_metric("clean_days", 1)
	# Logros por herramienta equipada al completar el día.
	match run_equipped_tool:
		"tool_fists":
			AchievementManager.set_flag("day_with_fists")
		"tool_confectioner_knife":
			AchievementManager.set_flag("day_with_confectioner_knife")
		"tool_shredder_axe":
			AchievementManager.set_flag("day_with_shredder_axe")
		"tool_hydraulic_hammer":
			AchievementManager.set_flag("day_with_hydraulic_hammer")
		"tool_gummy_crusher":
			AchievementManager.set_flag("day_with_gummy_crusher")
		"tool_crazy_hammer":
			AchievementManager.set_flag("day_with_crazy_hammer")
	# Logros de día perfecto por estilo.
	# "Deuda Cero": terminar el día con la energía EXACTAMENTE en 0.
	if current_energy <= 0.0:
		AchievementManager.set_flag("day_finished_empty")
	if _bear_and_premium_worm_today():
		AchievementManager.set_flag("bear_and_premium_worm_day")
	# "Hachero Total": día completado sin cambiar de herramienta. La ventana va de fin
	# de día a fin de día, asi que cambiar en la tienda cuenta para el día que
	# empieza (por eso el reset es AQUÍ y no en advance_to_next_order).
	if not _tool_changed_this_day:
		AchievementManager.set_flag("day_unchanged_tool")
	_tool_changed_this_day = false
	# "Astuta Economía": superar un día (a partir del 2º, cuando la tienda ya
	# pudo usarse) sin haber comprado NINGUNA mejora del mercado en el negocio.
	if _upgrades_bought_this_run == 0 and current_order >= 2:
		AchievementManager.set_flag("no_prestige_spent_run")
	# Hitos de Negociación al cerrar el día: Cliente fiel (racha de días con excedente) y Ahorrador (interés).
	StatsManager.milestone_on_day_closed(order_progress, order_target)
	var interest: float = snappedf(StatsManager.milestone_interest(run_money, get_order_target_for(current_order + 1)), 0.01)
	if interest > 0.0:
		run_money += interest
		emit_signal("money_changed", run_money)
	SaveManager.save_active_run(capture_run_state())

func pay_day_tax_once() -> bool:
	if tax_paid_day == current_order:
		return true
	if not spend_run_money(order_target):
		return false
	tax_paid_day = current_order
	return true

func _bear_and_premium_worm_today() -> bool:
	return _recipes_this_day_set.has("bear_classic") and _recipes_this_day_set.has("worm_premium")

func advance_to_next_order() -> void:
	# Días libres comprados: pasan sin jugarse (sin meta, impuesto ni reputación) y cuentan como completados.
	for skipped in pending_skip_days:
		current_order += 1
		completed_orders_run = maxi(completed_orders_run, current_order)
		AchievementManager.record_metric("days_completed_total", 1)
	AchievementManager.set_metric("best_day", maxf(AchievementManager.get_metric("best_day"), completed_orders_run))
	pending_skip_days = 0
	current_order += 1
	checkpoint_phase = "playing"
	pending_card_ids.clear()
	recovered_time_today = 0.0
	card_rerolls_today = 0
	free_candies_used = 0
	_apply_day_effects()
	current_energy = StatsManager.get_final_max_energy()
	emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())
	if current_order > get_win_day():
		AchievementManager.set_flag("surpassed_day_100")
	order_target = get_order_target_for(current_order)
	order_progress = 0.0
	# Cada día arranca con la meta pendiente: el bonus vuelve a estar "por ganar".
	daily_goal_reached = false
	current_state = GameState.PLAYING
	_candies_hit_this_day = 0
	_first_candy_consumed_this_day = false
	_crits_this_day = 0
	_golden_gummies_this_day = 0
	_normal_gummies_this_day = 0
	_recipes_this_day_set = {}
	# La racha se reinicia a 0 al empezar cada día nuevo, A MENOS que el jugador
	# tenga un comodín mítico que la conserve entre días. La caramelo endurecido SIEMPRE la
	# rompe dentro del mismo día (ver SwipeController).
	if not StatsManager.has_streak_keep():
		current_streak = 0
		_refresh_streak_multiplier()
	emit_signal("streak_changed", current_streak, get_streak_multiplier())
	
	round_time_left = get_round_time()
	emit_signal("round_time_changed", round_time_left)
	emit_signal("order_progress_changed", order_progress, order_target)
	StatsManager.reset_round_milestones()
	is_round_active = true
	day_started.emit(current_order)

func end_run_failed() -> void:
	end_run("failed")

func has_won_run() -> bool:
	return completed_orders_run >= get_win_day()

# Todas las salidas registran una sola vez, incluida la salida desde créditos.
func end_run(reason: String = "quit") -> void:
	if _run_has_ended:
		return
	_run_has_ended = true
	# La run ha terminado de VERDAD (quiebra, renuncia o salida desde créditos):
	# la partida guardada pierde el derecho a continuarse.
	SaveManager.clear_active_run()
	is_round_active = false
	current_state = GameState.RESULTS
	var successful := has_won_run()
	if successful:
		SoundManager.play_event("run_success")
	elif reason == "failed":
		SoundManager.play_game_over()

	# La reputación de ESTE negocio ya se concedió día a día en _on_day_completed
	# (1 ⭐ por día + bonus de comodines activos): NO se vuelve a sumar aquí para
	# evitar duplicar los mismos puntos (antes esta fórmula los contaba 2×).
	var completed_orders_count: int = completed_orders_run
	var earned_prestige: float = prestige_earned_this_run

	SaveManager.record_run_stats(completed_orders_count, total_gummies_produced_run)

	# Logros ligados al final del negocio.
	if not successful and reason == "failed":
		AchievementManager.record_metric("runs_bankrupt", 1)
	AchievementManager.set_metric("run_money_total", maxf(AchievementManager.get_metric("run_money_total"), total_money_generated_run))

	# Por qué se perdió el día: la pantalla de resultados lo explica.
	var fail_reason: String = ""
	if reason == "failed":
		if order_progress >= order_target:
			fail_reason = "tax"
		else:
			fail_reason = "energy" if current_energy <= 0.0 else "time"

	var summary: Dictionary = {
		"run_id": run_id,
		"fail_reason": fail_reason,
		"missing_money": maxf(0.0, order_target - order_progress),
		"successful": successful,
		"end_reason": reason,
		"completed_orders": completed_orders_count,
		"money_generated": total_money_generated_run,
		"gummies_produced": total_gummies_produced_run,
		"jackpots": total_jackpots_run,
		"golden_gummies": total_golden_gummies_run,
		"best_order": current_order,
		"earned_prestige": earned_prestige,
		"total_prestige": SaveManager.get_prestige_points()
	}

	SaveManager.register_run_reward(run_id, earned_prestige, summary)
	emit_signal("run_ended", summary)

# ----------------------------------------------------------------------------
# PARTIDA EN CURSO: guardar y salir / continuar
# ----------------------------------------------------------------------------
# "Guardar y salir" persiste una instantánea del negocio vivo (capture_run_state)
# en SaveManager.active_run SIN terminar la run; "Continuar" la restaura con
# restore_run_state. Un abandono al menú NO cuenta como derrota (no toca
# _run_has_ended ni emite run_ended), así que volver a "Continuar" reanuda el
# negocio exactamente donde estaba. end_run() sí invalida la instantánea.

# Claves mínimas que toda instantánea debe traer para considerarse válida.
const _RUN_SNAPSHOT_KEYS: Array[String] = [
	"current_order", "order_target", "order_progress", "run_money",
	"round_time_left", "current_energy", "current_state",
	"run_unlocked_recipes", "run_unlocked_tools", "run_equipped_tool",
]

func capture_run_state() -> Dictionary:
	return {
		"run_id": run_id,
		"run_play_seconds": run_play_seconds,
		"pending_skip_days": pending_skip_days,
		"last_skip_purchase_day": last_skip_purchase_day,
		"specialty_counts": specialty_counts.duplicate(),
		"checkpoint_phase": checkpoint_phase,
		"pending_card_ids": pending_card_ids.duplicate(),
		"tax_paid_day": tax_paid_day,
		"recovered_time_today": recovered_time_today,
		"offer_rng_state": str(_offer_rng.state),
		"current_order": current_order,
		"order_target": order_target,
		"order_progress": order_progress,
		"daily_goal_reached": daily_goal_reached,
		"run_money": run_money,
		"total_money_generated_run": total_money_generated_run,
		"total_gummies_produced_run": total_gummies_produced_run,
		"total_jackpots_run": total_jackpots_run,
		"total_golden_gummies_run": total_golden_gummies_run,
		"completed_orders_run": completed_orders_run,
		"_run_has_ended": _run_has_ended,
		"is_round_active": is_round_active,
		"current_energy": current_energy,
		"round_time_left": round_time_left,
		"current_state": current_state,
		"run_unlocked_recipes": run_unlocked_recipes,
		"run_unlocked_tools": run_unlocked_tools,
		"run_equipped_tool": run_equipped_tool,
		"current_streak": current_streak,
		"run_seed": run_seed,
		"run_active_recipes": run_active_recipes.duplicate(),
		"shop_offers": shop_offers.duplicate(true),
		"shop_day": shop_day,
		"shop_rerolls": shop_rerolls,
		"reserved_offer": reserved_offer,
		"pending_boosts": pending_boosts.duplicate(),
		"card_rerolls_today": card_rerolls_today,
		"free_candies_used": free_candies_used,
		"_candies_hit_this_day": _candies_hit_this_day,
		"_first_candy_consumed_this_day": _first_candy_consumed_this_day,
		"_crits_this_day": _crits_this_day,
		"_golden_gummies_this_day": _golden_gummies_this_day,
		"_normal_gummies_this_day": _normal_gummies_this_day,
		"_recipes_this_day_set": _recipes_this_day_set,
		"_upgrades_bought_this_run": _upgrades_bought_this_run,
		"_fists_productions_this_run": _fists_productions_this_run,
		"prestige_earned_this_run": prestige_earned_this_run,
		"_tool_changed_this_day": _tool_changed_this_day,
		"stats": StatsManager.capture_run_stats(),
	}

func _snapshot_string_array(value: Variant, unique: bool = true) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for id: Variant in value:
			if str(id) != "" and (not unique or not str(id) in result):
				result.append(str(id))
	return result

# Restaura la partida guardada (negocio en curso). Devuelve false si la
# instantánea es inválida o está corrupta; en ese caso la borra para que no
# vuelva a ofrecerse "Continuar" con un estado roto.
func restore_run_state(snapshot: Dictionary) -> bool:
	if snapshot.is_empty():
		return false
	for key: String in _RUN_SNAPSHOT_KEYS:
		if not snapshot.has(key):
			push_error("restore_run_state: instantánea sin la clave %s" % key)
			_snapshot_invalid()
			return false
	var state: int = int(snapshot.get("current_state", GameState.MENU))
	if state < GameState.MENU or state > GameState.RESULTS:
		push_error("restore_run_state: estado de partida fuera de rango")
		_snapshot_invalid()
		return false
	if bool(snapshot.get("_run_has_ended", false)):
		push_error("restore_run_state: la run guardada ya había terminado")
		_snapshot_invalid()
		return false
	for key: String in ["order_target", "order_progress", "run_money", "current_energy", "round_time_left", "total_money_generated_run", "recovered_time_today", "run_play_seconds"]:
		if snapshot.has(key) and (not snapshot[key] is float and not snapshot[key] is int or not is_finite(float(snapshot[key]))):
			_snapshot_invalid()
			return false

	current_order = maxi(1, int(snapshot.get("current_order", 1)))
	order_target = maxf(0.0, float(snapshot.get("order_target", 0.0)))
	order_progress = maxf(0.0, float(snapshot.get("order_progress", 0.0)))
	daily_goal_reached = bool(snapshot.get("daily_goal_reached", false))
	run_money = maxf(0.0, float(snapshot.get("run_money", 0.0)))
	total_money_generated_run = maxf(0.0, float(snapshot.get("total_money_generated_run", 0.0)))
	total_gummies_produced_run = maxi(0, int(snapshot.get("total_gummies_produced_run", 0)))
	total_jackpots_run = maxi(0, int(snapshot.get("total_jackpots_run", 0)))
	total_golden_gummies_run = maxi(0, int(snapshot.get("total_golden_gummies_run", 0)))
	completed_orders_run = maxi(0, int(snapshot.get("completed_orders_run", 0)))
	_run_has_ended = false
	is_round_active = false
	current_energy = maxf(0.0, float(snapshot.get("current_energy", 0.0)))
	round_time_left = maxf(0.0, float(snapshot.get("round_time_left", 0.0)))
	current_state = state

	run_unlocked_recipes = _snapshot_string_array(snapshot.get("run_unlocked_recipes", []))
	run_unlocked_tools = _snapshot_string_array(snapshot.get("run_unlocked_tools", []))
	run_equipped_tool = str(snapshot.get("run_equipped_tool", "tool_fists"))
	if run_unlocked_recipes.is_empty() or run_unlocked_tools.is_empty():
		push_error("restore_run_state: desbloqueos de la run vacíos")
		_snapshot_invalid()
		return false
	if not run_unlocked_tools.has("tool_fists"):
		run_unlocked_tools.insert(0, "tool_fists")
	if not StatsManager.get_sorted_tool_ids().has(run_equipped_tool):
		push_warning("restore_run_state: herramienta equipada %s no existe, usando Puños" % run_equipped_tool)
		run_equipped_tool = "tool_fists"

	# Claves nuevas: las partidas guardadas antes las toman con valores neutros.
	run_seed = int(snapshot.get("run_seed", 0))
	run_play_seconds = maxf(0.0, float(snapshot.get("run_play_seconds", 0.0)))
	pending_skip_days = clampi(int(snapshot.get("pending_skip_days", 0)), 0, 3)
	last_skip_purchase_day = maxi(0, int(snapshot.get("last_skip_purchase_day", 0)))
	var saved_counts: Variant = snapshot.get("specialty_counts", {})
	specialty_counts = saved_counts.duplicate() if saved_counts is Dictionary else {}
	run_id = str(snapshot.get("run_id", "legacy_%d_%d" % [run_seed, int(snapshot.get("total_gummies_produced_run", 0))]))
	checkpoint_phase = str(snapshot.get("checkpoint_phase", "market" if state == GameState.ORDER_CLEARED_CARD_SELECT else "playing"))
	if not checkpoint_phase in ["playing", "cards", "credits", "market"]:
		checkpoint_phase = "playing"
	pending_card_ids = _snapshot_string_array(snapshot.get("pending_card_ids", []))
	tax_paid_day = int(snapshot.get("tax_paid_day", current_order if checkpoint_phase == "market" else 0))
	recovered_time_today = clampf(float(snapshot.get("recovered_time_today", 0.0)), 0.0, MAX_RECOVERED_TIME)
	if snapshot.has("offer_rng_state"):
		_offer_rng.state = int(str(snapshot["offer_rng_state"]))
	run_active_recipes = _snapshot_string_array(snapshot.get("run_active_recipes", []))
	run_active_recipes = run_active_recipes.filter(func(id: String) -> bool: return id in run_unlocked_recipes)
	if run_active_recipes.is_empty():
		run_active_recipes = _latest_recipes(BASE_RECIPE_SLOTS)
	shop_offers.clear()
	var dropped_offers: int = 0
	for offer: Variant in snapshot.get("shop_offers", []):
		if offer is Dictionary and not ShopOffers.find(str(offer.get("id", ""))).is_empty():
			shop_offers.append({"id": str(offer["id"]), "sold": bool(offer.get("sold", false))})
		else:
			dropped_offers += 1
	shop_day = int(snapshot.get("shop_day", 0))
	shop_rerolls = int(snapshot.get("shop_rerolls", 0))
	reserved_offer = str(snapshot.get("reserved_offer", ""))
	# Ofertas retiradas (p. ej. las antiguas "upgrade:*"): fuera la reserva y se rellena el hueco sin cobrar reroll.
	if ShopOffers.find(reserved_offer).is_empty():
		reserved_offer = ""
	if dropped_offers > 0:
		var kept: Array = []
		for offer: Dictionary in shop_offers:
			kept.append(offer["id"])
		for offer_id: String in ShopOffers.roll(dropped_offers, _offer_rng, kept):
			shop_offers.append({"id": offer_id, "sold": false})
	pending_boosts = _snapshot_string_array(snapshot.get("pending_boosts", []), false)
	card_rerolls_today = int(snapshot.get("card_rerolls_today", 0))
	free_candies_used = int(snapshot.get("free_candies_used", 0))

	current_streak = maxi(0, int(snapshot.get("current_streak", 0)))
	_candies_hit_this_day = maxi(0, int(snapshot.get("_candies_hit_this_day", 0)))
	_first_candy_consumed_this_day = bool(snapshot.get("_first_candy_consumed_this_day", false))
	_crits_this_day = maxi(0, int(snapshot.get("_crits_this_day", 0)))
	_golden_gummies_this_day = maxi(0, int(snapshot.get("_golden_gummies_this_day", 0)))
	_normal_gummies_this_day = maxi(0, int(snapshot.get("_normal_gummies_this_day", 0)))
	var recipes_set: Variant = snapshot.get("_recipes_this_day_set", {})
	_recipes_this_day_set = recipes_set if recipes_set is Dictionary else {}
	_upgrades_bought_this_run = maxi(0, int(snapshot.get("_upgrades_bought_this_run", 0)))
	_fists_productions_this_run = maxi(0, int(snapshot.get("_fists_productions_this_run", 0)))
	prestige_earned_this_run = maxf(0.0, float(snapshot.get("prestige_earned_this_run", 0.0)))
	_tool_changed_this_day = bool(snapshot.get("_tool_changed_this_day", false))

	if not StatsManager.restore_run_stats(snapshot.get("stats", {})):
		_snapshot_invalid()
		return false

	# Recalcula los valores derivados antes de repintar la interfaz.
	StatsManager.invalidate_stat_cache()
	_refresh_streak_multiplier()
	emit_signal("streak_changed", current_streak, get_streak_multiplier())
	emit_signal("run_tool_equipped", run_equipped_tool)
	emit_signal("money_changed", run_money)
	emit_signal("order_progress_changed", order_progress, order_target)
	emit_signal("energy_changed", current_energy, StatsManager.get_final_max_energy())
	emit_signal("round_time_changed", round_time_left)
	return true

func _snapshot_invalid() -> void:
	SaveManager.clear_active_run()

# Sale de una partida ACTIVA hacia el menú SIN terminarla: no cuenta como
# derrota (no se registra run_ended ni se tocan las variables de la run, que
# siguen vivas en memoria para poder continuarlas después).
func abandon_run_to_menu() -> void:
	current_state = GameState.MENU
	is_round_active = false

# Las últimas recetas desbloqueadas (partidas guardadas sin Recetario).
func _latest_recipes(count: int) -> Array[String]:
	var latest: Array[String] = []
	for index in range(maxi(0, run_unlocked_recipes.size() - count), run_unlocked_recipes.size()):
		latest.append(run_unlocked_recipes[index])
	return latest

func get_available_recipe_ids() -> Array[String]:
	var available: Array[String] = []
	for recipe_id in run_active_recipes:
		if recipe_id in run_unlocked_recipes:
			available.append(str(recipe_id))
	if available.is_empty():
		available = _latest_recipes(get_recipe_slots())
	return available
