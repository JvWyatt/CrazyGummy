extends SceneTree
## Capturas de las tiendas reales; la interacción se valida en test_shop_icon_help.
var host: SubViewport

func _initialize() -> void:
	_run.call_deferred()

func _settle() -> void:
	for frame in 5:
		await process_frame

func _capture(target: Control, label: String) -> void:
	var ancestor := target.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(target)
		ancestor = ancestor.get_parent()
	await _settle()
	var help: ShopIconHelp = target.get_node("ShopIconHelp")
	help.open_help()
	await _settle()
	await RenderingServer.frame_post_draw
	var path := "/tmp/opencode/shop_help_%s_%dx%d.png" % [label, host.size.x, host.size.y]
	print("Captura ", path, " · ", error_string(host.get_texture().get_image().save_png(path)))
	help.dismiss()

func _run() -> void:
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/opencode/"):
		push_error("Las capturas requieren datos aislados bajo /tmp/opencode/")
		quit(2)
		return
	await process_frame
	var game := root.get_node("GameManager")
	game.start_new_run()
	game.set_process(false)
	game.run_money = 100000.0
	game.unlock_recipe_this_run("ring")
	game.unlock_tool_this_run("tool_confectioner_knife")
	host = SubViewport.new()
	host.size = Vector2i(720, 1280)
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(host)
	var market: Control = load("res://src/ui/modals/run_upgrade_modal.tscn").instantiate()
	var prestige: Control = load("res://src/ui/modals/prestige_shop_modal.tscn").instantiate()
	host.add_child(market)
	host.add_child(prestige)
	market.open_modal(1)
	game.shop_offers.assign([{"id": "bolsa_emergencia", "sold": false}])
	market._rebuild_offers()
	# Esperar la animación inicial, que no forma parte de la captura estática.
	await create_timer(0.3).timeout
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		host.size = resolution
		prestige.hide()
		market.show()
		market.tabs.current_tab = 0
		await _settle()
		await _capture(market.offers_list.get_child(1).art_rect, "ofertas")
		market.tabs.current_tab = 1
		await _settle()
		await _capture(market._upgrade_rows["damage"]["card"].chips_box.get_child(0), "mejoras")
		market.tabs.current_tab = 2
		await _settle()
		await _capture(market._recipe_rows["ring"]["card"].chips_box.get_child(2), "recetas")
		market.tabs.current_tab = 3
		await _settle()
		await _capture(market._tool_rows["tool_confectioner_knife"]["card"].art_rect, "taller")
		market.hide()
		prestige.open_modal()
		await create_timer(0.3).timeout
		await _capture(prestige._upgrade_cards["experience"].get_node("Content/IconHolder"), "prestigio")
	host.queue_free()
	await process_frame
	quit()
