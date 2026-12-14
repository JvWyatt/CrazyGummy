extends SceneTree
## Capturas de la pestaña Mejoras: estado inicial, con hitos y Maestría, y selector de camino.
## Ejecutar SIN --headless y con XDG_DATA_HOME aislado.

var host: SubViewport

func _initialize() -> void:
	_run.call_deferred()

func _cap(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/Upgrades_%s.png" % name)

func _run() -> void:
	var game := root.get_node("GameManager")
	var stats := root.get_node("StatsManager")
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	root.get_node("SettingsManager").mark_tutorial_seen()
	await create_timer(0.8).timeout
	main.main_menu.start_game_requested.emit()
	await create_timer(0.8).timeout
	game.current_order = 4
	game.run_money = 500.0
	var market: Control = main.run_upgrade_modal
	market.open_modal(3)
	market.get_node("Panel/VBox/TabContainer").current_tab = 1
	await _cap("1_inicio", 0.9)
	# Niveles variados: especializaciones elegidas y barras a mitad de ciclo.
	stats.run_upgrade_levels["damage"] = 2
	stats.run_upgrade_levels["energy_max"] = 4
	for tier in [5, 10]:
		if int(stats.run_upgrade_levels["energy_max"]) >= tier:
			stats._set_choice("energy_max", tier, stats.get_choice_offers("energy_max", tier)[0].id)
	stats.run_upgrade_levels["luck"] = 6
	for tier in [5, 10]:
		if int(stats.run_upgrade_levels["luck"]) >= tier:
			stats._set_choice("luck", tier, stats.get_choice_offers("luck", tier)[0].id)
	stats.run_upgrade_levels["money"] = 12
	for tier in [5, 10]:
		if int(stats.run_upgrade_levels["money"]) >= tier:
			stats._set_choice("money", tier, stats.get_choice_offers("money", tier)[0].id)
	stats.run_upgrade_levels["launch_rate"] = 7
	for tier in [5, 10]:
		if int(stats.run_upgrade_levels["launch_rate"]) >= tier:
			stats._set_choice("launch_rate", tier, stats.get_choice_offers("launch_rate", tier)[0].id)
	stats.invalidate_stat_cache()
	stats.stats_updated.emit()
	await _cap("2_niveles", 0.8)
	market.get_node("Panel/VBox/TabContainer/Mejoras").scroll_vertical = 4000
	await _cap("2b_maestria", 0.6)
	market._on_buy_upgrade("damage")
	await _cap("3_selector", 0.8)
	host.get_texture().get_image()
	quit()
