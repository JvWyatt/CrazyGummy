extends SceneTree
## Proxy humano reproducible. Nunca representa input táctil ni valida diversión.
## Ejecutar con XDG_DATA_HOME aislado bajo /tmp/opencode (ver README).

const PROFILES: Dictionary = {
	"principiante": {"hits": 2.0, "accuracy": 0.72, "obstacles": 0.055, "flight": 3.0},
	"competente": {"hits": 3.5, "accuracy": 0.86, "obstacles": 0.025, "flight": 3.5},
	"experto": {"hits": 5.0, "accuracy": 0.95, "obstacles": 0.008, "flight": 4.0},
}
const STRATEGIES: Array[String] = ["inversion", "potencia"]
var game: Node
var stats: Node
var save: Node
var recipes: Script
var pristine: Dictionary
var blocks: Array[Node] = []
var alive: Array[Dictionary] = []
var seeds_count: int = 30
var max_runs: int = 8
var max_day: int = 120
var output_path: String = "/tmp/opencode/progression.json"
var run_rows: Array[Dictionary] = []
var campaign_rows: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var simulated_seconds: float = 0.0
var timed_out_days: int = 0
var profile_filter: String = ""
var growth_override: float = 0.0
var cost_override: float = 0.0
var purchase_multiplier: float = 1.30

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/opencode/"):
		push_error("Usa XDG_DATA_HOME aislado bajo /tmp/opencode/")
		quit(2)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="): seeds_count = maxi(1, int(arg.get_slice("=", 1)))
		if arg.begins_with("--runs="): max_runs = maxi(1, int(arg.get_slice("=", 1)))
		if arg.begins_with("--days="): max_day = maxi(2, int(arg.get_slice("=", 1)))
		if arg.begins_with("--output="): output_path = arg.trim_prefix("--output=")
		if arg.begins_with("--profile="): profile_filter = arg.trim_prefix("--profile=")
		if arg.begins_with("--growth="): growth_override = float(arg.get_slice("=", 1))
		if arg.begins_with("--mastery-cost="): cost_override = float(arg.get_slice("=", 1))
		if arg.begins_with("--purchase-multiplier="): purchase_multiplier = float(arg.get_slice("=", 1))
	game = root.get_node("GameManager")
	stats = root.get_node("StatsManager")
	stats.balance = stats.balance.duplicate()
	stats.balance.purchase_cost_multiplier = purchase_multiplier
	if growth_override > 1.0:
		stats.balance.order_target_growth = growth_override
	if cost_override > 1.0:
		stats.balance.mastery_cost_growth = cost_override
	save = root.get_node("SaveManager")
	recipes = load("res://src/models/catalogs/recipe_database.gd")
	game.set_process(false)
	root.get_node("AchievementManager").set_process(false)
	root.get_node("SoundManager").set_process(false)
	root.get_node("SoundManager").is_sound_enabled = false
	pristine = save.save_data.duplicate(true)
	# Varias fichas recicladas, sin física/render; premios y regeneración reales.
	for index in 16:
		var block: Node = load("res://src/game/entities/gummy_block.tscn").instantiate()
		block.set_script(load("res://tools/simulation/proxy_block.gd"))
		root.add_child(block)
		block.set_process(false)
		block.set_physics_process(false)
		block.hide()
		block.visual_node = null
		block.health_bar = null
		if block.ballistic != null:
			block.ballistic.set_process(false)
		block.ballistic = null
		blocks.append(block)
	blocks[0].add_to_group("temporary_debug_session")
	for profile: String in PROFILES:
		if not profile_filter.is_empty() and profile != profile_filter:
			continue
		for strategy: String in STRATEGIES:
			for seed_index in seeds_count:
				_campaign(profile, strategy, 12012026 + seed_index * 7919)
				print("Campaña completada: %s/%s semilla %d" % [profile, strategy, seed_index])
	var report: Dictionary = {"schema": 1, "seed_start": 12012026, "seed_stride": 7919,
		"seeds_per_cell": seeds_count, "runs_per_campaign": max_runs, "day_limit": max_day,
		"profiles": PROFILES, "strategies": STRATEGIES, "summary": _summaries(),
		"campaigns": campaign_rows, "runs": run_rows, "censored_days": timed_out_days,
		"limits": ["Proxy de contactos, sin gesto ni trayectoria física", "Vuelo fijo por perfil; salpicadura con vecindad probabilística 25%", "Corte de seguridad 90 s reales por día; no es una regla del juego", "Compra heurística sin conocimiento de futuros sorteos", "No valida diversión ni rendimiento móvil"],
		"balance": {"purchase_multiplier": purchase_multiplier, "growth": stats.balance.order_target_growth, "day100_base": stats.get_base_order_target(100), "prestige_growth": stats.balance.prestige_price_growth}}
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo escribir el informe: " + output_path)
		quit(2)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print(JSON.stringify(report["summary"]))
	print("JSON: %s · días censurados: %d" % [output_path, timed_out_days])
	for block: Node in blocks:
		block.free()
	quit(0)

func _campaign(profile: String, strategy: String, campaign_seed: int) -> void:
	save.save_data = pristine.duplicate(true)
	var first_win: int = 0
	var best: int = 0
	simulated_seconds = 0.0
	for run_index in max_runs:
		var run_seed: int = campaign_seed + run_index * 104729
		rng.seed = run_seed
		seed(run_seed)
		game.start_new_run()
		# start_new_run usa randomize para ofertas: se fija DESPUÉS para reproducibilidad.
		game.run_seed = run_seed
		game._offer_rng.seed = run_seed
		var completed: int = 0
		while game.current_order <= max_day:
			var won: bool = _day(PROFILES[profile])
			if not won:
				break
			completed = game.current_order
			if completed >= 100 and first_win == 0:
				first_win = run_index + 1
			if completed == max_day:
				game.end_run("quit")
				break
			# El impuesto y la elección normalmente pertenecen al modal.
			if not game.spend_run_money(game.order_target):
				game.end_run_failed()
				break
			_pick_card(strategy)
			_shop(strategy)
			game.advance_to_next_order()
		best = maxi(best, completed)
		run_rows.append({"profile": profile, "strategy": strategy, "seed": campaign_seed,
			"run": run_index + 1, "completed": completed, "money_generated": game.total_money_generated_run,
			"reputation": save.get_prestige_points(), "levels": stats.run_upgrade_levels.duplicate(),
			"tool": game.run_equipped_tool, "recipes": game.run_unlocked_recipes.size()})
		_buy_prestige(strategy)
	campaign_rows.append({"profile": profile, "strategy": strategy, "seed": campaign_seed,
		"first_win_run": first_win, "best_day": best, "seconds": simulated_seconds,
		"prestige": save.save_data["prestige_levels"].duplicate()})

func _day(profile: Dictionary) -> bool:
	alive.clear()
	var elapsed: float = 0.0
	var launch_accumulator: float = 0.0
	var obstacle_left: float = stats.get_obstacle_interval()
	var hit_step: float = 1.0 / float(profile["hits"])
	while game.is_round_active and elapsed < 90.0:
		elapsed += hit_step
		simulated_seconds += hit_step
		game.round_time_left = maxf(0.0, game.round_time_left - hit_step)
		if game.round_time_left <= 0.0:
			game._end_round_and_validate()
			break
		alive = alive.filter(func(entry: Dictionary) -> bool: return not entry["block"].is_dying and float(entry["expires"]) > elapsed)
		launch_accumulator += hit_step * stats.get_final_launch_rate()
		while launch_accumulator >= 1.0:
			launch_accumulator -= 1.0
			_spawn(elapsed + float(profile["flight"]))
		obstacle_left -= hit_step
		if obstacle_left <= 0.0:
			obstacle_left = stats.get_obstacle_interval()
			if rng.randf() < float(profile["obstacles"]):
				game._candies_hit_this_day += 1
				if rng.randf() >= stats.get_candy_break_chance() and not game.use_free_candy():
					game.break_streak()
					game.penalize_resistance()
		if not game.is_round_active or alive.is_empty() or rng.randf() > float(profile["accuracy"]):
			continue
		# Termina primero el cubo más antiguo; sin selección omnisciente por premio.
		var block: Node = alive[0]["block"]
		var cost: float = 0.0 if stats.milestone_take_free_hit() else stats.get_final_energy_cost()
		if game.current_energy < cost:
			game.consume_energy(cost)
			continue
		var critical: bool = stats.milestone_register_hit() or rng.randf() < stats.get_final_critical_chance()
		var tool: ToolData = stats.get_equipped_tool_data()
		var damage: float = stats.get_final_damage() * (stats.get_final_critical_multiplier() if critical else 1.0)
		if block.current_hp >= block.max_hp:
			damage *= tool.first_hit_mult
		damage *= 1.0 + stats.milestone_take_impulse()
		block.current_hp -= damage
		if block.current_hp <= 0.0:
			block.die() # Fórmula y pago reales; incluye regeneración y hitos.
		if critical:
			root.get_node("AchievementManager").record_metric("crits", 1)
		# Vecindad proxy explícita; daño indirecto real del bloque.
		var splash: float = tool.splash
		if critical:
			splash += stats.milestone_sum("crit_splash")
		if block.is_dying:
			splash += tool.chain + RecipeTraits.value(block.recipe_data.id, "splash")
		if splash > 0.0:
			for entry: Dictionary in alive:
				var neighbour: Node = entry["block"]
				if neighbour != block and not neighbour.is_dying and rng.randf() < 0.25:
					neighbour.take_splash(damage * splash)
		game.consume_energy(cost)
	if game.is_round_active:
		timed_out_days += 1
		game._end_round_and_validate()
	return not game._run_has_ended and game.order_progress >= game.order_target

func _spawn(expires: float) -> void:
	var recipe_ids: Array = game.get_available_recipe_ids()
	var recipe_id: String = recipe_ids[rng.randi_range(0, recipe_ids.size() - 1)]
	if stats.milestone_register_launch():
		recipe_id = recipe_ids.back()
	for block: Node in blocks:
		if alive.any(func(entry: Dictionary) -> bool: return entry["block"] == block):
			continue
		block.is_dying = false
		block.setup(recipes.create_block_recipe(recipe_id))
		alive.append({"block": block, "expires": expires})
		return

func _pick_card(strategy: String) -> void:
	var offers: Array = CardDatabase.get_random_cards(4 if stats.has_perk("perk_mano") else 3, stats.get_exhausted_card_effects(), 1 if DayOrders.is_special(game.current_order) else 0)
	if offers.is_empty(): return
	var picked: Dictionary = offers[0]
	var best: float = -INF
	for card: Dictionary in offers:
		var priorities: Array = ["money", "reward_max", "damage", "block_hardness", "energy_cost", "energy_max", "launch_rate", "streak_bonus", "golden_gummy_chance", "jackpot", "crit_chance"] if strategy == "inversion" else ["damage", "block_hardness", "energy_cost", "energy_max", "money", "streak_bonus", "crit_chance", "reward_max", "launch_rate", "golden_gummy_chance", "jackpot"]
		var rank: int = priorities.find(card["effect_type"])
		var score: float = (20.0 - float(rank) if rank >= 0 else 1.0) + float(CardDatabase.RARITIES.find(card["rarity"])) * 2.0
		if score > best:
			best = score
			picked = card
	stats.apply_card_upgrade(picked["id"], picked["effect_type"], picked["effect_value"], picked["title"])

func _shop(strategy: String) -> void:
	# Una compra de receta/herramienta por visita; mejoras con presupuesto parcial.
	var recipe_id: String = game.get_next_recipe_id()
	if not recipe_id.is_empty():
		var recipe: RecipeData = recipes.create_block_recipe(recipe_id)
		var price: int = stats.get_recipe_price(recipes.get_recipe_data(recipe_id).price)
		if recipe.max_hp <= stats.get_final_damage() * 8.0 and game.run_money >= price * 1.25:
			game.spend_run_money(price)
			game.unlock_recipe_this_run(recipe_id)
	var tool_id: String = game.get_next_tool_id()
	if not tool_id.is_empty():
		var price: int = stats.get_tool_price(stats.tools_db[tool_id].price)
		if game.run_money >= price * (1.3 if strategy == "inversion" else 1.05):
			game.spend_run_money(price)
			game.unlock_tool_this_run(tool_id)
			game.set_equipped_tool_this_run(tool_id)
	# Una producción conocida de mayor valor: mezcla de familias se deja para playtest.
	game.run_active_recipes.clear()
	game.run_active_recipes.append(str(game.run_unlocked_recipes.back()))
	var budget: float = game.run_money * 0.65
	var order: Array = ["money", "damage", "energy_max", "luck", "launch_rate"] if strategy == "inversion" else ["damage", "energy_max", "money", "luck", "launch_rate"]
	for attempt in 10:
		var purchased: bool = false
		for key: String in order:
			var cost: float = stats.get_run_upgrade_cost(key)
			if cost < 0.0 or cost > budget or cost > game.run_money: continue
			var choice: String = ""
			var tier: int = stats.run_upgrade_requires_choice(key)
			if tier > 0:
				choice = stats.get_choice_offers(key, tier)[0].id
			if game.try_buy_run_upgrade(key, choice):
				budget -= cost
				purchased = true
				break
		if not purchased: break

func _buy_prestige(strategy: String) -> void:
	var ids: Array = ["good_provider", "experience", "expert_hand", "launch_speed", "good_fortune"] if strategy == "inversion" else ["experience", "expert_hand", "good_provider", "launch_speed", "good_fortune"]
	for attempt in 80:
		var cheapest: String = ""
		var price: float = INF
		for id: String in ids:
			var cost: float = stats.get_prestige_upgrade_cost(id)
			if cost < price:
				price = cost
				cheapest = id
		if cheapest.is_empty() or not stats.buy_prestige_upgrade(cheapest): break

func _quantile(values: Array, fraction: float) -> float:
	if values.is_empty(): return 0.0
	values.sort()
	return float(values[int(round(float(values.size() - 1) * fraction))])

func _summaries() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	for profile: String in PROFILES:
		for strategy: String in STRATEGIES:
			var cells: Array = campaign_rows.filter(func(row: Dictionary) -> bool: return row["profile"] == profile and row["strategy"] == strategy)
			if cells.is_empty():
				continue
			var first: Array = run_rows.filter(func(row: Dictionary) -> bool: return row["profile"] == profile and row["strategy"] == strategy and row["run"] == 1).map(func(row: Dictionary) -> int: return row["completed"])
			var best: Array = cells.map(func(row: Dictionary) -> int: return row["best_day"])
			var wins: Array = cells.filter(func(row: Dictionary) -> bool: return row["first_win_run"] > 0)
			var winning_runs: Array = wins.map(func(row: Dictionary) -> int: return row["first_win_run"])
			summaries.append({"profile": profile, "strategy": strategy, "campaigns": cells.size(), "win_rate": float(wins.size()) / cells.size(),
				"first_run_p10_p50_p90": [_quantile(first, 0.1), _quantile(first, 0.5), _quantile(first, 0.9)],
				"best_day_p10_p50_p90": [_quantile(best, 0.1), _quantile(best, 0.5), _quantile(best, 0.9)],
				"first_win_run_p50_among_winners": _quantile(winning_runs, 0.5)})
	return summaries
