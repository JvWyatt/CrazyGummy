extends FoldableContainer
# TEMP DEBUG — REMOVE BEFORE RELEASE
# Retirar la instancia PrestigeDebugPanel y su ext_resource de MainMenu.tscn,
# esta escena y este script. Ningún sistema de juego depende del componente.

@export var enabled: bool = true

@onready var amount_input: LineEdit = $Content/Row/Amount
@onready var add_button: Button = $Content/Row/AddButton
@onready var balance_label: Label = $Content/Balance
@onready var status_label: Label = $Content/Status
var session: Node
var recipe_selector: OptionButton
var tool_selector: OptionButton
var tabs: TabContainer
var _main: Node
var _editors: Array[Dictionary] = []
var _access_switches: Array[CheckButton] = []
var category_selector: OptionButton
var premium_switch: CheckButton
var _mode_label: Label
var _search: LineEdit
var _scrim: ColorRect

func _ready() -> void:
	visible = enabled
	if not enabled:
		return
	add_button.pressed.connect(_add_amount)
	amount_input.text_submitted.connect(func(_text: String): _add_amount())
	SaveManager.prestige_changed.connect(_refresh_balance)
	SaveManager.data_loaded.connect(func(): _refresh_balance(SaveManager.get_prestige_points()))
	_refresh_balance(SaveManager.get_prestige_points())
	session = preload("res://src/ui/debug/debug_session.gd").new()
	add_child(session)
	_resolve_main.call_deferred()
	_build_tools()
	z_index = 70
	_install_scrim.call_deferred()
	folding_changed.connect(func(_folded: bool):
		_fit_debug_height.call_deferred()
		_sync_access_switches()
	)
	$Content.visibility_changed.connect(func():
		_fit_debug_height.call_deferred()
		_sync_access_switches()
	)
	$Content.draw.connect(func():
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("211333")
		panel.set_corner_radius_all(12)
		$Content.draw_style_box(panel, Rect2(Vector2(-6, -4), $Content.size + Vector2(12, 8)))
	)
	_fit_debug_height()

func _install_scrim() -> void:
	_scrim = ColorRect.new()
	_scrim.z_index = 69
	_scrim.color = Color(0.025, 0.012, 0.06, 0.92)
	get_parent().add_child(_scrim)
	# z_index solo ordena el dibujo, NO el hit test de Control. El scrim se
	# añadía después del Debug: interceptaba incluso sus botones y lo plegaba.
	# Debe precederlo en el árbol y bloquear únicamente la interfaz subyacente.
	get_parent().move_child(_scrim, get_index())
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_fit_debug_height()

func _exit_tree() -> void:
	if is_instance_valid(_scrim) and (not is_instance_valid(session) or not session.relocating):
		_scrim.queue_free()

func _resolve_main() -> void:
	# Resolver la escena anfitriona por su interfaz; funciona también en SubViewport
	# y en pruebas donde Godot asigna un nombre interno al nodo Main.
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor.has_method("_on_start_game_requested") and ancestor.has_node("GameWorld/BlockSpawner"):
			_main = ancestor
			break
		ancestor = ancestor.get_parent()
	session.main = _main
	var access: SessionAccess = session.get_session_access()
	if is_instance_valid(access) and not access.tickets_changed.is_connected(_on_access_changed):
		access.tickets_changed.connect(_on_access_changed)

func _on_access_changed(_tickets: int, _unlimited: bool) -> void:
	_sync_access_switches()

func _refresh_balance(amount: float) -> void:
	balance_label.text = "Prestigio actual: " + UiTheme.format_money(amount)

func _add_amount() -> void:
	var text := amount_input.text.strip_edges().replace(",", ".")
	if not text.is_valid_float():
		status_label.text = "Introduce una cantidad positiva."
		return
	var amount := text.to_float()
	# Sin tope de testing: solo evita valores inválidos para el float del guardado.
	if not is_finite(amount) or amount <= 0.0 or not is_finite(snappedf(SaveManager.get_prestige_points() + amount, 0.01)):
		status_label.text = "Introduce una cantidad positiva y finita."
		return
	session.funds("prestige", "add", amount)
	status_label.text = "Sandbox · añadido: " + UiTheme.format_money(amount)

func _build_tools() -> void:
	title = "DEBUG · Testing (temporal)"
	var toolbar := HBoxContainer.new()
	$Content.add_child(toolbar)
	_action(toolbar, "PROBAR", _start_test)
	_action(toolbar, "CERRAR", func(): folded = true)
	var review_row := HBoxContainer.new()
	$Content.add_child(review_row)
	_action(review_row, "REVISAR PANTALLAS", _open_review)
	_action(review_row, "PROBAR AUDIOS", _open_review.bind("audio"))
	_action(toolbar, "RESTAURAR TODO", func(): session.restore_all(); _refresh_editors(); _sync_access_switches(); _message("Valores originales restaurados"))
	_mode_label = Label.new()
	_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Content.add_child(_mode_label)
	# Interruptor visible Básico ↔ Premium: cambia la política en caliente y NO toca los tickets
	# guardados ni su reloj de recuperación (volver a Básico los deja exactamente como estaban).
	premium_switch = CheckButton.new()
	premium_switch.text = "Modo Premium (apagado = Básico)"
	premium_switch.custom_minimum_size.y = 52
	$Content.add_child(premium_switch)
	premium_switch.toggled.connect(func(pressed: bool):
		_resolve_main()
		var access: SessionAccess = session.get_session_access()
		var ads: bool = access.ads_enabled if is_instance_valid(access) else true
		if session.access_overrides(false, pressed, ads):
			_sync_access_switches()
			_message("Premium · sin tickets, duplicar directo" if pressed else "Básico · 5 tickets, anuncios voluntarios (tickets intactos)")
	)
	category_selector = OptionButton.new()
	category_selector.fit_to_longest_item = false
	category_selector.custom_minimum_size.y = 52
	$Content.add_child(category_selector)
	_search = LineEdit.new()
	_search.placeholder_text = "Filtrar controles de esta sección…"
	_search.custom_minimum_size.y = 48
	$Content.add_child(_search)
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.custom_minimum_size = Vector2(0, 240)
	$Content.add_child(tabs)
	category_selector.item_selected.connect(func(index: int):
		tabs.current_tab = index
		_search.clear()
		_filter_controls("")
	)
	tabs.tab_changed.connect(func(index: int): category_selector.select(index))
	_search.text_changed.connect(_filter_controls)
	get_viewport().size_changed.connect(_fit_debug_height)
	_fit_debug_height()
	var player := _page("Jugador")
	var hint := Label.new()
	hint.text = "Balance temporal en sandbox; probabilidades entre 0 y 1."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	player.add_child(hint)
	recipe_selector = _selector(player, "Receta inicial", RecipeDatabase.get_sorted_recipe_ids(), func(id: String): return RecipeDatabase.get_recipe_data(id).display_name)
	tool_selector = _selector(player, "Herramienta inicial", StatsManager.get_sorted_tool_ids(), func(id: String): return StatsManager.tools_db[id].name)
	_funds(player, "Dinero", "money")
	_funds(player, "Prestigio", "prestige")
	var stats := _page("Stats")
	_resource_fields(stats, "balance", func(): return "")
	for field: String in StatsManager.RUN_STAT_SCALARS:
		_stat_field(stats, field)
	_upgrade_page("Mejoras", false)
	_upgrade_page("Prestigio", true)
	_recipe_page()
	_tool_page()
	_gameplay_page()
	_events_page()
	_monetization_page()
	var audio := _page("Audio")
	_action(audio, "REVISIÓN SECUENCIAL DE AUDIO", _open_review.bind("audio"))
	var catalog: Script = preload("res://src/audio/audio_catalog.gd")
	var sound_selector := _selector(audio, "Sonido real", catalog.SOUNDS.keys(), func(id: String): return id)
	_action(audio, "Reproducir (silencio si falta)", func():
		var id := _selected(sound_selector)
		if catalog.is_streamed(id): SoundManager.play_music(id)
		else: SoundManager.play_event(id))
	_action(audio, "Música de menú", SoundManager.play_menu_music)
	_action(audio, "Música de juego", SoundManager.play_game_music)
	_action(audio, "Detener audio", func():
		SoundManager.stop_music()
		for sound: AudioStreamPlayer in SoundManager.player_pool:
			sound.stop()
	)
	_sync_access_switches.call_deferred()
	# Las diez secciones son accesibles sin una tira horizontal de pestañas cortadas.
	category_selector.select(8)
	tabs.current_tab = 8
	$Content/Row.hide()
	$Content/Balance.hide()
	tabs.tab_changed.connect(func(index: int):
		$Content/Row.visible = index == 3
		$Content/Balance.visible = index == 3
	)

func _fit_debug_height() -> void:
	# Reservar espacio para navegación, selector de versión y acciones fijas.
	tabs.custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.30, 120.0, 400.0)
	if is_instance_valid(_scrim):
		if _scrim.get_parent() != get_parent():
			_scrim.reparent(get_parent(), false)
		if _scrim.get_index() > get_index():
			get_parent().move_child(_scrim, get_index())
		_scrim.global_position = Vector2.ZERO
		_scrim.size = get_viewport_rect().size
		_scrim.visible = not folded

func _filter_controls(query: String) -> void:
	var scroll := tabs.get_current_tab_control() as ScrollContainer
	if scroll == null or scroll.get_child_count() == 0:
		return
	for control: Control in scroll.get_child(0).get_children():
		if _access_switches.size() == 3 and control == _access_switches[1]:
			continue
		control.visible = query.is_empty() or _control_text(control).to_lower().contains(query.to_lower())

func _control_text(node: Node) -> String:
	var text := ""
	if node is Label or node is Button:
		text = str(node.get("text"))
	for child in node.get_children():
		text += " " + _control_text(child)
	return text

func _message(text: String) -> void:
	status_label.text = text

func _monetization_page() -> void:
	var page := _page("Monetización")
	var hint := Label.new()
	hint.text = "Solo sandbox. Tickets de acceso ≠ Resistencia. Sin compras ni anuncios reales."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(hint)
	for caption: String in ["Tickets infinitos", "Premium prueba", "Anuncios disponibles"]:
		var toggle := CheckButton.new()
		toggle.text = caption
		toggle.custom_minimum_size.y = 48
		toggle.button_pressed = caption != "Premium prueba"
		page.add_child(toggle)
		# La versión se elige arriba; no duplicar el interruptor Premium.
		toggle.visible = caption != "Premium prueba"
		_access_switches.append(toggle)
		toggle.toggled.connect(func(_pressed: bool):
			_resolve_main()
			if session.access_overrides(_access_switches[0].button_pressed, _access_switches[1].button_pressed, _access_switches[2].button_pressed):
				_message("Overrides de acceso aplicados en sandbox")
			else:
				_message("SessionAccess todavía no está integrado en Main")
			_sync_access_switches()
		)
	for pair: Array in [["Anuncio · +1 ticket", "rewarded"], ["Resultados · prestigio ×2", "results"], ["Agotar tickets · Básico", "exhaust"], ["Recuperar 5 tickets", "recover"], ["Reiniciar acceso de prueba", "reset"]]:
		var action: String = pair[1]
		_action(page, pair[0], func():
			_resolve_main()
			if action in ["rewarded", "results"]:
				folded = true
			_message(session.access_action(action))
			_sync_access_switches()
		)
	_action(page, "Desactivar Premium guardado (volver a Básico)", func():
		_resolve_main()
		session.begin()
		var access: SessionAccess = session.get_session_access()
		if is_instance_valid(access):
			_message("Modo Básico simulado en sandbox" if access.deactivate_simulated_premium() else "No se pudo simular el cambio")
			_sync_access_switches()
	)
	_action(page, "Ver Premium / activación", func(): _resolve_main(); session.begin(); folded = true; _main.access_modal.open_premium())
	_action(page, "Ver pantalla Tickets", func(): _resolve_main(); folded = true; _main.access_modal.open_modal())
	_sync_access_switches.call_deferred()

func _sync_access_switches() -> void:
	var access: SessionAccess = session.get_session_access()
	if not is_instance_valid(access) or _access_switches.size() != 3:
		return
	_access_switches[0].set_pressed_no_signal(access.infinite_tickets)
	_access_switches[1].set_pressed_no_signal(access.premium)
	_access_switches[2].set_pressed_no_signal(access.ads_enabled)
	premium_switch.set_pressed_no_signal(access.premium)
	title = "DEBUG · %s · abre para cambiar de modo" % ("PREMIUM" if access.premium else "BÁSICO")
	_mode_label.text = "%s · %s · %d/5 tickets" % ["SANDBOX" if session.active else "PERFIL ORIGINAL", "PREMIUM" if access.premium else "BÁSICO", access.tickets]

func _page(name_text: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = name_text
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	category_selector.add_item(name_text)
	tabs.add_child(scroll)
	scroll.set_script(preload("res://src/ui/layout/touch_scroll_container.gd"))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	return box

func _action(parent: Node, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _selector(parent: Node, caption: String, ids: Array, names: Callable) -> OptionButton:
	var label := Label.new()
	label.text = caption
	parent.add_child(label)
	var selector := OptionButton.new()
	selector.fit_to_longest_item = false
	selector.custom_minimum_size.y = 48
	for id in ids:
		selector.add_item(names.call(str(id)))
		selector.set_item_metadata(selector.item_count - 1, str(id))
	parent.add_child(selector)
	return selector

func _selected(selector: OptionButton) -> String:
	return str(selector.get_item_metadata(selector.selected))

func _start_test() -> void:
	_resolve_main()
	if not is_instance_valid(_main):
		_message("Abre el Debug desde la escena Main")
		return
	if not session.start_test(_selected(recipe_selector), _selected(tool_selector)):
		_message("Básico sin tickets: recupera uno o cambia de versión")
		folded = true
		return
	# Es el mismo componente: solo se mueve para seguir accesible durante gameplay.
	var overlay: Node = _main.get_node("Modals")
	if get_parent() != overlay:
		theme = load("res://src/ui/theme/game_ui_theme.tres")
		session.relocating = true
		reparent(overlay, false)
		session.relocating = false
	folded = true
	_message("Prueba activa; Restaurar todo vuelve al menú")

func _open_review(section: String = "screens") -> void:
	_resolve_main()
	if not is_instance_valid(_main) or _main.has_node("DebugReview"):
		return
	var review := preload("res://src/ui/debug/review_browser.gd").new()
	review.name = "DebugReview"
	review.debug = self
	review.section = section
	_main.add_child(review)
	review.open_at()

func _ensure_game() -> void:
	if GameManager.current_state == GameManager.GameState.MENU or not session.active:
		_start_test()

func _number(parent: Node, caption: String, getter: Callable, setter: Callable, restorer: Callable) -> void:
	var box := VBoxContainer.new()
	parent.add_child(box)
	var label := Label.new()
	label.text = caption
	box.add_child(label)
	var row := HBoxContainer.new()
	box.add_child(row)
	var input := LineEdit.new()
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(100, 48)
	input.text = str(getter.call())
	_editors.append({"input": weakref(input), "getter": getter})
	row.add_child(input)
	_action(row, "Aplicar", func():
		var text := input.text.strip_edges().replace(",", ".")
		if text.is_valid_float() and is_finite(text.to_float()):
			setter.call(text.to_float())
			input.text = str(getter.call())
			_message("Aplicado: " + caption)
		else:
			_message("Introduce un número finito")
	)
	_action(row, "Restaurar", func(): restorer.call(); input.text = str(getter.call()); _message("Restaurado: " + caption))

func _refresh_editors() -> void:
	var live: Array[Dictionary] = []
	for editor in _editors:
		var input: LineEdit = editor["input"].get_ref()
		if is_instance_valid(input) and not input.is_queued_for_deletion():
			input.text = str(editor["getter"].call())
			live.append(editor)
	_editors = live

func _funds(parent: Node, caption: String, kind: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var input := LineEdit.new()
	input.placeholder_text = caption + ": cantidad positiva"
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(100, 48)
	row.add_child(input)
	for pair: Array in [["Establecer", "set"], ["+", "add"], ["−", "subtract"]]:
		var operation: String = pair[1]
		_action(row, pair[0], func():
			if input.text.is_valid_float():
				session.funds(kind, operation, input.text.to_float())
				_message(caption + " actualizado")
		)

func _resource_fields(parent: Node, kind: String, id_getter: Callable, allowed: Array = []) -> void:
	var resource: Resource = session.resource_for(kind, id_getter.call())
	for property: Dictionary in resource.get_property_list():
		var field: String = property["name"]
		if property["type"] not in [TYPE_INT, TYPE_FLOAT] or not (property["usage"] & PROPERTY_USAGE_EDITOR):
			continue
		if not allowed.is_empty() and not allowed.has(field):
			continue
		_number(parent, field,
			func(): return session.resource_for(kind, id_getter.call()).get(field),
			func(value: float): session.edit_resource(kind, id_getter.call(), field, value),
			func(): session.edit_resource(kind, id_getter.call(), field, 0.0, true))

func _stat_field(parent: Node, field: String) -> void:
	var original: Variant = StatsManager.get(field)
	_number(parent, field, func(): return StatsManager.get(field),
		func(value: float): session.begin(); session.set_numeric(StatsManager, field, value),
		func(): session.begin(); session.set_numeric(StatsManager, field, original))

func _upgrade_page(caption: String, prestige: bool) -> void:
	var page := _page(caption)
	var definitions: Dictionary = StatsManager.prestige_definitions if prestige else StatsManager.run_upgrade_definitions
	var selector := _selector(page, "Mejora", definitions.keys(), func(id: String): return definitions[id].name)
	var fields := VBoxContainer.new()
	page.add_child(fields)
	var rebuild := func(_index: int = 0):
		_clear(fields)
		var id := _selected(selector)
		_number(fields, "Nivel", func(): return SaveManager.get_prestige_level(id) if prestige else StatsManager.run_upgrade_levels[id],
			func(value: float): session.set_upgrade_level(id, int(value), prestige),
			func(): session.set_upgrade_level(id, session.original_level(id, prestige), prestige))
		_resource_fields(fields, "prestige" if prestige else "run", func(): return id)
		var bonuses: Dictionary = session.PRESTIGE_BONUSES if prestige else session.RUN_BONUSES
		if bonuses.has(id):
			_resource_fields(fields, "balance", func(): return "", [bonuses[id], "prestige_price_growth"] if prestige else [bonuses[id]])
		var bases: Dictionary = {"energy_max": "base_max_energy", "luck": "base_jackpot_chance", "launch_rate": "base_launch_rate", "expert_hand": "base_max_energy", "good_fortune": "base_jackpot_chance", "launch_speed": "base_launch_rate"}
		if bases.has(id):
			_resource_fields(fields, "balance", func(): return "", [bases[id]])
		if id in ["damage", "experience"]:
			_resource_fields(fields, "tool", func(): return "tool_fists" if prestige else GameManager.run_equipped_tool, ["damage"])
		if not prestige and id == "damage":
			_resource_fields(fields, "balance", func(): return "", ["damage_pity_floor", "damage_pity_flat_per_level"])
	selector.item_selected.connect(rebuild)
	rebuild.call()

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _recipe_page() -> void:
	var page := _page("Recetas")
	var selector := _selector(page, "Receta", RecipeDatabase.get_sorted_recipe_ids(), func(id: String): return RecipeDatabase.get_recipe_data(id).display_name)
	_action(page, "Desbloquear", func(): session.unlock_recipe(_selected(selector), true))
	_action(page, "Bloquear (conservar al menos una)", func(): session.unlock_recipe(_selected(selector), false))
	_action(page, "Generar cubo", func(): _ensure_game(); session.spawn_recipe(_selected(selector)))
	_action(page, "Generar gomita directamente", func(): _ensure_game(); session.spawn_recipe(_selected(selector), true))
	var fields := VBoxContainer.new()
	page.add_child(fields)
	var rebuild := func(_index: int = 0):
		_clear(fields)
		_resource_fields(fields, "recipe", func(): return _selected(selector), ["max_hp", "min_reward", "max_reward", "price", "radius"])
	selector.item_selected.connect(rebuild)
	rebuild.call()

func _tool_page() -> void:
	var page := _page("Herramientas")
	var selector := _selector(page, "Herramienta", StatsManager.get_sorted_tool_ids(), func(id: String): return StatsManager.tools_db[id].name)
	_action(page, "Desbloquear", func(): session.unlock_tool(_selected(selector), true))
	_action(page, "Bloquear (si no está equipada)", func(): session.unlock_tool(_selected(selector), false))
	_action(page, "Equipar y probar", func(): _ensure_game(); session.equip(_selected(selector)))
	var fields := VBoxContainer.new()
	page.add_child(fields)
	var rebuild := func(_index: int = 0):
		_clear(fields)
		_resource_fields(fields, "tool", func(): return _selected(selector), ["damage", "price"])
	selector.item_selected.connect(rebuild)
	rebuild.call()

func _gameplay_page() -> void:
	var page := _page("Gameplay")
	for field: String in session.GAME_FIELDS:
		var original: Variant = GameManager.get(field)
		_number(page, field, func(): return GameManager.get(field),
			func(value: float): session.begin(); session.set_numeric(GameManager, field, value),
			func(): session.begin(); session.set_numeric(GameManager, field, original))
	var hp := LineEdit.new()
	hp.text = "1"
	page.add_child(hp)
	_action(page, "HP de objetivos vivos", func(): session.target_hp(hp.text.to_float()))
	_action(page, "Objetivos a 1 HP", func(): session.target_hp(1.0))
	_action(page, "Generar Terrón de Azúcar", func(): _ensure_game(); session.spawn_candy())
	_action(page, "Romper Terrón de Azúcar", session.break_candy)
	_action(page, "Pausar / reanudar", func():
		if GameManager.is_round_active: GameManager.pause_turn()
		else: GameManager.resume_turn()
	)

func _events_page() -> void:
	var page := _page("Eventos RNG")
	for pair: Array in [["Forzar próximo crítico", "critical"], ["Forzar próximo dorado", "golden"], ["Forzar próximo Jackpot", "jackpot"]]:
		var event_id: String = pair[1]
		_action(page, pair[0], func(): _ensure_game(); session.force_next(event_id); _message("Preparado: " + event_id))
	_action(page, "Activar Bonus", func(): _ensure_game(); session.bonus())
	var ids: Array = CardDatabase.ALL_CARDS.map(func(card: Dictionary): return card["id"])
	var cards := _selector(page, "Comodín concreto", ids, func(id: String):
		for card: Dictionary in CardDatabase.ALL_CARDS:
			if card["id"] == id: return card["title"]
		return id)
	_action(page, "Aplicar comodín", func():
		_ensure_game()
		for card: Dictionary in CardDatabase.ALL_CARDS:
			if card["id"] == _selected(cards): session.apply_card(card); break
	)
	var rarity := _selector(page, "Rareza", CardDatabase.RARITIES, func(id: String): return id)
	_action(page, "Probar elección de esta rareza", func(): _ensure_game(); session.cards_of_rarity(_selected(rarity)))
