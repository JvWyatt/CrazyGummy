extends CanvasLayer
## Barra independiente de Modals: accesible incluso sobre anuncios/confirmaciones.
## El registro NO comparte archivo, esquema ni ciclo de guardado con el progreso.

const CATALOG = preload("res://src/ui/debug/review_catalog.gd")
const RECORD_PATH := "user://debug_review.cfg"
const STATES := ["Pendiente", "Revisado correctamente", "Con errores", "Segunda revisión"]
var debug: Control
var section: String = "screens"
var rows: Array[Dictionary] = []
var position := 0
var records := ConfigFile.new()
var panel: PanelContainer
var selector: OptionButton
var status: OptionButton
var notes: TextEdit
var details: VBoxContainer
var caption: Label
var notice: Label
var seed_input: LineEdit
var _top := false

func _ready() -> void:
	layer = 120
	rows = CATALOG.entries(section)
	records.load(RECORD_PATH)
	panel = PanelContainer.new()
	panel.theme = preload("res://src/ui/theme/game_ui_theme.tres")
	panel.theme_type_variation = &"Card"
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	caption = Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(caption)
	var navigation := HBoxContainer.new()
	column.add_child(navigation)
	_button(navigation, "Anterior", func(): open_at(posmod(position - 1, rows.size())))
	_button(navigation, "Siguiente", func(): open_at((position + 1) % rows.size()))
	_button(navigation, "CERRAR", close_review)
	_button(navigation, "Registro", func(): details.visible = not details.visible; _fit.call_deferred())
	if section == "audio":
		var audio_actions := HBoxContainer.new()
		column.add_child(audio_actions)
		_button(audio_actions, "Repetir audio", func(): open_at(position))
		_button(audio_actions, "Detener audio", _stop_audio)
	details = VBoxContainer.new()
	column.add_child(details)
	selector = OptionButton.new()
	selector.fit_to_longest_item = false
	selector.custom_minimum_size.y = 48
	for row: Dictionary in rows:
		selector.add_item(row.name + " · " + row.variant)
	details.add_child(selector)
	selector.item_selected.connect(open_at)
	selector.get_popup().search_bar_enabled = true
	status = OptionButton.new()
	status.custom_minimum_size.y = 48
	for state: String in STATES:
		status.add_item(state)
	details.add_child(status)
	status.item_selected.connect(func(_index: int): _save_record())
	notes = TextEdit.new()
	notes.placeholder_text = "Observaciones de esta variante…"
	notes.custom_minimum_size.y = 70
	details.add_child(notes)
	var actions := HBoxContainer.new()
	details.add_child(actions)
	_button(actions, "Guardar nota", _save_record)
	_button(actions, "Repetir", func(): open_at(position))
	_button(actions, "Mover barra", func(): _top = not _top; _fit())
	if section != "audio":
		_button(details, "Alternar Básico / Premium", func():
			var access: SessionAccess = debug.session.get_session_access()
			debug.session.access_overrides(false, not access.premium, access.ads_enabled)
			notice.text = "PREMIUM · sin anuncios ni tiquetes" if access.premium else "BÁSICO · tiquetes limitados"
		)
	seed_input = LineEdit.new()
	seed_input.text = "14122026"
	seed_input.placeholder_text = "Semilla reproducible"
	seed_input.custom_minimum_size.y = 48
	details.add_child(seed_input)
	seed_input.visible = section != "audio"
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(notice)
	details.hide()
	get_viewport().size_changed.connect(_fit)
	panel.minimum_size_changed.connect(func(): _fit.call_deferred())
	_fit()

func _button(parent: Node, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)

func _fit() -> void:
	var area := get_viewport().get_visible_rect().size
	var insets: Vector4 = debug.session.main.get_node("SafeAreaLayout").get_safe_insets()
	panel.position = Vector2(12 + insets.x, 12 + insets.y if _top else maxf(12 + insets.y, area.y - insets.w - panel.get_combined_minimum_size().y - 12))
	panel.size = Vector2(area.x - insets.x - insets.z - 24, 0)

func open_at(index: int = 0) -> void:
	position = clampi(index, 0, rows.size() - 1)
	var row: Dictionary = rows[position]
	selector.select(position)
	status.select(clampi(int(records.get_value(row.id, "state", 0)), 0, STATES.size() - 1))
	notes.text = str(records.get_value(row.id, "notes", ""))
	seed_input.text = str(records.get_value(row.id, "seed", seed_input.text))
	_update_caption()
	notice.text = "Escucha la muestra, anota y marca su estado. Abrir no aprueba el audio." if section == "audio" else "Revisar y marcar explícitamente. Abrir no aprueba el elemento."
	debug.session.restore_all()
	debug.session.begin()
	_prepare()
	_present(str(row.id))
	_fit.call_deferred()

func _prepare() -> void:
	var main: Node = debug.session.main
	main.access_modal.close_modal()
	main.run_upgrade_modal._close_path_picker()
	main._show_main_menu()
	main.main_menu.settings_panel.hide()
	for dialog: Control in [main.main_menu.reset_confirm_dialog, main.main_menu.new_run_confirm_dialog, main.hud.pause_confirm_dialog, main.hud.pause_panel]:
		dialog.hide()
	debug.folded = true
	if section == "audio":
		# No iniciar un negocio para escuchar: evita efectos y música de gameplay.
		GameManager.pause_turn()
		_stop_audio()
		return
	main.session_access.set_debug_overrides(false, false, true)
	var profile: Dictionary = main.session_access.capture_profile()
	profile.tickets = 5
	main.session_access.initialize(profile)
	main._on_start_game_requested()
	var chosen_seed: int = seed_input.text.to_int()
	seed(chosen_seed)
	GameManager.run_seed = chosen_seed
	GameManager._offer_rng.seed = chosen_seed
	main.block_spawner._size_rng.seed = chosen_seed
	GameManager.pause_turn()
	main.block_spawner.disable_spawning()
	debug.session.funds("money", "set", 1000000)
	debug.session.funds("prestige", "set", 10000)

func _present(id: String) -> void:
	var main: Node = debug.session.main
	var kind := id.get_slice(":", 0)
	var value := id.get_slice(":", 1)
	match kind:
		"menu", "menu_premium", "settings", "reset", "new_run", "tutorial", "progress", "prestige", "achievements", "achievements_empty", "cards", "cards_empty", "premium", "premium_confirm", "tickets", "tickets_partial", "ad", "ad_offline", "ad_unavailable":
			main._show_main_menu()
	match kind:
		"menu_premium": main.session_access.set_debug_overrides(false, true, true)
		"settings": main.main_menu._on_settings_pressed()
		"reset": main.main_menu._on_settings_pressed(); main.main_menu._on_reset_pressed()
		"new_run": main.main_menu.new_run_confirm_dialog.open("NUEVA PARTIDA", "Prueba: reemplazar negocio guardado", "REEMPLAZAR", "CANCELAR")
		"tutorial": main.how_to_play_modal.open_modal(false)
		"game": GameManager.resume_turn(); main.block_spawner.enable_spawning()
		"pause": main.hud.open_pause()
		"pause_settings": main.hud.open_pause(); main.hud._on_settings_button_pressed()
		"quit": main.hud.open_pause(); main.hud._on_pause_quit_pressed()
		"stats": main.stats_modal.open_modal()
		"bonus": debug.session.bonus()
		"credits": GameManager.current_order = 100; main.credits_modal.open_modal(100)
		"post100": GameManager.current_order = 100; GameManager.advance_to_next_order()
		"progress": SaveManager.save_data.best_clients_in_day = 100; main.progress_modal.open_modal()
		"prestige": main.prestige_shop_modal.open_modal()
		"achievements", "achievements_empty":
			if kind == "achievements":
				for definition: Dictionary in AchievementManager.DEFINITIONS:
					if definition.id not in SaveManager.save_data.achievements.unlocked:
						SaveManager.save_data.achievements.unlocked.append(definition.id)
			else:
				SaveManager.save_data.achievements.unlocked.clear()
			main.achievements_modal.open_modal()
		"cards", "cards_empty":
			SaveManager.save_data.discovered_cards = CardDatabase.ALL_CARDS.map(func(card: Dictionary): return card.id) if kind == "cards" else []
			main.cards_modal.open_discovered_cards()
		"active_cards":
			for card: Dictionary in CardDatabase.ALL_CARDS.slice(0, 6):
				debug.session.apply_card(card)
			main.cards_modal.open_active_cards()
		"premium", "premium_confirm":
			main.access_modal.open_premium()
			if kind == "premium_confirm": main.access_modal._on_action()
		"tickets", "tickets_partial":
			var profile: Dictionary = main.session_access.capture_profile()
			profile.tickets = value.to_int() if kind == "tickets" else 2
			if kind == "tickets_partial": profile.recovery_at = int(profile.high_water) - 900
			main.session_access.initialize(profile)
			main._refresh_access()
			main.access_modal.open_modal()
		"ad", "ad_offline", "ad_unavailable":
			debug.session.access_action("exhaust")
			if kind == "ad_offline": main.session_access.set_ad_environment(false, true)
			if kind == "ad_unavailable": main.session_access.set_ad_environment(true, false)
			main.access_modal.open_modal()
			main.access_modal._on_action()
		"result_failed", "result_premium", "result_success", "result_quit", "result_energy", "result_tax", "result_claimed":
			main.session_access.set_debug_overrides(false, kind == "result_premium", true)
			var summary := {"run_id": "review:" + id, "earned_prestige": 10.0, "completed_orders": 100 if kind == "result_success" else 8, "money_generated": 12500.0, "gummies_produced": 150, "jackpots": 3, "golden_gummies": 2, "successful": kind == "result_success", "end_reason": "quit" if kind == "result_quit" else "failed", "fail_reason": "energy" if kind == "result_energy" else ("tax" if kind == "result_tax" else "time"), "missing_money": 30.0}
			SaveManager.register_run_reward(summary.run_id, 10.0, summary)
			if kind == "result_claimed": SaveManager.claim_run_reward(summary.run_id)
			main.results_modal.open_modal(summary)
		"market", "fork":
			if kind == "market" and id.get_slice(":", 2) == "0": debug.session.funds("money", "set", 0)
			if kind == "fork": debug.session.set_upgrade_level(value, 5)
			main.run_upgrade_modal.open_modal(1)
			if kind == "market": main.run_upgrade_modal.tabs.current_tab = value.to_int()
		"rarity": debug.session.cards_of_rarity(value)
		"event":
			for day: int in range(5, (DayOrders.ORDERS.size() + 1) * 5, 5):
				if str(DayOrders.for_day(day, GameManager.run_seed).id) == value:
					GameManager.current_order = day - 1
					break
			main.run_upgrade_modal.open_modal(GameManager.current_order)
		"recipe", "golden":
			if kind == "golden": debug.session.force_next("golden")
			var block: Node = debug.session.spawn_recipe(value)
			block.ballistic.stop()
			block.position = Vector2(360, 500)
			debug.session.spawn_recipe(value, true)
		"tool": debug.session.equip(value); main.stats_modal.open_modal()
		"card": debug.session.apply_card(CardDatabase.get_card(value)); main.cards_modal.open_active_cards()
		"offer":
			GameManager.shop_offers.assign([{"id": value, "sold": false}])
			main.run_upgrade_modal.open_modal(1)
			GameManager.shop_offers.assign([{"id": value, "sold": false}])
			main.run_upgrade_modal._rebuild_offers()
		"audio":
			var catalog: Script = preload("res://src/audio/audio_catalog.gd")
			if catalog.is_streamed(value): SoundManager.play_music(value)
			else: SoundManager.play_event(value)
		"candy": debug.session.spawn_candy()
		"toast": AchievementManager.achievement_unlocked.emit(AchievementManager.DEFINITIONS[0].id, AchievementManager.DEFINITIONS[0])
	debug.session.refresh()

func _save_record() -> void:
	var id: String = rows[position].id
	records.set_value(id, "state", status.selected)
	records.set_value(id, "notes", notes.text)
	records.set_value(id, "seed", seed_input.text)
	var error := records.save(RECORD_PATH)
	notice.text = "Registro guardado (independiente del progreso)." if error == OK else "No se pudo guardar el registro: %s" % error_string(error)
	_update_caption()

func _update_caption() -> void:
	var heading: String = "PRUEBAS DE AUDIO" if section == "audio" else "REVISIÓN DE PANTALLAS"
	caption.text = "%s · %d/%d\n%s · %s · %s · SANDBOX" % [heading, position + 1, rows.size(), rows[position].name, rows[position].variant, STATES[status.selected]]

func _stop_audio() -> void:
	SoundManager.stop_music()
	for player: AudioStreamPlayer in SoundManager.player_pool:
		player.stop()

func close_review() -> void:
	_save_record()
	if section == "audio":
		_stop_audio()
	debug.session.restore_all()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_review()
		get_viewport().set_input_as_handled()
