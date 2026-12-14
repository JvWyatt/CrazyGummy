extends SceneTree
## Pantallas reales del navegador de revisión. Nunca usar datos personales.
var host: SubViewport

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/opencode/"):
		push_error("Se requiere XDG_DATA_HOME aislado bajo /tmp/opencode/")
		quit(2)
		return
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	host.add_child(main)
	for frame in range(8): await process_frame
	var debug: Control = main.get_node("MainMenu/PrestigeDebugPanel")
	debug._open_review()
	var review: CanvasLayer = main.get_node("DebugReview")
	var output := "/tmp/opencode/stabilization-captures"
	DirAccess.make_dir_recursive_absolute(output)
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		host.size = resolution
		for id: String in ["menu", "menu_premium", "pause", "tickets:0", "tickets:5", "tickets_partial", "ad", "result_failed", "result_premium", "market:1:1", "credits", "post100"]:
			var index := 0
			for row: Dictionary in review.rows:
				if row.id == id: break
				index += 1
			review.open_at(index)
			await create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			var path := "%s/%s_%dx%d.png" % [output, id.replace(":", "_"), resolution.x, resolution.y]
			var error := host.get_texture().get_image().save_png(path)
			print("Captura ", path, " · ", error_string(error))
		review.details.show()
		review._fit()
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		host.get_texture().get_image().save_png("%s/registro_%dx%d.png" % [output, resolution.x, resolution.y])
		review.details.hide()
	review.close_review()
	main.queue_free()
	await process_frame
	host.queue_free()
	await process_frame
	quit()
