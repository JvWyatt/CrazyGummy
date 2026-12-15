extends SceneTree
## Cobertura individual del catálogo y entrada táctil por el viewport, sin compras.
var checks := 0
var failures := 0
var host: SubViewport
var game: Node
var stats: Node
var market: Control
var prestige: Control
var capture := false
var tested_icons := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _settle(frames: int = 3) -> void:
	for frame in frames:
		await process_frame

func _touch(point: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = point
	touch.pressed = down
	host.push_input(touch, true)
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = down
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	host.push_input(mouse, true)

func _tap(point: Vector2) -> void:
	_touch(point, true)
	_touch(point, false)

func _helpers(node: Node) -> Array[ShopIconHelp]:
	var result: Array[ShopIconHelp] = []
	for child in node.get_children():
		if child is ShopIconHelp:
			result.append(child)
		else:
			result.append_array(_helpers(child))
	return result

func _test_icon(help: ShopIconHelp, id: String) -> void:
	tested_icons += 1
	var failures_before := failures
	_check(help.help_text.length() >= 15 and help.help_text.length() <= ShopHelpText.MAX_LENGTH and not "\n" in help.help_text, id + ": descripción breve (una frase) e informativa")
	var ancestor := help.target.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(help.target)
		ancestor = ancestor.get_parent()
	await _settle()
	var money_before: float = game.run_money
	var reputation_before: float = root.get_node("SaveManager").get_prestige_points()
	var levels: Dictionary = stats.run_upgrade_levels.duplicate(true)
	var choices: Dictionary = stats.run_upgrade_choices.duplicate(true)
	var active_recipes: Array = game.run_active_recipes.duplicate()
	var tool: String = game.run_equipped_tool
	var point: Vector2 = help.target.get_global_rect().get_center()
	_tap(point)
	await _settle()
	_check(help.is_open(), id + ": el toque abre la ayuda")
	if help.is_open():
		var rect := help.popup.get_global_rect()
		_check(Rect2(Vector2.ZERO, Vector2(host.size)).grow(1).encloses(rect), id + ": texto dentro del viewport")
		_check(not rect.intersects(help.target.get_global_rect()), id + ": no tapa el icono consultado")
		_check(help.popup.get_node("Text").get_line_count() == help.popup.get_node("Text").get_visible_line_count() and help.popup.get_node("Text").get_line_count() <= 3, id + ": sin recortes y como máximo 3 líneas")
		# Cerrar justo encima del botón comprar nunca debe activarlo.
		var row := help.target.get_parent()
		while row != null and not "action_button" in row:
			row = row.get_parent()
		var close_at := Vector2(10, 10)
		if row != null:
			close_at = row.action_button.get_global_rect().get_center()
		_tap(close_at)
		await _settle(1)
		_check(not help.is_open(), id + ": cierre sin atravesar hasta comprar")
	_check(game.run_money == money_before and root.get_node("SaveManager").get_prestige_points() == reputation_before and stats.run_upgrade_levels == levels, id + ": consultar no compra ni modifica niveles")
	_check(stats.run_upgrade_choices == choices and game.run_active_recipes == active_recipes and game.run_equipped_tool == tool, id + ": consultar no elige, produce ni equipa")
	print("ICON ", "OK" if failures == failures_before else "FAIL", " · ", id, " · ", help.target.get_path(), " · ", help.help_text.replace("\n", " / "))

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	await process_frame
	game = root.get_node("GameManager")
	stats = root.get_node("StatsManager")
	root.get_node("SaveManager").reset_save()
	game.start_new_run()
	game.set_process(false)
	game.run_money = 1.0e9
	var recipes: Script = load("res://src/models/catalogs/recipe_database.gd")
	for id: String in recipes.get_sorted_recipe_ids():
		game.unlock_recipe_this_run(id)
	for id: String in stats.get_sorted_tool_ids():
		game.unlock_tool_this_run(id)
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.handle_input_locally = true
	root.add_child(host)
	market = load("res://src/ui/modals/run_upgrade_modal.tscn").instantiate()
	host.add_child(market)
	market.open_modal(1)
	await _settle(8)
	# Todas las ofertas y sus fichas, incluidas contrapartidas y ofertas raras.
	for pool: Array in [ShopOffers.BOOSTS, ShopOffers.SPECIALTIES, ShopOffers.HOLIDAYS]:
		for offer: Dictionary in pool:
			game.shop_offers.assign([{"id": offer["id"], "sold": false}])
			market._rebuild_offers()
			await _settle()
			for help: ShopIconHelp in _helpers(market.offers_list):
				await _test_icon(help, "Oferta " + str(offer["id"]))
	# Mejoras, veinte recetas y diez herramientas, cada ficha y cada ilustración.
	for tab in [1, 2, 3]:
		market.tabs.current_tab = tab
		await _settle()
		var container: Node = [market.items_container, market.recipe_items_container, market.tool_items_container][tab - 1]
		for help: ShopIconHelp in _helpers(container):
			await _test_icon(help, "Puesto %d %s" % [tab, help.help_text.get_slice("\n", 0)])
	# Todas las especializaciones elegidas y las opciones ofrecidas antes de comprar.
	market.tabs.current_tab = 1
	for spec: Dictionary in UpgradeSpecializations.SPECS:
		var key: String = spec["up"]
		stats.run_upgrade_levels[key] = 5
		stats.run_upgrade_choices[key] = {"5": spec["id"]}
		market._update_upgrade_row(key)
		for help: ShopIconHelp in _helpers(market._upgrade_rows[key]["card"].chosen_box):
			await _test_icon(help, "Especialización " + str(spec["id"]))
	for key: String in stats.run_upgrade_definitions:
		market._open_path_picker(key, 10, false)
		await _settle()
		for help: ShopIconHelp in _helpers(market._path_picker):
			await _test_icon(help, "Selector " + key)
		market._close_path_picker()
		await _settle()
	market.hide()
	prestige = load("res://src/ui/modals/prestige_shop_modal.tscn").instantiate()
	host.add_child(prestige)
	prestige.open_modal()
	await _settle(24)
	for help: ShopIconHelp in _helpers(prestige):
		await _test_icon(help, "Prestigio " + help.help_text.get_slice("\n", 0))
	# Texto largo y límites en las cuatro resoluciones de referencia.
	prestige.hide()
	market.show()
	market.tabs.current_tab = 0
	game.shop_offers.assign([{"id": "bolsa_emergencia", "sold": false}])
	market._rebuild_offers()
	var chips_script: Script = load("res://src/ui/components/effect_chips.gd")
	_check(chips_script.from_effects({"golden": 0.005})[0]["text"] == "+0.5%", "La ayuda conserva medios puntos de probabilidad")
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		host.size = resolution
		await _settle(8)
		var help: ShopIconHelp = market.offers_list.get_child(1).art_rect.get_node("ShopIconHelp")
		await _test_icon(help, "Legibilidad %s" % resolution)
		if capture:
			help.open_help()
			await _settle(5)
			await RenderingServer.frame_post_draw
			host.get_texture().get_image().save_png("/tmp/opencode/shop_help_%dx%d.png" % [resolution.x, resolution.y])
			help.dismiss()
		for tab in [1, 2, 3]:
			market.tabs.current_tab = tab
			await _settle()
			var row: Control
			match tab:
				1: row = market._upgrade_rows["damage"]["card"]
				2: row = market._recipe_rows["bear_crown"]["card"]
				3: row = market._tool_rows["tool_crazy_hammer"]["card"]
			for row_help: ShopIconHelp in _helpers(row):
				await _test_icon(row_help, "Resolución %s puesto %d" % [resolution, tab])
		market.hide()
		prestige.show()
		await _settle(8)
		for prestige_help: ShopIconHelp in _helpers(prestige._upgrade_cards["experience"]):
			await _test_icon(prestige_help, "Resolución %s prestigio" % resolution)
		if capture:
			var prestige_help: ShopIconHelp = prestige._upgrade_cards["experience"].get_node("Content/IconHolder/ShopIconHelp")
			prestige_help.open_help()
			await _settle(5)
			await RenderingServer.frame_post_draw
			host.get_texture().get_image().save_png("/tmp/opencode/shop_help_prestige_%dx%d.png" % [resolution.x, resolution.y])
			prestige_help.dismiss()
		prestige.hide()
		market.show()
		market.tabs.current_tab = 0
		await _settle()
	# Clic de PC: con emulate_touch_from_mouse llegan un toque y un ratón REAL por cada gesto.
	var pc_help: ShopIconHelp = market.offers_list.get_child(1).art_rect.get_node("ShopIconHelp")
	var pc_point: Vector2 = pc_help.target.get_global_rect().get_center()
	for down in [true, false]:
		var pc_touch := InputEventScreenTouch.new()
		pc_touch.position = pc_point
		pc_touch.pressed = down
		host.push_input(pc_touch, true)
		var pc_mouse := InputEventMouseButton.new()
		pc_mouse.position = pc_point
		pc_mouse.button_index = MOUSE_BUTTON_LEFT
		pc_mouse.pressed = down
		host.push_input(pc_mouse, true)
	await _settle()
	_check(pc_help.is_open(), "Clic de PC (toque + ratón real) abre y mantiene la ayuda")
	pc_help.dismiss()
	# Los botones de interfaz y navegación no muestran tooltip emergente y siguen siendo botones.
	var buttons := 0
	for container: Node in [market, prestige]:
		for node: Node in container.find_children("*", "Button", true, false):
			buttons += 1
			_check(node.tooltip_text.is_empty(), "Botón sin tooltip: " + str(node.get_path()))
	_check(buttons > 10, "Se inspeccionaron los botones de las tiendas")
	# Arrastrar desde un icono no abre ayuda; desplazar/ocultar la tienda la cierra.
	var source: Control = market.offers_list.get_child(1).art_rect
	var source_help: ShopIconHelp = source.get_node("ShopIconHelp")
	var point := source.get_global_rect().get_center()
	_touch(point, true)
	var drag := InputEventScreenDrag.new()
	drag.position = point + Vector2(0, -60)
	drag.relative = Vector2(0, -60)
	host.push_input(drag, true)
	_touch(drag.position, false)
	_check(not source_help.is_open(), "Arrastrar desde icono no abre descripción")
	source_help.open_help()
	market.hide()
	await _settle()
	_check(not source_help.is_open(), "Ocultar tienda cierra ayuda")
	market.show()
	market.tabs.current_tab = 2
	var scroll: ScrollContainer = market.tabs.get_child(2)
	scroll.scroll_vertical = 0
	await _settle(6)
	var recipe: Control = market._recipe_rows["bear_classic"]["card"].art_rect
	point = recipe.get_global_rect().get_center()
	_touch(point, true)
	drag.position = point + Vector2(0, -80)
	drag.relative = Vector2(0, -80)
	host.push_input(drag, true)
	_touch(drag.position, false)
	_check(scroll.scroll_vertical > 0 and not recipe.get_node("ShopIconHelp").is_open(), "Arrastrar desde icono desplaza la tienda sin abrir ayuda")
	# La ayuda no inutiliza los botones: un toque de compra sigue cobrando una sola vez.
	market.tabs.current_tab = 1
	var upgrade: Control = market._upgrade_rows["damage"]["card"]
	market.tabs.get_child(1).ensure_control_visible(upgrade.action_button)
	await _settle(6)
	var level_before: int = stats.run_upgrade_levels["damage"]
	var cost: float = stats.get_run_upgrade_cost("damage")
	var funds: float = game.run_money
	_tap(upgrade.action_button.get_global_rect().get_center())
	await _settle()
	_check(stats.run_upgrade_levels["damage"] == level_before + 1 and is_equal_approx(game.run_money, funds - cost), "El botón compra una vez después de consultar ayudas")
	print("Inventario: %d iconos consultados; %d ofertas, %d recetas, %d herramientas, %d especializaciones y %d mejoras/ventajas permanentes" % [tested_icons, ShopOffers.BOOSTS.size() + ShopOffers.SPECIALTIES.size() + ShopOffers.HOLIDAYS.size(), market._recipe_rows.size(), market._tool_rows.size(), UpgradeSpecializations.SPECS.size(), prestige._upgrade_cards.size() + prestige._perk_rows.size()])
	recipes = null
	chips_script = null
	host.queue_free()
	await _settle()
	print("Ayudas de tiendas: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
