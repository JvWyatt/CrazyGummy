extends SceneTree
# Formato/HUD y presentación física visual. XDG_DATA_HOME aislado.
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var ui: Node = root.get_node("UiTheme")
	var stats: Node = root.get_node("StatsManager")
	root.get_node("GameManager").set_process(false)
	root.get_node("SoundManager").is_sound_enabled = false
	for pair: Array in [[1000.0,"1K"],[10000.0,"10K"],[1e6,"1M"],[1e9,"1B"],[1e12,"1T"],[1e15,"1Qa"],[1e18,"1Qi"],[1e21,"1Sx"],[1e24,"1Sp"],[-1000.0,"-1K"],[999999.0,"1M"]]:
		_check(ui.format_stat(pair[0]) == pair[1] and ui.format_money(pair[0]) == pair[1] and ui.format_count(pair[0]) == pair[1], "Escala común: " + pair[1])
	_check(ui.format_stat(0.25) == "0.3" and ui.format_compact(9) == "9" and ui.format_money(75) == "75.0", "Decimales pequeños y precisión monetaria conservados")
	var hud: Control = load("res://src/ui/hud/hud.tscn").instantiate()
	root.add_child(hud)
	var art: Script = load("res://src/ui/theme/collection_art.gd")
	for id: String in stats.get_sorted_tool_ids():
		root.get_node("GameManager").set_equipped_tool_this_run(id)
		_check(hud.tool_icon.texture == art.texture_for(id), "Icono oficial de tienda: " + id)
		_check(not hud.tool_power_label.text.contains("Potencia") and not hud.tool_power_label.text.contains("crítico") and hud.tool_power_label.text.contains(" | ×"), "HUD sin nombres ni etiquetas: " + id)
	stats.card_damage_multiplier = 1000.0
	stats.invalidate_stat_cache()
	stats.stats_updated.emit()
	_check(hud.tool_power_label.text.contains("K"), "Potencia grande compacta en HUD")
	var bodies: Array[Node2D] = []
	var motions: Array[Node] = []
	for path: String in ["res://src/game/motion/ballistic.gd", "res://src/game/motion/gummy_product_motion.gd"]:
		var body := Node2D.new()
		root.add_child(body)
		var motion: Node = load(path).new()
		body.add_child(motion)
		motion.set_physics_process(false)
		motion.launch(Vector2(360, 500), Vector2(120, 600), 1161.6, 10, 710, 99999)
		bodies.append(body)
		motions.append(motion)
	motions[1].gravity *= 0.6
	_check(motions[0].velocity == motions[1].velocity, "Velocidad inicial completa conservada")
	for step in range(60):
		for motion in motions:
			motion._physics_process(1.0 / 60.0)
	_check(is_equal_approx(bodies[0].position.x, bodies[1].position.x), "Movimiento lateral sin amortiguación")
	_check(bodies[1].position.y > 800 and bodies[1].position.y < bodies[0].position.y - 300, "Caída visiblemente menor sin flotación")
	_check(motions[0].gravity == 1161.6, "Gravedad del cubo sin cambios")
	if "--capture" in OS.get_cmdline_user_args():
		root.size = Vector2i(720, 1280)
		root.content_scale_size = Vector2i(720, 1280)
		hud._on_round_time_changed(60.0)
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/opencode/hud_tool_compact.png")
	for body in bodies:
		body.queue_free()
	hud.queue_free()
	await process_frame
	print("Formato y presentación: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
