extends SceneTree
var host: SubViewport
func _initialize() -> void:
	_run.call_deferred()
func _capture(label: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/integral_%s.png" % label)
func _run() -> void:
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	root.get_node("SettingsManager").mark_tutorial_seen()
	await _capture("menu")
	main.session_access.set_debug_overrides(false, false, true)
	main.session_access.initialize({"tickets": 0})
	main.access_modal.open_modal()
	await _capture("tickets")
	main.session_access.request_ad(SessionAccess.REWARDED)
	await _capture("ad")
	main.access_modal.close_modal()
	main.session_access.set_debug_overrides(true, false, true)
	main._on_start_game_requested()
	var game: Node = root.get_node("GameManager")
	game.set_process(false)
	game.is_round_active = false
	game.current_order = 5
	game.run_money = 10000.0
	game.order_target = 10.0
	game.order_progress = 30.0
	game._on_day_completed()
	main.run_upgrade_modal.open_modal(5)
	await _capture("gift")
	main.run_upgrade_modal.hide()
	main._show_main_menu()
	main.main_menu.get_node("PrestigeDebugPanel").folded = false
	main.main_menu.get_node("PrestigeDebugPanel").tabs.current_tab = 8
	await _capture("debug")
	quit()
