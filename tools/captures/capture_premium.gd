extends SceneTree
## Capturas reproducibles; ejecutar con XDG_DATA_HOME aislado.
var host: SubViewport
var main: Node

func _initialize() -> void:
	_run.call_deferred()

func _capture(label: String) -> void:
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/premium_%s.png" % label)

func _run() -> void:
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	main = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	await process_frame
	var debug: Node = main.main_menu.get_node("PrestigeDebugPanel")
	debug.session.begin()
	main.session_access.set_debug_overrides(false, false, true)
	main.session_access.initialize({"tickets": 0})
	await _capture("menu")
	main.access_modal.open_modal()
	await _capture("tickets")
	main.access_modal.open_premium()
	await _capture("offer")
	main.access_modal._action.pressed.emit()
	await _capture("confirm")
	main.access_modal.close_modal()
	debug.session.access_action("results")
	await _capture("results_basic")
	main.results_modal.reward_button.pressed.emit()
	await _capture("ad")
	main.access_modal.close_modal()
	main.session_access.set_debug_overrides(false, true, true)
	await _capture("results_premium")
	main.results_modal.hide()
	debug.folded = false
	await _capture("debug")
	host.size = Vector2i(720, 960)
	await _capture("debug_short")
	debug.folded = true
	main.access_modal.open_premium()
	await _capture("offer_short")
	main.access_modal.close_modal()
	main.results_modal.open_modal(root.get_node("SaveManager").save_data["last_result"])
	await _capture("results_short")
	main.results_modal.hide()
	host.size = Vector2i(360, 640)
	main.access_modal.open_premium()
	await _capture("offer_small")
	main.access_modal.close_modal()
	main.results_modal.open_modal(root.get_node("SaveManager").save_data["last_result"])
	await _capture("results_small")
	main.queue_free()
	await process_frame
	host.queue_free()
	await process_frame
	quit()
