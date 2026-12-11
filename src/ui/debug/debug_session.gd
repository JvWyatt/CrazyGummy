extends Node
# TEMP DEBUG — REMOVE BEFORE RELEASE
# Adaptador de testing: modifica las entradas REALES, nunca replica fórmulas.
# Recursos duplicados y snapshot del estado; guardado bloqueado solo en sandbox.

const RUN_BONUSES = {"damage": "run_damage_bonus_per_level", "energy_max": "run_energy_bonus_per_level", "luck": "run_jackpot_bonus_per_level", "money": "run_money_bonus_per_level", "launch_rate": "run_launch_bonus_per_level"}
const PRESTIGE_BONUSES = {"experience": "prestige_damage_bonus_per_level", "expert_hand": "prestige_energy_bonus_per_level", "good_provider": "prestige_money_bonus_per_level", "good_fortune": "prestige_jackpot_bonus_per_level", "launch_speed": "prestige_launch_bonus_per_level"}
const GAME_FIELDS: Array[String] = ["run_money", "current_energy", "round_time_left", "order_target", "order_progress", "current_streak"]

var main: Node
var active: bool = false
var relocating: bool = false
var forced: Dictionary = {}
var _original: Dictionary = {}
var _previews: Array[WeakRef] = []
var _stat_overrides: Dictionary = {}
var _game_overrides: Dictionary = {}
var _run_levels: Dictionary = {}

func begin() -> void:
	if active:
		return
	active = true
	RecipeDatabase.get_sorted_recipe_ids()
	_original = {
		"save": SaveManager.save_data.duplicate(true), "stats": StatsManager.capture_run_stats(),
		"balance": StatsManager.balance, "tools": StatsManager.tools_db,
		"run_defs": StatsManager.run_upgrade_definitions, "prestige_defs": StatsManager.prestige_definitions,
		"recipes": RecipeDatabase._recipes.duplicate(),
		"game": _snapshot_fields(GameManager),
	}
	# Nunca cambiar Resources compartidos ni archivos .tres.
	StatsManager.balance = StatsManager.balance.duplicate()
	StatsManager.tools_db = _copy_resources(StatsManager.tools_db)
	StatsManager.run_upgrade_definitions = _copy_resources(StatsManager.run_upgrade_definitions)
	StatsManager.prestige_definitions = _copy_resources(StatsManager.prestige_definitions)
	RecipeDatabase._recipes = _copy_resources(RecipeDatabase._recipes)
	add_to_group("temporary_debug_session")
	refresh()

func _copy_resources(source: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for id in source:
		result[id] = source[id].duplicate()
	return result

func restore_all() -> void:
	if not active:
		return
	forced.clear()
	_stat_overrides.clear()
	_game_overrides.clear()
	_run_levels.clear()
	for reference in _previews:
		var preview: Node = reference.get_ref()
		if is_instance_valid(preview):
			preview.queue_free()
	_previews.clear()
	if is_instance_valid(main):
		main.block_spawner.clear_all()
		main.block_spawner.disable_spawning()
		for projectile in main._projectile3d_viewport.get_child(0).get_children():
			if projectile is Projectile3D:
				projectile.queue_free()
		GameManager.abandon_run_to_menu()
	SaveManager.save_data = _original["save"].duplicate(true)
	StatsManager.balance = _original["balance"]
	StatsManager.tools_db = _original["tools"]
	StatsManager.run_upgrade_definitions = _original["run_defs"]
	StatsManager.prestige_definitions = _original["prestige_defs"]
	RecipeDatabase._recipes = _original["recipes"]
	for field: String in _original["game"]:
		GameManager.set(field, _original["game"][field])
	StatsManager.restore_run_stats(_original["stats"])
	remove_from_group("temporary_debug_session")
	active = false
	SaveManager.prestige_changed.emit(SaveManager.get_prestige_points())
	if is_instance_valid(main):
		main._show_main_menu()
	refresh()

func start_test(recipe_id: String, tool_id: String) -> void:
	begin()
	main._on_start_game_requested()
	# Una única receta real para que el lanzamiento sea determinista en testing.
	GameManager.run_unlocked_recipes.assign([recipe_id])
	GameManager.run_unlocked_tools.assign([tool_id])
	GameManager.set_equipped_tool_this_run(tool_id)
	# Solo conservar entradas aplicadas explícitamente por el tester; el resto
	# comienza con el reset normal de una partida, incluidos sus derivados.
	for id: String in _run_levels.keys():
		set_upgrade_level(id, int(_run_levels[id]))
	for field: String in _stat_overrides:
		StatsManager.set(field, _stat_overrides[field])
	for field: String in _game_overrides:
		GameManager.set(field, _game_overrides[field])
	refresh()

func refresh() -> void:
	StatsManager.invalidate_stat_cache()
	GameManager._refresh_streak_multiplier()
	StatsManager.stats_updated.emit()
	GameManager.money_changed.emit(GameManager.run_money)
	GameManager.energy_changed.emit(GameManager.current_energy, StatsManager.get_final_max_energy())
	GameManager.order_progress_changed.emit(GameManager.order_progress, GameManager.order_target)
	GameManager.round_time_changed.emit(GameManager.round_time_left)
	GameManager.streak_changed.emit(GameManager.current_streak, GameManager.get_streak_multiplier())
	if is_instance_valid(main):
		main.run_upgrade_modal._refresh_ui()
		main.run_upgrade_modal._rebuild_recipe_shop()
		main.run_upgrade_modal._refresh_affordability()

func funds(kind: String, operation: String, value: float) -> void:
	if not is_finite(value) or value < 0.0:
		return
	if kind == "prestige":
		var current := SaveManager.get_prestige_points()
		var next := value if operation == "set" else maxf(0.0, current + (value if operation == "add" else -value))
		if not is_finite(snappedf(next, 0.01)):
			return
		if next >= current:
			SaveManager.add_prestige_points(next - current)
		else:
			SaveManager.spend_prestige_points(current - next)
	else:
		begin()
		var current := GameManager.run_money
		var next := value if operation == "set" else maxf(0.0, current + (value if operation == "add" else -value))
		if is_finite(next):
			GameManager.run_money = next
			_game_overrides["run_money"] = next
	refresh()

func set_numeric(object: Object, field: String, value: float) -> bool:
	if not is_finite(value):
		return false
	if field in ["damage", "max_hp", "radius", "cost_mult", "prestige_price_growth", "critical_damage_multiplier"] and value <= 0.0:
		return false
	var original: Variant = object.get(field)
	if not original is float and not original is int:
		return false
	object.set(field, int(value) if original is int else value)
	if object == StatsManager:
		_stat_overrides[field] = object.get(field)
	elif object == GameManager:
		_game_overrides[field] = object.get(field)
	refresh()
	return true

func set_upgrade_level(id: String, level: int, prestige: bool = false) -> void:
	begin()
	level = maxi(level, 0)
	if not prestige:
		_run_levels[id] = level
	if prestige:
		SaveManager.save_data["prestige_levels"][id] = level
	elif id == "damage":
		# El mínimo de daño depende de cada compra: reconstruir mediante la API real.
		StatsManager.run_upgrade_levels[id] = 0
		StatsManager.run_damage_multiplier = 1.0
		StatsManager.invalidate_stat_cache()
		if StatsManager.get_final_damage() <= 0.0:
			return
		for index in range(level):
			StatsManager.buy_run_upgrade(id)
	else:
		StatsManager.run_upgrade_levels[id] = level
	SaveManager.prestige_changed.emit(SaveManager.get_prestige_points())
	refresh()

func unlock_recipe(id: String, unlock: bool) -> void:
	begin()
	if unlock:
		GameManager.unlock_recipe_this_run(id)
	elif GameManager.run_unlocked_recipes.size() > 1:
		GameManager.run_unlocked_recipes.erase(id)
	refresh()

func unlock_tool(id: String, unlock: bool) -> void:
	begin()
	if unlock:
		GameManager.unlock_tool_this_run(id)
	elif id != GameManager.run_equipped_tool:
		GameManager.run_unlocked_tools.erase(id)
	refresh()

func equip(id: String) -> void:
	unlock_tool(id, true)
	GameManager.set_equipped_tool_this_run(id)
	refresh()

func force_next(kind: String) -> void:
	begin()
	forced[kind] = true

func resolve_roll(kind: String, normal: bool) -> bool:
	if forced.erase(kind):
		return true
	return normal

func spawn_recipe(id: String, product_only: bool = false) -> Node:
	begin()
	var spawner: BlockSpawner = main.block_spawner
	if product_only:
		var world: Node3D = main._projectile3d_viewport.get_child(0)
		var mirror: Projectile3D = load("res://src/game/visuals/projectile3_d.tscn").instantiate()
		world.add_child(mirror)
		var recipe := RecipeDatabase.create_block_recipe(id)
		recipe.radius = spawner.projectile_base_radius
		mirror.setup_block(recipe, false, 1.0)
		mirror.set_pos2d(Vector2(360, 540))
		mirror.break_apart()
		_previews.append(weakref(mirror))
		return mirror
	var block: GummyBlock = spawner.BLOCK_SCENE.instantiate()
	spawner.add_child(block)
	block.add_to_group("gummy_blocks")
	var recipe := RecipeDatabase.create_block_recipe(id)
	recipe.radius = spawner.projectile_base_radius / block.scale.x
	block.setup(recipe)
	block.launch(Vector2(360, 650), Vector2(140, -700), 10, 710, spawner._escape_y())
	block.block_destroyed.connect(spawner._on_block_destroyed)
	spawner.active_blocks.append(block)
	return block

func spawn_candy() -> void:
	begin()
	main.block_spawner._launch_obstacle()

func target_hp(value: float) -> void:
	if not is_finite(value) or value <= 0:
		return
	for block: GummyBlock in main.block_spawner.active_blocks:
		if is_instance_valid(block) and not block.is_dying:
			block.max_hp = maxf(block.max_hp, value)
			block.current_hp = value
			block.health_bar.max_value = block.max_hp
			block.health_bar.value = value

func break_candy() -> void:
	for candy: Obstacle in main.block_spawner.active_obstacles:
		if is_instance_valid(candy):
			candy.break_candy()

func bonus() -> void:
	begin()
	GameManager.order_progress = GameManager.order_target + 1.0
	GameManager.daily_goal_reached = true
	GameManager.order_goal_reached.emit(GameManager.get_order_bonus())
	refresh()

func apply_card(card: Dictionary) -> void:
	begin()
	StatsManager.apply_card_upgrade(card["id"], card["effect_type"], card["effect_value"], card["title"])
	refresh()

func cards_of_rarity(rarity: String) -> void:
	begin()
	GameManager.pause_turn()
	var modal: Control = main.card_selection_modal
	modal.current_completed_order = GameManager.current_order
	modal._selection_committed = false
	modal.show()
	for child in modal.cards_container.get_children():
		modal.cards_container.remove_child(child)
		child.queue_free()
	var count := 0
	for card: Dictionary in CardDatabase.ALL_CARDS:
		if card["rarity"] == rarity and count < 3:
			var widget: Control = load("res://src/ui/components/card_flip_widget.gd").new()
			widget.configure(card)
			widget.chosen.connect(modal._on_card_selected)
			modal.cards_container.add_child(widget)
			count += 1
	modal._resize_cards.call_deferred()

func original_resource(kind: String, id: String = "") -> Resource:
	if not active:
		return resource_for(kind, id)
	match kind:
		"recipe": return _original["recipes"][id]
		"tool": return _original["tools"][id]
		"run": return _original["run_defs"][id]
		"prestige": return _original["prestige_defs"][id]
	return _original["balance"]

func resource_for(kind: String, id: String = "") -> Resource:
	match kind:
		"recipe": return RecipeDatabase.get_recipe_data(id)
		"tool": return StatsManager.tools_db[id]
		"run": return StatsManager.run_upgrade_definitions[id]
		"prestige": return StatsManager.prestige_definitions[id]
	return StatsManager.balance

func edit_resource(kind: String, id: String, field: String, value: float, restore: bool = false) -> void:
	begin()
	if restore:
		value = float(original_resource(kind, id).get(field))
	set_numeric(resource_for(kind, id), field, value)
	if field == RUN_BONUSES["damage"]:
		set_upgrade_level("damage", StatsManager.run_upgrade_levels["damage"])

func _exit_tree() -> void:
	# Desinstalar o cerrar el componente nunca deja overrides vivos.
	if active and not relocating:
		main = null
		restore_all()

func _snapshot_fields(object: Object) -> Dictionary:
	var result: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		if not (property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) or property["type"] not in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY]:
			continue
		var value: Variant = object.get(property["name"])
		result[property["name"]] = value.duplicate(true) if value is Array or value is Dictionary else value
	return result

func original_level(id: String, prestige: bool) -> int:
	if active:
		return int(_original["save"]["prestige_levels"][id]) if prestige else int(_original["stats"]["run_upgrade_levels"][id])
	return SaveManager.get_prestige_level(id) if prestige else int(StatsManager.run_upgrade_levels[id])
