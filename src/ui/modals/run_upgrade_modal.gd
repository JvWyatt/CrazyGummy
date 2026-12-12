extends Control
# ============================================================================
# RunUpgradeModal: el mercado entre días. Arriba se anuncia la jornada de mañana
# y debajo hay cuatro puestos con identidad propia:
#   - Ofertas: ofertas rotativas (ayudas de un día, especialidades, rebajas).
#   - Mejoras: niveles repetibles de potencia/resistencia/suerte/ganancias/ritmo.
#   - Recetas: desbloquear y elegir QUÉ se produce (huecos limitados).
#   - Taller: herramientas con rasgos, en orden: solo la siguiente se puede comprar.
# Aquí solo hay presentación y compra; las reglas viven en GameManager.
# Todo usa GameManager.run_money y se pierde al terminar el negocio.
# ============================================================================

signal start_next_order_requested
signal open_stats_requested
signal save_and_quit_requested

const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const ART: Script = preload("res://src/ui/theme/collection_art.gd")
const KIND_TAGS: Dictionary = {"boost": "SOLO MAÑANA", "specialty": "TODO EL NEGOCIO", "upgrade": "REBAJA -40%"}

@onready var title_label: Label = $Panel/VBox/HeaderHBox/TitleLabel
@onready var money_label: Label = $Panel/VBox/HeaderHBox/MoneyLabel
@onready var close_button: Button = $Panel/VBox/HeaderHBox/CloseButton
@onready var tomorrow_panel: PanelContainer = $Panel/VBox/TomorrowPanel
@onready var tomorrow_title: Label = $Panel/VBox/TomorrowPanel/TomorrowVBox/TomorrowTitle
@onready var tomorrow_info: Label = $Panel/VBox/TomorrowPanel/TomorrowVBox/TomorrowInfo
@onready var tabs: TabContainer = $Panel/VBox/TabContainer
@onready var offers_list: VBoxContainer = $Panel/VBox/TabContainer/Ofertas/OffersList
@onready var items_container: ResponsiveGrid = $Panel/VBox/TabContainer/Mejoras/ItemsGrid
@onready var recipe_items_container: VBoxContainer = $Panel/VBox/TabContainer/Recetas/ItemsGrid
@onready var tool_items_container: VBoxContainer = $Panel/VBox/TabContainer/Herramientas/ItemsGrid
@onready var slots_label: Label = $Panel/VBox/SlotsLabel
@onready var stats_button: Button = $Panel/VBox/BottomHBox/StatsButton
@onready var save_and_quit_button: Button = $Panel/VBox/BottomHBox/SaveExitButton
@onready var continue_button: Button = $Panel/VBox/ContinueButton

# Filas cacheadas: comprar actualiza la misma fila sin reconstruir la tienda.
var _upgrade_rows: Dictionary = {} # key -> {card, subtitle_lbl, buy_btn, desc_lbl}
var _recipe_rows: Dictionary = {} # recipe_id -> {card, buy_btn, price}
var _tool_rows: Dictionary = {} # tool_id -> {card, buy_btn}
var _prepare_queue: Array[Dictionary] = []
var reroll_button: Button
var _tomorrow_icon: TextureRect

func _ready() -> void:
	_tomorrow_icon = TextureRect.new()
	_tomorrow_icon.texture = ICONS.texture("special_bell")
	_tomorrow_icon.custom_minimum_size = Vector2(52, 52)
	_tomorrow_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tomorrow_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tomorrow_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tomorrow_icon.visible = false
	var tomorrow_box: Node = tomorrow_title.get_parent()
	var tomorrow_row := HBoxContainer.new()
	tomorrow_row.add_theme_constant_override("separation", 10)
	tomorrow_box.add_child(tomorrow_row)
	tomorrow_box.move_child(tomorrow_row, tomorrow_title.get_index())
	tomorrow_title.reparent(tomorrow_row)
	tomorrow_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tomorrow_row.add_child(_tomorrow_icon)
	tomorrow_row.move_child(_tomorrow_icon, 0)
	for index in 4:
		tabs.set_tab_title(index, ["Ofertas", "Mejoras", "Recetas", "Taller"][index])
		tabs.set_tab_icon(index, ICONS.texture(["tab_cart", "tab_upgrade", "tab_recipe", "tab_workshop"][index]))
	tabs.tab_changed.connect(func(_tab: int): _refresh_slots_label())
	StatsManager.stats_updated.connect(_refresh_upgrade_stats)
	close_button.pressed.connect(_on_close_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	stats_button.pressed.connect(_on_stats_pressed)
	save_and_quit_button.pressed.connect(_on_save_and_quit_pressed)
	# Construye una tarjeta por frame mientras el mercado está cerrado.
	_prepare_ui()

func _prepare_ui() -> void:
	for key in StatsManager.run_upgrade_definitions:
		_prepare_queue.append({"shop": "upgrade", "id": key})
	for recipe_id in RecipeDatabase.get_sorted_recipe_ids():
		_prepare_queue.append({"shop": "recipe", "id": recipe_id})
	for tool_id in StatsManager.get_sorted_tool_ids():
		_prepare_queue.append({"shop": "tool", "id": tool_id})
	set_process(true)

func _process(_delta: float) -> void:
	if _prepare_queue.is_empty():
		set_process(false)
		return
	var item: Dictionary = _prepare_queue.pop_front()
	match item["shop"]:
		"upgrade": _rebuild_upgrade_shop([item["id"]])
		"recipe": _rebuild_recipe_shop([str(item["id"])])
		"tool": _rebuild_tool_shop([str(item["id"])])

func open_modal(order_completed_num: int = 0) -> void:
	visible = true
	UiTheme.pop_in($Panel)
	title_label.text = "MERCADO"
	continue_button.text = "ABRIR DÍA %d" % (order_completed_num + 1) if order_completed_num > 0 else "CONTINUAR"
	GameManager.prepare_shop()
	tabs.current_tab = 0
	_rebuild_ui()

# Actualiza las tarjetas existentes; solo instancia las que aún falten.
func _rebuild_ui() -> void:
	_prepare_queue.clear()
	set_process(false)
	_refresh_ui()
	_refresh_tomorrow()
	_rebuild_offers()
	_rebuild_upgrade_shop()
	_rebuild_recipe_shop()
	_rebuild_tool_shop()

func _refresh_ui() -> void:
	money_label.text = "$" + UiTheme.format_money(GameManager.run_money)

# Anuncia la jornada siguiente: comprar es prepararse para ella.
func _refresh_tomorrow() -> void:
	var day: int = GameManager.current_order + 1
	var target: String = "$" + UiTheme.format_money(GameManager.get_order_target_for(day))
	var modifier: Dictionary = GameManager.get_modifier_for(day)
	if modifier.is_empty():
		var until: int = DayOrders.EVERY - (day % DayOrders.EVERY)
		tomorrow_panel.theme_type_variation = &"Card"
		tomorrow_title.text = "Mañana: día %d · meta %s" % [day, target]
		_tomorrow_icon.visible = false
		tomorrow_info.text = "Pedido especial en %d %s" % [until, "día" if until == 1 else "días"]
	else:
		tomorrow_panel.theme_type_variation = &"PremiumPanel"
		tomorrow_title.text = "PEDIDO ESPECIAL: " + str(modifier["name"])
		_tomorrow_icon.visible = true
		tomorrow_info.text = "%s\nMeta %s · +%d ⭐" % [modifier["rule"], target, int(DayOrders.reputation_reward(day))]

func _refresh_slots_label() -> void:
	slots_label.visible = tabs.current_tab == 2
	slots_label.text = "En producción: %d de %d" % [GameManager.run_active_recipes.size(), GameManager.get_recipe_slots()]

# --- Ofertas --------------------------------------------------------------

func _rebuild_offers() -> void:
	for child in offers_list.get_children():
		offers_list.remove_child(child)
		child.queue_free()
	var header := Label.new()
	header.name = "OffersHeader"
	header.text = "OFERTAS"
	header.theme_type_variation = &"Title"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offers_list.add_child(header)
	var caption := Label.new()
	caption.name = "OffersCaption"
	caption.text = "Reserva una para mañana."
	caption.theme_type_variation = &"CaptionLabel"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	offers_list.add_child(caption)
	for index in GameManager.shop_offers.size():
		offers_list.add_child(_make_offer_row(index))
	reroll_button = Button.new()
	reroll_button.name = "RerollButton"
	reroll_button.custom_minimum_size = Vector2(0, 66)
	var price: float = GameManager.get_reroll_price()
	reroll_button.text = "CAMBIAR OFERTAS · " + ("GRATIS" if price <= 0.0 else "$" + UiTheme.format_money(price))
	reroll_button.disabled = GameManager.run_money < price
	reroll_button.pressed.connect(func():
		if GameManager.reroll_offers():
			SoundManager.play_event("reroll")
			_after_purchase()
	)
	offers_list.add_child(reroll_button)

func _make_offer_row(index: int) -> ShopRow:
	var offer: Dictionary = GameManager.shop_offers[index]
	var offer_id: String = offer["id"]
	var data: Dictionary = ShopOffers.find(offer_id)
	var price: float = GameManager.get_offer_price(offer_id)
	var row := ShopRow.new()
	row.setup(data["name"], data["desc"], "", KIND_TAGS[ShopOffers.kind_of(offer_id)])
	row.set_art(ICONS.texture(ShopOffers.icon_key(offer_id)))
	if offer["sold"]:
		row.action_button.text = "COMPRADO"
		row.action_button.disabled = true
		return row
	row.action_button.text = "$" + UiTheme.format_money(price)
	row.action_button.disabled = GameManager.run_money < price
	row.action_button.pressed.connect(func():
		if GameManager.buy_offer(index):
			SoundManager.play_event("purchase")
			_after_purchase()
	)
	var reserved: bool = GameManager.reserved_offer == offer_id
	row.extra_button.visible = true
	row.extra_button.text = "RESERVADA" if reserved else "RESERVAR"
	row.extra_button.theme_type_variation = &"PremiumButton" if reserved else &"Button"
	row.extra_button.pressed.connect(func():
		GameManager.toggle_reserved_offer(offer_id)
		SoundManager.play_event("offer_reserve")
		_rebuild_offers()
	)
	return row

# Cualquier compra puede cambiar dinero, precios y estadísticas.
func _after_purchase() -> void:
	_refresh_ui()
	_refresh_tomorrow()
	_rebuild_offers()
	_refresh_affordability()

# --- Mejoras -----------------------------------------------------------------

func _rebuild_upgrade_shop(upgrade_keys: Array = []) -> void:
	var keys: Array = StatsManager.run_upgrade_definitions.keys() if upgrade_keys.is_empty() else upgrade_keys
	for key in keys:
		if not _upgrade_rows.has(key):
			var def: RunUpgradeData = StatsManager.run_upgrade_definitions[key]
			var card := ShopCard.create()
			card.setup(def.icon, def.name, "", "", "", true)
			card.action_button.theme_type_variation = &"BuyButton"
			card.action_button.pressed.connect(_on_buy_upgrade.bind(str(key)))
			items_container.add_child(card)
			_upgrade_rows[key] = {"card": card, "subtitle_lbl": card.subtitle_label, "buy_btn": card.action_button, "desc_lbl": card._desc_label}
		_update_upgrade_row(str(key))

# Texto del incremento real de la próxima compra; redondeo solo visual.
func _upgrade_effect_text(key: String) -> String:
	var bonus: float = 0.0
	var stat_name: String = ""
	match key:
		"damage":
			bonus = StatsManager.balance.run_damage_bonus_per_level
			stat_name = "Potencia"
			var current: float = StatsManager.get_final_damage()
			var increment: float = StatsManager.get_run_damage_upgrade_next_value() - current
			if current < StatsManager.balance.damage_pity_floor and increment > current * bonus:
				return "+" + UiTheme.format_stat(increment) + " Potencia"
		"energy_max":
			bonus = StatsManager.balance.run_energy_bonus_per_level
			stat_name = "Resistencia"
		"luck":
			bonus = StatsManager.balance.run_jackpot_bonus_per_level
			return "+" + UiTheme.format_stat(bonus * 100.0) + "% Jackpot"
		"money":
			bonus = StatsManager.balance.run_money_bonus_per_level
			stat_name = "Ganancias"
		"launch_rate":
			bonus = StatsManager.balance.run_launch_bonus_per_level
			stat_name = "Ritmo"
	return "+" + UiTheme.format_stat(bonus * 100.0) + "% " + stat_name

# Consecuencia práctica de la compra, para decidir con información.
func _upgrade_hint(key: String) -> String:
	match key:
		"damage":
			var hardest: float = 0.0
			for recipe_id: String in GameManager.get_available_recipe_ids():
				hardest = maxf(hardest, floorf(RecipeDatabase.get_recipe_data(recipe_id).max_hp * StatsManager.get_block_hardness_multiplier()))
			var now: int = ceili(hardest / StatsManager.get_final_damage())
			var next: int = ceili(hardest / StatsManager.get_run_damage_upgrade_next_value())
			return "Golpes al cubo más duro: %d%s" % [now, " → %d" % next if next < now else ""]
		"luck":
			return "y +%s%% de gomita dorada" % UiTheme.format_stat(StatsManager.balance.run_luck_golden_per_level * 100.0)
		"launch_rate":
			return "y +%s%% de ganancias" % UiTheme.format_stat(StatsManager.balance.run_launch_money_per_level * 100.0)
	return ""

func _update_upgrade_row(key: String) -> void:
	if not _upgrade_rows.has(key):
		return
	var row: Dictionary = _upgrade_rows[key]
	var cost: float = StatsManager.get_run_upgrade_cost(key)
	row["card"].update_current_stat(key)
	row["subtitle_lbl"].text = "Nivel " + str(StatsManager.run_upgrade_levels[key])
	row["subtitle_lbl"].visible = true
	var hint: String = _upgrade_hint(key)
	row["desc_lbl"].text = _upgrade_effect_text(key) + ("\n" + hint if not hint.is_empty() else "")
	row["buy_btn"].text = "$" + UiTheme.format_money(cost)
	row["buy_btn"].disabled = GameManager.run_money < cost

# Actualiza los valores finales también al cambiar herramientas, comodines o prestigio.
func _refresh_upgrade_stats() -> void:
	for key in _upgrade_rows:
		_update_upgrade_row(str(key))

# --- Recetas -----------------------------------------------------------------

func _rebuild_recipe_shop(selected_ids: Array[String] = []) -> void:
	var recipe_ids: Array[String] = RecipeDatabase.get_sorted_recipe_ids() if selected_ids.is_empty() else selected_ids
	for recipe_id in recipe_ids:
		var recipe_data: RecipeData = RecipeDatabase.get_recipe_data(recipe_id)
		if not _recipe_rows.has(recipe_id):
			var row := ShopRow.new()
			row.set_meta("item_id", recipe_id)
			row.set_art(ART.texture_for(recipe_id), ART.mirror_x_for(recipe_id))
			row.action_button.pressed.connect(_on_recipe_action.bind(str(recipe_id)))
			recipe_items_container.add_child(row)
			_recipe_rows[recipe_id] = {"card": row, "buy_btn": row.action_button, "price": 0}
		_recipe_rows[recipe_id]["price"] = StatsManager.get_recipe_price(recipe_data.price)
		_recipe_rows[recipe_id]["card"].setup(
			recipe_data.display_name,
			RecipeTraits.describe(recipe_id),
			"Dureza %s · $%s a $%s" % [UiTheme.format_stat(recipe_data.max_hp), UiTheme.format_money(recipe_data.min_reward), UiTheme.format_money(recipe_data.max_reward)])
		_sync_recipe_row(str(recipe_id))
	_refresh_slots_label()

func _sync_recipe_row(recipe_id: String) -> void:
	if not _recipe_rows.has(recipe_id):
		return
	var row: Dictionary = _recipe_rows[recipe_id]
	var card: ShopRow = row["card"]
	var button: Button = row["buy_btn"]
	if GameManager.is_recipe_unlocked_this_run(recipe_id):
		var active: bool = GameManager.is_recipe_active(recipe_id)
		card.set_locked(false)
		button.theme_type_variation = &"PrimaryButton" if active else &"Button"
		button.text = "EN CARTA" if active else "PRODUCIR"
		button.disabled = (active and GameManager.run_active_recipes.size() <= 1) \
			or (not active and GameManager.run_active_recipes.size() >= GameManager.get_recipe_slots())
		return
	button.theme_type_variation = &"BuyButton"
	if not GameManager.is_recipe_available(recipe_id):
		card.set_locked(true)
		button.text = "BLOQUEADA"
		button.disabled = true
		return
	card.set_locked(false)
	button.text = "$" + UiTheme.format_money(float(row["price"]))
	button.disabled = GameManager.run_money < int(row["price"])

func _on_recipe_action(recipe_id: String) -> void:
	if GameManager.is_recipe_unlocked_this_run(recipe_id):
		if GameManager.toggle_recipe_active(recipe_id):
			SoundManager.play_click()
	else:
		if not GameManager.is_recipe_available(recipe_id):
			return
		if not GameManager.spend_run_money(int(_recipe_rows[recipe_id]["price"])):
			return
		GameManager.unlock_recipe_this_run(recipe_id)
		SoundManager.play_event("recipe_unlock")
		UiTheme.pulse_label(_recipe_rows[recipe_id]["card"].art_rect, 1.12)
		_refresh_ui()
		_rebuild_offers()
	_refresh_affordability()

# --- Taller ------------------------------------------------------------------

# Solo la siguiente herramienta de la cadena se puede comprar.
func _is_tool_reachable(tool_id: String) -> bool:
	return GameManager.is_tool_available(tool_id)

func _rebuild_tool_shop(selected_ids: Array[String] = []) -> void:
	var tool_ids: Array[String] = StatsManager.get_sorted_tool_ids() if selected_ids.is_empty() else selected_ids
	for tool_id in tool_ids:
		var tool_data: ToolData = StatsManager.tools_db[tool_id]
		if not _tool_rows.has(tool_id):
			var row := ShopRow.new()
			row.set_meta("item_id", tool_id)
			row.set_art(ART.texture_for(tool_id), ART.mirror_x_for(tool_id))
			row.action_button.pressed.connect(_on_tool_action.bind(str(tool_id)))
			tool_items_container.add_child(row)
			_tool_rows[tool_id] = {"card": row, "buy_btn": row.action_button}
		var card: ShopRow = _tool_rows[tool_id]["card"]
		var button: Button = card.action_button
		card.setup(tool_data.name, tool_data.trait_desc, "Potencia " + UiTheme.format_stat(tool_data.damage), tool_data.trait_name.to_upper())
		var unlocked: bool = GameManager.is_tool_unlocked_this_run(tool_id)
		var reachable: bool = unlocked or _is_tool_reachable(str(tool_id))
		card.set_locked(not reachable)
		card.tag_label.visible = reachable and not tool_data.trait_name.is_empty()
		if unlocked:
			var equipped: bool = tool_id == GameManager.run_equipped_tool
			button.theme_type_variation = &"PrimaryButton" if equipped else &"Button"
			button.text = "EN USO" if equipped else "EQUIPAR"
			button.disabled = equipped
			continue
		button.theme_type_variation = &"BuyButton"
		if not reachable:
			button.text = "BLOQUEADA"
			button.disabled = true
		else:
			var price: int = StatsManager.get_tool_price(tool_data.price)
			button.text = "$" + UiTheme.format_money(float(price))
			button.disabled = GameManager.run_money < price

func _on_tool_action(tool_id: String) -> void:
	if GameManager.is_tool_unlocked_this_run(tool_id):
		GameManager.set_equipped_tool_this_run(tool_id)
		SoundManager.play_event("tool_equip")
	else:
		if not _is_tool_reachable(tool_id):
			return
		var tool_data: ToolData = StatsManager.tools_db[tool_id]
		if not GameManager.spend_run_money(StatsManager.get_tool_price(tool_data.price)):
			return
		GameManager.unlock_tool_this_run(tool_id)
		GameManager.set_equipped_tool_this_run(tool_id)
		SoundManager.play_event("tool_unlock")
		_refresh_ui()
		_rebuild_offers()
	UiTheme.pulse_label(_tool_rows[tool_id]["card"].art_rect, 1.12)
	_refresh_affordability()

func _on_buy_upgrade(upgrade_id: String) -> void:
	var cost: float = StatsManager.get_run_upgrade_cost(upgrade_id)
	if GameManager.spend_run_money(cost):
		SoundManager.play_event("purchase")
		StatsManager.buy_run_upgrade(upgrade_id)
		_refresh_ui()
		_update_upgrade_row(upgrade_id)
		UiTheme.pulse_label(_upgrade_rows[upgrade_id]["card"].current_stat_label)
		_rebuild_offers()
		_refresh_affordability()

# Actualiza disponibilidad según el dinero, sin crear nodos de las tiendas fijas.
func _refresh_affordability() -> void:
	_refresh_upgrade_stats()
	for recipe_id in _recipe_rows.keys():
		_sync_recipe_row(str(recipe_id))
	_rebuild_tool_shop()
	_refresh_slots_label()

# --- Salidas -----------------------------------------------------------------

func _on_stats_pressed() -> void:
	SoundManager.play_click()
	open_stats_requested.emit()

func _on_continue_pressed() -> void:
	SoundManager.play_click()
	visible = false
	start_next_order_requested.emit()

func _on_close_pressed() -> void:
	_on_continue_pressed()

# "Guardar y salir" desde el mercado: Main.gd persiste la run y sale al menú.
# El estado ORDER_CLEARED_CARD_SELECT queda en la instantánea para que al
# continuar se vuelva a abrir este mercado.
func _on_save_and_quit_pressed() -> void:
	SoundManager.play_click()
	visible = false
	save_and_quit_requested.emit()
