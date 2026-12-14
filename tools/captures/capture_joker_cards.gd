extends SceneTree
## Hoja de comodines para revisar la composición: por cada rareza, la carta de nombre más largo y la de
## descripción más larga, a tres anchos. Ejecutar SIN --headless. Salida: /tmp/opencode/UI2_jokers.png

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(1000, 1500)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var theme_holder := Control.new()
	theme_holder.theme = load("res://src/ui/theme/game_ui_theme.tres")
	theme_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(theme_holder)
	var background := ColorRect.new()
	background.color = Color("#160b2a")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	theme_holder.add_child(background)
	var box := VBoxContainer.new()
	box.position = Vector2(10, 10)
	box.add_theme_constant_override("separation", 10)
	theme_holder.add_child(box)
	var picks: Array[Dictionary] = []
	for rarity: String in CardDatabase.RARITIES:
		var pool: Array = CardDatabase.ALL_CARDS.filter(func(c: Dictionary) -> bool: return c["rarity"] == rarity)
		if pool.is_empty():
			continue
		var by_title: Dictionary = pool[0]
		var by_desc: Dictionary = pool[0]
		for card: Dictionary in pool:
			if str(card["title"]).length() > str(by_title["title"]).length():
				by_title = card
			if str(card["desc"]).length() > str(by_desc["desc"]).length():
				by_desc = card
		picks.append(by_title)
		picks.append(by_desc)
	for card_width: float in [200.0, 150.0, 112.0]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		for pick: Dictionary in picks:
			var card := JokerCard.new()
			row.add_child(card)
			card.setup(pick, card_width, "Negocio 0/3")
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/UI2_jokers.png")
	for pick: Dictionary in picks:
		print(pick["rarity"], " | ", pick["title"], " | ", pick["desc"])
	quit()
