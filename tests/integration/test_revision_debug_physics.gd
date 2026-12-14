extends SceneTree
# Prueba de integración con sandbox real; usar XDG_DATA_HOME aislado.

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
	var game: Node = root.get_node("GameManager")
	var stats: Node = root.get_node("StatsManager")
	var save: Node = root.get_node("SaveManager")
	root.get_node("SoundManager").is_sound_enabled = false
	game.set_process(false)
	save.reset_save()
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var debug: Control = main.get_node("MainMenu/PrestigeDebugPanel")
	var session: Node = debug.session
	var database: Script = load("res://src/models/catalogs/recipe_database.gd")
	var original_balance: Resource = stats.balance
	var original_recipe: Resource = database.get_recipe_data("worm_premium")
	var original_hp: float = original_recipe.max_hp
	var disk_before := FileAccess.get_file_as_string(save.SAVE_FILE_PATH)
	var save_before: Dictionary = save.save_data.duplicate(true)
	_check(debug.tabs.get_tab_count() == 10, "Debug incluye sección de monetización")
	debug.recipe_selector.select(database.get_sorted_recipe_ids().find("worm_premium"))
	debug.tool_selector.select(stats.get_sorted_tool_ids().find("tool_gummy_hammer"))
	debug._start_test()
	main.block_spawner.disable_spawning()
	_check(debug.get_parent() == main.get_node("Modals") and main.find_children("PrestigeDebugPanel", "", true, false).size() == 1, "Un solo Debug accesible sobre gameplay y modales")
	_check(game.run_unlocked_recipes == ["worm_premium"] and game.run_equipped_tool == "tool_gummy_hammer", "Inicio con receta y herramienta seleccionadas")
	_check(stats.balance != original_balance and database.get_recipe_data("worm_premium") != original_recipe, "Sandbox usa copias de recursos")
	session.edit_resource("recipe", "worm_premium", "max_hp", 321.0)
	_check(database.create_block_recipe("worm_premium").max_hp == 321 and original_recipe.max_hp == original_hp, "Stats base de receta reales y original intacto")
	session.edit_resource("recipe", "worm_premium", "max_hp", 0.0, true)
	_check(database.get_recipe_data("worm_premium").max_hp == original_hp, "Restauración individual de receta")
	session.edit_resource("tool", "tool_gummy_hammer", "damage", 123.0)
	_check(is_equal_approx(stats.get_final_damage(), 123), "Editar herramienta recalcula potencia real")
	session.edit_resource("balance", "", "run_energy_bonus_per_level", 0.2)
	session.set_upgrade_level("energy_max", 2)
	_check(is_equal_approx(stats.get_final_max_energy(), original_balance.base_max_energy * 1.44), "Nivel y efecto de mejora usan fórmulas reales")
	session.set_upgrade_level("damage", 3)
	_check(is_equal_approx(stats.get_final_damage(), 123 * pow(1 + stats.balance.run_damage_bonus_per_level, 3)), "Nivel de potencia reconstruido mediante compras reales")
	# B1: el precio depende del coste base y su crecimiento, no de la meta del día.
	session.edit_resource("run", "damage", "base_cost", 40.0)
	var damage_def: RunUpgradeData = stats.run_upgrade_definitions["damage"]
	var expected_cost: float = roundf(maxf(damage_def.cost_floor, ceilf(damage_def.base_cost * pow(damage_def.cost_growth, 3.0))) * stats.balance.purchase_cost_multiplier)
	_check(is_equal_approx(stats.get_run_upgrade_cost("damage"), expected_cost), "Precio base y escalado reales")
	session.set_upgrade_level("good_fortune", 2, true)
	_check(is_equal_approx(stats.get_final_jackpot_bonus(), stats.balance.base_jackpot_chance + 2 * stats.balance.prestige_jackpot_bonus_per_level), "Prestigio temporal recalcula probabilidad real")
	session.funds("money", "set", 1e12)
	session.funds("money", "subtract", 10.0)
	session.funds("money", "add", 10.0)
	_check(game.run_money == 1e12, "Dinero: establecer/sumar/restar valores grandes")
	session.funds("prestige", "set", 1e12)
	session.funds("prestige", "subtract", 10.0)
	session.funds("prestige", "add", 10.0)
	_check(save.get_prestige_points() == 1e12, "Prestigio: establecer/sumar/restar valores grandes")
	session.set_numeric(stats, "card_money_multiplier", 3.0)
	session.set_numeric(game, "round_time_left", 42.0)
	debug._start_test()
	main.block_spawner.disable_spawning()
	_check(game.run_money == 1e12 and game.round_time_left == 42.0 and stats.card_money_multiplier == 3.0 and stats.run_upgrade_levels.damage == 3, "Iniciar otra prueba conserva las entradas Debug aplicadas explícitamente")
	_check(FileAccess.get_file_as_string(save.SAVE_FILE_PATH) == disk_before, "Sandbox no escribe ningún progreso temporal en disco")
	session.force_next("golden")
	var gold: Node = session.spawn_recipe("worm_premium")
	var normal: Node = session.spawn_recipe("worm_premium")
	_check(gold.is_golden and not normal.is_golden and not session.forced.has("golden"), "Dorado forzado se consume una sola vez")
	session.force_next("critical")
	_check(session.resolve_roll("critical", false) and not session.resolve_roll("critical", false), "Crítico forzado se consume una sola vez")
	session.force_next("jackpot")
	_check(session.resolve_roll("jackpot", false) and not session.resolve_roll("jackpot", false), "Jackpot forzado se consume una sola vez")
	_check(stats.get_golden_gummy_chance() == 0 and stats.get_final_critical_chance() == 0, "Eventos forzados no cambian probabilidades")
	main.block_spawner.clear_all()
	await process_frame
	var target: Node = session.spawn_recipe("bear_classic")
	target.ballistic.stop()
	target.position = Vector2(360, 540)
	session.target_hp(1000.0)
	var hits: Array[bool] = []
	target.block_hit.connect(func(critical: bool): hits.append(critical))
	session.force_next("critical")
	main.swipe_controller._stroke_hits.clear()
	main.swipe_controller._check_stroke_segment(Vector2(250, 540), Vector2(450, 540))
	target.hit_cooldown = 0.0
	main.swipe_controller._stroke_hits.clear()
	main.swipe_controller._check_stroke_segment(Vector2(450, 540), Vector2(250, 540))
	_check(hits == [true, false], "Trazo real consume crítico una vez y el siguiente golpe es normal")
	var rewards: Array[bool] = []
	var reward_callback := func(_recipe: Resource, _reward: float, jackpot: bool): rewards.append(jackpot)
	game.gummy_produced_event.connect(reward_callback)
	session.force_next("jackpot")
	target.take_damage(target.max_hp, false)
	_check(rewards == [true] and not session.forced.has("jackpot"), "Rotura real consume próximo Jackpot")
	game.gummy_produced_event.disconnect(reward_callback)
	gold = session.spawn_recipe("worm_premium")
	normal = session.spawn_recipe("worm_premium")
	session.target_hp(1.0)
	_check(gold.current_hp == 1 and normal.current_hp == 1, "Objetivos vivos a 1 HP")
	var preview: Node = session.spawn_recipe("worm_premium", true)
	_check(preview.is_broken() and preview._gummy_visual.product.visible and is_equal_approx(preview._radius, 45.0), "Gomita directa usa material real y tamaño de gameplay")
	session.bonus()
	_check(game.daily_goal_reached and game.get_order_bonus() == 1.0, "Bonus usa el progreso/meta reales")
	session.apply_card(load("res://src/models/catalogs/card_database.gd").ALL_CARDS[0])
	_check(stats.active_cards.size() == 1, "Comodín concreto aplicado por API real")
	session.cards_of_rarity("Mítico")
	_check(main.card_selection_modal.cards_container.get_child_count() == 2, "Elección real de cartas de rareza seleccionada")
	main.card_selection_modal.hide()
	session.spawn_candy()
	await process_frame
	session.break_candy()
	await process_frame
	_check(not is_instance_valid(main.block_spawner.active_obstacles[-1]), "Caramelo generado y roto por APIs reales")
	main.block_spawner.clear_all()
	await process_frame
	await _motion(main)
	# Tienda real: botón visible tanto en frente velado como después del giro.
	game.run_unlocked_recipes.assign(["bear_classic"])
	game.run_unlocked_tools.assign(["tool_fists"])
	game.set_equipped_tool_this_run("tool_fists")
	session.funds("money", "set", 0.0)
	var market: Control = main.run_upgrade_modal
	market.open_modal(1)
	market.get_node("Panel/VBox/TabContainer").current_tab = 2
	await process_frame
	var recipe_card: Control = market._recipe_rows.ring.card
	_check(recipe_card.action_button.is_visible_in_tree() and recipe_card.action_button.disabled and recipe_card.action_button.text.begins_with("$"), "Receta sin dinero muestra precio y botón deshabilitado")
	session.funds("money", "set", 1e6)
	_check(not recipe_card.action_button.disabled, "Receta comprable habilitada")
	var money_before: float = game.run_money
	var price: float = market._recipe_rows.ring.price
	recipe_card.action_button.pressed.emit()
	_check(game.run_money == money_before - price and game.is_recipe_unlocked_this_run("ring"), "Compra receta descuenta exactamente una vez")
	_check(game.is_recipe_active("ring") and recipe_card.action_button.text == "EN CARTA", "La receta comprada entra en producción")
	market.get_node("Panel/VBox/TabContainer").current_tab = 3
	await process_frame
	var tool_card: Control = market._tool_rows.tool_confectioner_knife.card
	_check(tool_card.action_button.is_visible_in_tree() and not tool_card.action_button.disabled, "Herramienta tiene botón comprable visible")
	tool_card.action_button.pressed.emit()
	_check(game.run_equipped_tool == "tool_confectioner_knife" and tool_card.action_button.text == "EN USO", "Compra herramienta equipa y muestra estado")
	session.restore_all()
	debug._refresh_editors()
	_check(not debug._editors.is_empty() and debug._editors[0]["input"].get_ref().text == str(debug._editors[0]["getter"].call()), "Campos visibles muestran los valores restaurados")
	_check(not session.active and get_first_node_in_group("temporary_debug_session") == null, "Restaurar retira sandbox y overrides")
	_check(stats.balance == original_balance and database.get_recipe_data("worm_premium") == original_recipe, "Recursos originales reinstalados")
	_check(save.save_data == save_before and FileAccess.get_file_as_string(save.SAVE_FILE_PATH) == disk_before, "Progresión y guardado originales intactos al salir")
	main.queue_free()
	await process_frame
	print("Revisión Debug / Físicas / Tienda: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)

func _motion(main: Node) -> void:
	var world: Node3D = main._projectile3d_viewport.get_child(0)
	var database: Script = load("res://src/models/catalogs/recipe_database.gd")
	for id: String in ["bear_classic", "worm", "worm_premium", "crocodile"]:
		for spin: Vector3 in [Vector3.ZERO, Vector3(0.4, -0.6, 1.2)]:
			for velocity: Vector2 in [Vector2(0, -300), Vector2(800, -1200)]:
				var mirror: Node3D = load("res://src/game/visuals/projectile3_d.tscn").instantiate()
				world.add_child(mirror)
				mirror.setup_block(database.create_block_recipe(id), false)
				mirror.set_process(false)
				mirror.set_pos2d(Vector2(360, 540))
				mirror.rotation = Vector3(0.2, -0.3, 0.4)
				mirror._spin = spin
				var gummy: Node3D = mirror.get_node("GummyVisual")
				var orientation: Basis = gummy.cube.global_basis.orthonormalized()
				var body := Node2D.new()
				root.add_child(body)
				var ballistic: Node = load("res://src/game/motion/ballistic.gd").new()
				body.add_child(ballistic)
				ballistic.set_physics_process(false)
				ballistic.launch(Vector2(360, 540), velocity, 900, 10, 710, 1500)
				mirror.break_apart(Vector2.RIGHT, ballistic)
				gummy.set_process(false)
				gummy.product_ballistic.set_physics_process(false)
				_check(gummy.product_ballistic.velocity.is_equal_approx(velocity.normalized() * gummy.product_release_speed) and gummy.product_ballistic.gravity == 900 * gummy.product_gravity_scale, "Dirección continua, velocidad propia y gravedad menor: " + id)
				_check(gummy.product.global_basis.orthonormalized().is_equal_approx(orientation) and gummy._product_spin == spin, "Orientación y giro heredados inmediatamente: " + id)
				var angle: Vector3 = gummy.product.rotation
				gummy._process(0.1)
				_check(gummy.product.rotation.is_equal_approx(angle + spin * 0.1), "Giro visible desde el primer frame: " + id)
				gummy._process(0.5)
				_check(gummy.product.basis.orthonormalized().is_equal_approx(Basis.from_euler(orientation.get_euler() + spin * 0.6)), "Movimiento continuo sin pausa ni acomodación frontal: " + id)
				var mesh: MeshInstance3D = gummy.product.find_children("*", "MeshInstance3D", true, false)[0]
				var bend: float = mesh.material_override.get_shader_parameter("product_bend_amount")
				_check(bend > 0 if id in ["worm", "worm_premium", "crocodile"] else bend == 0, "Flexión adaptada a geometría: " + id)
				mirror.queue_free()
				body.queue_free()
	await process_frame
