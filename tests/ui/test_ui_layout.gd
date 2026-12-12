extends SceneTree
## Prueba de integración: contenido real, textos largos y distintas proporciones.
## Ejecutar con XDG_DATA_HOME aislado, como test_shop_stats.gd.

var failures: int = 0
var checks: int = 0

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

func _gesture(control: Control, end_position: Vector2, device: int = 0) -> void:
	var press := InputEventScreenTouch.new()
	press.device = device
	press.pressed = true
	press.position = Vector2(20, 20)
	control.gui_input.emit(press)
	var release := InputEventScreenTouch.new()
	release.device = device
	release.position = end_position
	control.gui_input.emit(release)

func _gesture_gui(control: Control, end_position: Vector2) -> void:
	for step: Array in [[true, Vector2(20, 20)], [false, end_position]]:
		var event := InputEventScreenTouch.new()
		event.pressed = step[0]
		event.position = step[1]
		control._gui_input(event)

func _check_bounds(control: Control, bounds: Rect2, context: String) -> void:
	var rect: Rect2 = control.get_global_transform() * Rect2(Vector2.ZERO, control.size)
	_check(bounds.grow(2).encloses(rect), context + " fuera de pantalla: " + str(rect))

func _check_content(node: Node, context: String) -> void:
	if node is Control and not node.is_visible_in_tree():
		return
	if node is Label and node.get_parent() is Container:
		_check(node.size.x + 1 >= node.get_minimum_size().x, context + ": texto sin ancho " + str(node.get_path()))
		_check(node.size.y + 1 >= node.get_minimum_size().y, context + ": texto sin alto " + str(node.get_path()))
	if node is ScrollContainer:
		_check(node.get_h_scroll_bar().max_value <= node.size.x + 2, context + ": scroll horizontal inesperado")
	for child in node.get_children():
		if node is Container and not node is ScrollContainer and child is Control and child.is_visible_in_tree():
			var container_bounds: Rect2 = node.get_global_transform() * Rect2(Vector2.ZERO, node.size)
			_check_bounds(child, container_bounds, context + " " + str(child.get_path()))
		_check_content(child, context)

func _check_typography(node: Node, theme: Theme) -> void:
	if node is Label or node is Button or node is TabContainer or node is RichTextLabel:
		var font_key: StringName = &"normal_font" if node is RichTextLabel else &"font"
		var role: StringName = node.theme_type_variation if not node.theme_type_variation.is_empty() else StringName(node.get_class())
		_check(not node.has_theme_font_override(font_key), "Sin fuente local: " + str(node.get_path()))
		_check(not node.has_theme_font_size_override("font_size"), "Sin tamaño tipográfico local: " + str(node.get_path()))
		_check(node.get_theme_font(font_key) == theme.get_font(font_key, role), "Fuente heredada del rol global: " + str(node.get_path()))
	for child in node.get_children():
		_check_typography(child, theme)

func _run() -> void:
	var game := root.get_node("GameManager")
	var save := root.get_node("SaveManager")
	game.start_new_run()
	save.save_active_run(game.capture_run_state())
	game.run_money = 123456789.0
	save.save_data["prestige_points"] = 123456789.0
	save.save_data["best_clients_in_day"] = 87
	var scenes: Array[Control] = []
	var host := SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var scene_paths := {
		"MainMenu": "res://src/ui/screens/main_menu.tscn",
		"HUD": "res://src/ui/hud/hud.tscn",
		"RunUpgradeModal": "res://src/ui/modals/run_upgrade_modal.tscn",
		"PrestigeShopModal": "res://src/ui/modals/prestige_shop_modal.tscn",
		"StatsModal": "res://src/ui/modals/stats_modal.tscn",
		"ProgressModal": "res://src/ui/modals/progress_modal.tscn",
		"CardsModal": "res://src/ui/modals/cards_modal.tscn",
		"AchievementsModal": "res://src/ui/modals/achievements_modal.tscn",
		"ResultsModal": "res://src/ui/modals/results_modal.tscn",
		"CardSelectionModal": "res://src/ui/modals/card_selection_modal.tscn",
		"CreditsModal": "res://src/ui/modals/credits_modal.tscn",
		"ConfirmDialog": "res://src/ui/components/confirm_dialog.tscn",
		"HowToPlayModal": "res://src/ui/modals/how_to_play_modal.tscn",
	}
	for name in ["MainMenu", "HUD", "RunUpgradeModal", "PrestigeShopModal", "StatsModal", "ProgressModal", "CardsModal", "AchievementsModal", "ResultsModal", "CardSelectionModal", "CreditsModal", "ConfirmDialog", "HowToPlayModal"]:
		var scene: Control = load(scene_paths[name]).instantiate()
		host.add_child(scene)
		scenes.append(scene)
		match name:
			"RunUpgradeModal": scene.open_modal(100)
			"PrestigeShopModal", "StatsModal", "ProgressModal", "AchievementsModal": scene.open_modal()
			"CardsModal":
				scene.open_discovered_cards()
				scene._refresh_cards([CardDatabase.ALL_CARDS[0]["id"], CardDatabase.ALL_CARDS[1]["id"]])
			"ResultsModal": scene.open_modal({"money_generated": 123456789.0, "earned_prestige": 123456.0})
			"CardSelectionModal": scene.open_modal(99)
			"ConfirmDialog": scene.open("RENUNCIAR AL NEGOCIO", "¿Seguro que quieres renunciar a este negocio?\nPerderás el progreso del día actual.", "RENUNCIAR", "CONTINUAR JUGANDO")
			"CreditsModal": scene.visible = true
			"HowToPlayModal": scene.open_modal(true)
	await _settle()
	var theme: Theme = load("res://src/ui/theme/game_ui_theme.tres")
	for scene in scenes:
		_check_typography(scene, theme)
	var upgrade_card: Control = scenes[2]._upgrade_rows["damage"]["card"]
	var before_stat: String = upgrade_card.current_stat_label.text
	var before_money: float = game.run_money
	upgrade_card.action_button.pressed.emit()
	_check(game.run_money < before_money, "Comprar desde la tarjeta descuenta el precio")
	_check(upgrade_card.current_stat_label.text != before_stat, "La compra actualiza el valor mostrado sin reconstruir la tarjeta")
	var recipe_row: Control = scenes[2].get_node("Panel/VBox/TabContainer/Recetas/ItemsGrid").get_child(0)
	_check(recipe_row.art_rect.texture.resource_path == "res://assets/ui/collection/bear_classic.png", "La receta muestra su ilustración proporcionada")
	for row in scenes[2].get_node("Panel/VBox/TabContainer/Herramientas/ItemsGrid").get_children():
		if row.is_locked:
			_check(row.name_label.text == "Por descubrir" and row.action_button.disabled, "Bloqueo sin nombres que revelen contenido")
	for card in scenes[9].get_node("Panel/VBox/CardsHBox").get_children():
		_check(card is JokerCard and absf(card.custom_minimum_size.y / card.custom_minimum_size.x - JokerCard.ASPECT) < 0.01, "Los comodines conservan proporción de naipe")
	var thumb: Control = scenes[6].get_node("Panel/VBox/ScrollContainer/CardsGrid").get_child(0)
	var preview_count := {"value": 0}
	thumb.tapped.connect(func(_data): preview_count["value"] += 1)
	_gesture_gui(thumb, Vector2(20, 100))
	_check(preview_count["value"] == 0, "Arrastrar no abre el detalle de comodines")
	_gesture_gui(thumb, Vector2(20, 20))
	_check(preview_count["value"] == 1, "Un toque abre exactamente un detalle")
	_check(thumb.tooltip_text.contains(CardDatabase.ALL_CARDS[0]["desc"]), "PC dispone de descripción al hacer hover")
	await _settle()
	_check(scenes[6].get_node("CardTooltip/Text").text.contains(CardDatabase.ALL_CARDS[0]["desc"]), "El toque usa un tooltip de texto")
	scenes[6]._close_detail()
	var safe_layout := Node.new()
	safe_layout.set_script(load("res://src/ui/layout/safe_area_layout.gd"))
	var safe_targets: Array[NodePath] = [NodePath("../HUD/TopContainer"), NodePath("../HUD/BottomContainer")]
	safe_layout.targets = safe_targets
	safe_layout.preview_insets = Vector4(0, 48, 0, 32)
	host.add_child(safe_layout)
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		host.size = resolution
		await _settle()
		var bounds := Rect2(Vector2.ZERO, Vector2(resolution))
		for scene in scenes:
			var context := scene.name + " " + str(resolution)
			var panel: Control = scene.get_node_or_null("Panel")
			if panel:
				_check_bounds(panel, bounds, context)
				_check(absf(panel.position.y + panel.size.y * 0.5 - resolution.y * 0.5) <= 2.0, context + ": modal centrado")
				if scene.name in ["CardsModal", "ProgressModal", "ResultsModal"]:
					_check(panel.size.y < resolution.y * 0.8, context + ": modal compacto")
			_check_content(scene, context)
			if scene.name == "MainMenu":
				_check_bounds(scene.get_node("CenterVBox"), bounds, context)
			if scene.name == "HUD":
				_check_bounds(scene.get_node("TopContainer"), bounds, context)
				_check_bounds(scene.get_node("BottomContainer"), bounds, context)
				_check(scene.get_node("TopContainer").offset_top == 72.0, "Área segura superior sin acumulación")
				_check(scene.get_node("BottomContainer").offset_bottom == -56.0, "Área segura inferior sin acumulación")
				var corners: Control = scene.get_node("BottomContainer/CornersHBox")
				var tool_box: Control = corners.get_node("ToolPanel")
				var streak_box: Control = corners.get_node("StreakPanel")
				_check(tool_box.position.x < 2.0 and absf(streak_box.position.x + streak_box.size.x - corners.size.x) < 2.0, "Herramienta y racha en las esquinas inferiores")
		# Comprueba también las pestañas que nacen ocultas.
		var market: Control = scenes[2]
		market.get_node("Panel/VBox/TabContainer").current_tab = 0
		await _settle()
		for tab in 4:
			market.get_node("Panel/VBox/TabContainer").current_tab = tab
			await _settle()
			_check_content(market, "Mercado pestaña " + str(tab) + " " + str(resolution))
		var selection: Control = scenes[9]
		selection.select_card(selection.cards_container.get_child(0).data)
		await _settle()
		_check_content(selection, "Selección de comodín " + str(resolution))
		var gallery: Control = scenes[6]
		gallery._open_detail(CardDatabase.ALL_CARDS.back())
		await _settle()
		_check(gallery.get_node("CardTooltip/Text").text.ends_with(CardDatabase.ALL_CARDS.back()["desc"]), "El toque muestra únicamente texto descriptivo")
		_check_bounds(gallery.get_node("CardTooltip"), bounds, "Tooltip dentro de pantalla")
		_check_content(gallery, "Detalle de comodín " + str(resolution))
		gallery._close_detail()
		var menu: Control = scenes[0]
		menu._on_settings_pressed()
		await _settle()
		_check_content(menu, "Ajustes de menú " + str(resolution))
		_check_bounds(menu.get_node("SettingsPanel/SettingsCard"), bounds, "Ajustes de menú")
		menu._on_settings_closed()
		var hud: Control = scenes[1]
		hud._on_pause_button_pressed()
		await _settle()
		_check_content(hud, "Pausa " + str(resolution))
		_check_bounds(hud.get_node("PausePanel/Card"), bounds, "Pausa")
		hud._on_settings_button_pressed()
		await _settle()
		_check_content(hud, "Ajustes de pausa " + str(resolution))
		hud._on_continue_pressed()
		var capture_directory: String = "/tmp/opencode"
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--capture-dir="):
				capture_directory = argument.trim_prefix("--capture-dir=")
		if "--capture" in OS.get_cmdline_user_args() and (capture_directory == "/tmp/opencode" or resolution == Vector2i(720, 1280)):
			for scene in scenes:
				scene.visible = false
			for scene in scenes:
				scene.visible = true
				if scene == market:
					var tab_names := ["Ofertas", "Mejoras", "Recetas", "Herramientas"]
					for tab in 4:
						market.get_node("Panel/VBox/TabContainer").current_tab = tab
						await _settle()
						await RenderingServer.frame_post_draw
						host.get_texture().get_image().save_png("%s/Mercado%s_%dx%d.png" % [capture_directory, tab_names[tab], resolution.x, resolution.y])
					market.get_node("Panel/VBox/TabContainer").current_tab = 0
				await create_timer(0.5).timeout
				await RenderingServer.frame_post_draw
				host.get_texture().get_image().save_png("%s/%s_%dx%d.png" % [capture_directory, scene.name, resolution.x, resolution.y])
				scene.visible = false
			for scene in scenes:
				scene.visible = true
		print("Layout comprobado: ", resolution)
	for scene in scenes:
		scene.queue_free()
	safe_layout.queue_free()
	host.queue_free()
	for player in root.get_node("SoundManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await _settle()
	print("UI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)
