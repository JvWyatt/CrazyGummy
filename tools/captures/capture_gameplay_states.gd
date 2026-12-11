extends SceneTree
## Recorre menú, tutorial, partida, pausa y resultados con el juego real.
## Ejecutar SIN --headless y con XDG_DATA_HOME aislado; guarda en /tmp/opencode.
var host: SubViewport
var main: Node
func _initialize() -> void:
	_run.call_deferred()
func _cap(n: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/New_%s.png" % n)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var res := Vector2i(720, int(args[0]) if args.size() > 0 else 1280)
	var game := root.get_node("GameManager")
	var save := root.get_node("SaveManager")
	host = SubViewport.new()
	host.size = res
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	main = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	await _cap("01_menu", 1.2)
	main.main_menu._on_play_pressed()
	await _cap("02_howto")
	main.how_to_play_modal._on_action_pressed()
	await _cap("03_daybanner", 0.5)
	game.run_unlocked_recipes.assign(["bear_classic", "ring", "worm", "heart"])
	await _cap("04_play", 2.6)
	# Trazo real sobre los cubos vivos.
	var sw = main.swipe_controller
	for i in 5:
		var blocks := get_nodes_in_group("gummy_blocks")
		for b in blocks:
			if is_instance_valid(b) and b.global_position.y < res.y - 100 and b.global_position.y > 250:
				sw._start_drag(b.global_position + Vector2(-120, 40))
				sw._process_drag(b.global_position + Vector2(120, -40))
				sw._end_drag()
		await create_timer(0.35).timeout
	sw._start_drag(Vector2(100, 800))
	sw._process_drag(Vector2(360, 700))
	sw._process_drag(Vector2(600, 520))
	await _cap("05_swipe", 0.05)
	sw._end_drag()
	game.register_gummy_produced(load("res://src/models/catalogs/recipe_database.gd").get_recipe_data("bear_classic"), 12.0, true)
	main.game_feel._on_stroke_combo(3, Vector2.ZERO)
	main.game_feel._on_candy_struck(Vector2.ZERO, "penalty")
	await _cap("06_candy", 0.12)
	game.round_time_left = 3.4
	game.order_target = 500.0
	game.daily_goal_reached = false
	await _cap("07_countdown", 0.6)
	main.hud.open_pause()
	main.hud._on_settings_button_pressed()
	await _cap("08_pause_settings")
	main.hud._on_settings_back_pressed()
	main.hud._on_continue_pressed()
	game.order_target = 5000.0
	game.order_progress = 12.0
	game.round_time_left = 0.01
	await _cap("09_results", 1.2)
	main.results_modal._on_continue_pressed()
	save.save_data["achievements"]["metrics"]["best_day"] = 12
	main.main_menu.hide()
	main.main_menu.show()
	await _cap("10_menu_record", 1.0)
	print("OK")
	quit()
