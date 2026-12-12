extends SceneTree
## Integración: las 30 ilustraciones conservan azul, alpha exterior, presencia y UX.
## -- --capture genera páginas renderizadas del mercado en las cuatro resoluciones.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _settle() -> void:
	for frame in 12:
		await process_frame

func _run() -> void:
	var game := root.get_node("GameManager")
	var stats := root.get_node("StatsManager")
	var recipes: Script = load("res://src/models/catalogs/recipe_database.gd")
	var art: Script = load("res://src/ui/theme/collection_art.gd")
	var ids: Array = recipes.get_sorted_recipe_ids() + stats.get_sorted_tool_ids()
	_check(ids.size() == 30 and art.TEXTURES.size() == ids.size(), "Arte completo para20 recetas y10 herramientas")
	for id: String in ids:
		var texture: Texture2D = art.texture_for(id)
		_check(texture != null, "Ilustración para " + id)
		if texture == null:
			continue
		_check(texture == art.texture_for(id), "Se reutiliza la misma textura: " + id)
		_check(texture.resource_path.get_file() == id + ".png", "Ruta ligada al ID canónico: " + id)
		var image: Image = texture.get_image()
		_check(maxi(image.get_width(), image.get_height()) <= 512, "Textura UI optimizada: " + id)
		_check(image.get_pixel(0, 0).a == 0.0 and image.get_pixel(image.get_width() - 1, image.get_height() - 1).a == 0.0, "Sin rectángulo gris exterior: " + id)
		var blue: Color = image.get_pixel(image.get_width() / 2, int(image.get_height() * 0.04))
		_check(blue.a > 0.98 and blue.b > blue.r + 0.1, "La placa azul permanece opaca: " + id)
	game.start_new_run()
	game.set_process(false)
	game.run_money = 1.234e24
	for id: String in recipes.get_sorted_recipe_ids():
		game.unlock_recipe_this_run(id)
	for id: String in stats.get_sorted_tool_ids():
		game.unlock_tool_this_run(id)
	var host := SubViewport.new()
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.size = Vector2i(720, 1280)
	root.add_child(host)
	var market: Control = load("res://src/ui/modals/run_upgrade_modal.tscn").instantiate()
	host.add_child(market)
	market.open_modal(100)
	await _settle()
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		host.size = resolution
		for tab in [2, 3]:
			var tabs: TabContainer = market.get_node("Panel/VBox/TabContainer")
			tabs.current_tab = tab
			await _settle()
			var scroll: ScrollContainer = tabs.get_current_tab_control()
			for row in scroll.get_node("ItemsGrid").get_children():
				var id: String = row.get_meta("item_id")
				_check(row.art_rect.texture == art.texture_for(id) and row.art_rect.is_visible_in_tree(), "Arte correcto y visible: " + id)
				_check(row.art_rect.size.x >= 80 and row.art_rect.size.y >= 80, "Arte legible: " + id + " " + str(resolution))
				_check(row.art_rect.flip_h == (id in ["fish", "dragon_premium"]), "Dirección del icono oficial coherente: " + id)
				_check(row.action_button.is_visible_in_tree() and row.action_button.size.y >= 48, "Acción visible con área táctil: " + id)
				_check(row.size.x <= scroll.size.x + 1.0, "La fila cabe sin scroll horizontal: " + id)
		print("Ilustraciones comprobadas: ", resolution)
	game.start_new_run()
	game.run_money = 999999.0
	market._rebuild_ui()
	await _settle()
	var fresh_ids: Array = recipes.get_sorted_recipe_ids()
	var buyable: Control = market._recipe_rows[str(fresh_ids[1])]["card"]
	var blocked: Control = market._recipe_rows[str(fresh_ids[2])]["card"]
	_check(not buyable.is_locked and buyable.action_button.text == "$" + (root.get_node("UiTheme") as Node).call("format_money", float(market._recipe_rows[str(fresh_ids[1])]["price"])), "La comprable muestra datos y precio")
	_check(blocked.is_locked and blocked.name_label.text == "Por descubrir" and blocked.art_rect.self_modulate.r < 0.2, "La bloqueada solo enseña su silueta")
	var tool_ids: Array = stats.get_sorted_tool_ids()
	_check(not market._tool_rows[tool_ids[1]]["card"].is_locked, "La siguiente herramienta está disponible")
	_check(market._tool_rows[tool_ids[2]]["card"].is_locked and market._tool_rows[tool_ids[3]]["card"].is_locked, "Las posteriores siguen bloqueadas")
	market.queue_free()
	host.queue_free()
	await _settle()
	print("Colección ilustrada: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
