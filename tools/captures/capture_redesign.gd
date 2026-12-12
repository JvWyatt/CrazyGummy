extends SceneTree
## Recorre el flujo completo con el juego real y guarda capturas en /tmp/opencode:
## HUD, cierre de día con comodines, mercado (4 puestos), prestigio y logros.
## Ejecutar SIN --headless y con XDG_DATA_HOME aislado.

var host: SubViewport
var main: Node

func _initialize() -> void:
	_run.call_deferred()

func _cap(name: String, wait: float = 0.7) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/Redesign_%s.png" % name)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var res := Vector2i(720, int(args[0]) if args.size() > 0 else 1280)
	var game := root.get_node("GameManager")
	var save := root.get_node("SaveManager")
	var stats := root.get_node("StatsManager")
	var ach := root.get_node("AchievementManager")
	host = SubViewport.new()
	host.size = res
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	main = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	root.get_node("SettingsManager").mark_tutorial_seen()
	await _cap("01_menu", 1.0)
	main.main_menu.start_game_requested.emit()
	game.unlock_recipe_this_run("ring")
	game.unlock_recipe_this_run("worm")
	await _cap("02_banner", 0.5)
	await create_timer(2.0).timeout
	var sw = main.swipe_controller
	for i in 4:
		for b in get_nodes_in_group("gummy_blocks"):
			if is_instance_valid(b) and b.global_position.y < res.y - 150 and b.global_position.y > 330:
				sw._start_drag(b.global_position + Vector2(-100, 30))
				sw._process_drag(b.global_position + Vector2(100, -30))
				sw._end_drag()
		await create_timer(0.3).timeout
	game.order_progress = 6.0
	game.order_target = 20.0
	main.hud._on_order_progress_changed(game.order_progress, game.order_target)
	await _cap("03_hud", 0.3)
	game.order_target = 5.0
	game.order_progress = 40.0
	game.run_money = 120.0
	game.current_streak = 12
	game._end_round_and_validate()
	for i in 3:
		stats.apply_card_upgrade("x%d" % i, "damage", 0.05, "t")
	main.card_selection_modal.cards_container.get_child_count()
	await _cap("04_cards", 1.0)
	var sel = main.card_selection_modal
	sel.select_card(sel.cards_container.get_child(1).data)
	await _cap("05_cards_selected", 0.5)
	sel.choose_button.pressed.emit()
	game.run_money = 400.0
	await _cap("06_market_carreta", 0.9)
	var tabs: TabContainer = main.run_upgrade_modal.get_node("Panel/VBox/TabContainer")
	for t in [1, 2, 3]:
		tabs.current_tab = t
		await _cap("07_market_%d" % t, 0.6)
	main.run_upgrade_modal.hide()
	save.save_data["prestige_points"] = 40.0
	for k in ["experience", "expert_hand", "good_provider"]:
		save.set_prestige_level(k, 2)
	main.main_menu.show()
	main.game_world.hide()
	main.hud.hide()
	main.prestige_shop_modal.open_modal()
	await _cap("08_prestige", 0.8)
	main.prestige_shop_modal.hide()
	ach.set_metric("best_day", 12.0)
	ach.set_metric("gummies_produced", 900.0)
	ach.set_flag("golden_jackpot")
	main.achievements_modal.open_modal()
	await _cap("09_achievements", 0.8)
	main.achievements_modal.scroll.scroll_vertical = 700
	await _cap("10_achievements_chain", 0.4)
	main.achievements_modal.hide()
	main.hud.show()
	main.hud._on_achievement_unlocked("x", ach.get_definition("quincena"))
	main.hud.show()
	await _cap("11_toast", 0.7)
	main.cards_modal.open_discovered_cards()
	await _cap("12_gallery", 0.7)
	print("OK")
	quit()
