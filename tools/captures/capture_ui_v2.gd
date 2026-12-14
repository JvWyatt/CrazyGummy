extends SceneTree
## Capturas de revisión: botones de cierre, Estadísticas, selección de comodines y mercado.
## Ejecutar SIN --headless y con XDG_DATA_HOME aislado. Argumento opcional: alto (por defecto 1280).

var host: SubViewport
var tag: String = ""

func _initialize() -> void:
	_run.call_deferred()

func _cap(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png("/tmp/opencode/UI2_%s%s.png" % [name, tag])

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var height: int = int(args[0]) if args.size() > 0 else 1280
	var width: int = int(args[1]) if args.size() > 1 else 720
	tag = "" if height == 1280 and width == 720 else "_%dx%d" % [width, height]
	var game := root.get_node("GameManager")
	var stats := root.get_node("StatsManager")
	host = SubViewport.new()
	host.size = Vector2i(width, height)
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
	# Algunos efectos para que las estadísticas no sean todas las base.
	stats.apply_card_upgrade("t1", "crit_chance", 0.05, "t")
	stats.apply_card_upgrade("t2", "jackpot", 0.03, "t")
	main.stats_modal.open_modal()
	await _cap("stats", 0.8)
	var scroll: ScrollContainer = main.stats_modal.get_node("Panel/VBox/ScrollContainer")
	scroll.scroll_vertical = 4000
	await _cap("stats_end", 0.5)
	main.stats_modal.hide()
	var save := root.get_node("SaveManager")
	for index in range(0, CardDatabase.ALL_CARDS.size(), 9):
		save.discover_card(str(CardDatabase.ALL_CARDS[index]["id"]))
	main.cards_modal.open_discovered_cards()
	await _cap("cards_gallery", 0.8)
	main.cards_modal.hide()
	main.progress_modal.open_modal() if main.progress_modal.has_method("open_modal") else null
	await _cap("progress", 0.8)
	main.progress_modal.hide()
	main.run_upgrade_modal.open_modal(3)
	game.shop_offers[0] = {"id": "azucar", "sold": false}
	game.shop_offers[1] = {"id": "cafe", "sold": false}
	main.run_upgrade_modal._rebuild_offers()
	await _cap("market_offers", 0.9)
	main.run_upgrade_modal.get_node("Panel/VBox/TabContainer").current_tab = 1
	await _cap("market_upgrades", 0.6)
	main.run_upgrade_modal.hide()
	game.run_money = 400.0
	main.card_selection_modal.open_modal(3)
	await _cap("card_select", 1.0)
	quit()
