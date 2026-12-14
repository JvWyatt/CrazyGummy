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
const KIND_TAGS: Dictionary = {"boost": "SOLO MAÑANA", "specialty": "TODO EL NEGOCIO", "holiday": "OFERTA RARA"}
const GOLD := Color("#ffbe2e")
## Icono de cada mejora (el mismo que en el resto de la interfaz).
const UPGRADE_ICONS: Dictionary = {"damage": "power", "energy_max": "energy", "luck": "luck", "money": "money", "launch_rate": "rate"}

@onready var title_label: Label = $Panel/VBox/HeaderHBox/TitleLabel
@onready var money_label: Label = $Panel/VBox/HeaderHBox/MoneyLabel
@onready var close_button: Button = $Panel/VBox/HeaderHBox/CloseButton
@onready var tomorrow_panel: PanelContainer = $Panel/VBox/TomorrowPanel
@onready var tomorrow_title: Label = $Panel/VBox/TomorrowPanel/TomorrowVBox/TomorrowTitle
@onready var tomorrow_info: Label = $Panel/VBox/TomorrowPanel/TomorrowVBox/TomorrowInfo
@onready var tabs: TabContainer = $Panel/VBox/TabContainer
@onready var offers_list: VBoxContainer = $Panel/VBox/TabContainer/Ofertas/OffersList
@onready var items_container: VBoxContainer = $Panel/VBox/TabContainer/Mejoras/UpgradesBody/ItemsGrid
@onready var recipe_items_container: VBoxContainer = $Panel/VBox/TabContainer/Recetas/ItemsGrid
@onready var tool_items_container: VBoxContainer = $Panel/VBox/TabContainer/Herramientas/ItemsGrid
@onready var slots_label: Label = $Panel/VBox/SlotsLabel
@onready var stats_button: Button = $Panel/VBox/BottomHBox/StatsButton
@onready var save_and_quit_button: Button = $Panel/VBox/BottomHBox/SaveExitButton
@onready var continue_button: Button = $Panel/VBox/ContinueButton

# Filas cacheadas: comprar actualiza la misma fila sin reconstruir la tienda.
var _upgrade_rows: Dictionary = {} # key -> {card, subtitle_lbl, buy_btn, desc_lbl, bar}
var _path_picker: Control
var _recipe_rows: Dictionary = {} # recipe_id -> {card, buy_btn, price}
var _tool_rows: Dictionary = {} # tool_id -> {card, buy_btn}
var _prepare_queue: Array[Dictionary] = []
var reroll_button: Button
var _tomorrow_icon: TextureRect
var _opened_order: int = 0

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
	# Sin marco interior: las filas de cada puesto se apoyan directamente en el panel del mercado.
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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
	_opened_order = order_completed_num
	_refresh_continue_text()
	GameManager.prepare_shop()
	tabs.current_tab = 0
	_rebuild_ui()
	_check_pending_forks()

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
func _refresh_continue_text() -> void:
	# Con días libres comprados, el botón anuncia el día que de verdad se jugará.
	continue_button.text = "ABRIR DÍA %d" % (_opened_order + 1 + GameManager.pending_skip_days) if _opened_order > 0 else "CONTINUAR"

func _refresh_tomorrow() -> void:
	_refresh_continue_text()
	var day: int = GameManager.current_order + 1 + GameManager.pending_skip_days
	var target: String = "$" + UiTheme.format_money(GameManager.get_order_target_for(day))
	var modifier: Dictionary = GameManager.get_modifier_for(day)
	if modifier.is_empty():
		var until: int = DayOrders.EVERY - (day % DayOrders.EVERY)
		tomorrow_panel.theme_type_variation = &"Card"
		tomorrow_title.text = ("Mañana: día %d · meta %s" % [day, target]) if GameManager.pending_skip_days == 0 else ("Saltas %d d · juegas el día %d · meta %s" % [GameManager.pending_skip_days, day, target])
		_tomorrow_icon.visible = false
		tomorrow_info.text = "Pedido especial en %d %s" % [until, "día" if until == 1 else "días"]
	else:
		tomorrow_panel.theme_type_variation = &"PremiumPanel"
		tomorrow_title.text = "PEDIDO ESPECIAL: " + str(modifier["name"])
		_tomorrow_icon.visible = true
		tomorrow_info.text = "%s\nMeta %s · +%d de reputación" % [modifier["rule"], target, int(DayOrders.reputation_reward(day))]

func _refresh_slots_label() -> void:
	slots_label.visible = false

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
			SoundManager.play_event("offer_reroll")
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
	row.set_chips(EffectChips.from_offer_effects(data["effects"]))
	ShopIconHelp.bind(row.art_rect, "%s · %s\n%s\n%s" % [data["name"], KIND_TAGS[ShopOffers.kind_of(offer_id)], data["desc"], ShopHelpText.effects_summary(data["effects"])])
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
	row.extra_button.visible = ShopOffers.kind_of(offer_id) != "holiday"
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
# Cada tarjeta: nombre con mini-iconos de lo elegido, barra de nivel 0-10 con marcas en los hitos,
# fichas de cifras del próximo nivel (o iconos de las opciones) y el precio. Todo el cálculo
# vive en StatsManager (preview_run_upgrade); aquí solo se presenta.

func _rebuild_upgrade_shop(upgrade_keys: Array = []) -> void:
	var keys: Array = StatsManager.run_upgrade_definitions.keys() if upgrade_keys.is_empty() else upgrade_keys
	for key in keys:
		if not _upgrade_rows.has(key):
			var def: RunUpgradeData = StatsManager.run_upgrade_definitions[key]
			var card := RunUpgradeRow.new()
			card.name = "Upgrade_" + str(key)
			card.name_label.text = def.name
			card.set_art(ICONS.texture(str(UPGRADE_ICONS.get(key, "power"))))
			ShopIconHelp.bind(card.art_rect, def.name + "\n" + ShopHelpText.icon(str(UPGRADE_ICONS[key])) + "\nDura este negocio. Cada cinco niveles eliges una especialización.")
			card.action_button.pressed.connect(_on_buy_upgrade.bind(str(key)))
			items_container.add_child(card)
			_upgrade_rows[key] = {"card": card, "subtitle_lbl": card.subtitle_label, "buy_btn": card.action_button, "desc_lbl": card.info_label, "bar": card.bar}
		_update_upgrade_row(str(key))

# Especializaciones ya elegidas, agrupadas: [{"id", "rank", "option"}] en orden de primera elección.
func _chosen_specializations(key: String) -> Array[Dictionary]:
	var ranks: Dictionary = {}
	var order: Array[String] = []
	var level: int = int(StatsManager.run_upgrade_levels[key])
	var chosen: Variant = StatsManager.run_upgrade_choices.get(key, {})
	if chosen is Dictionary:
		var tiers: Array = chosen.keys().map(func(tier_key: Variant) -> int: return int(str(tier_key)))
		tiers.sort()
		for tier: int in tiers:
			var spec_id: String = str(chosen[str(tier)])
			if tier > level or not UpgradeSpecializations.has_spec(key, spec_id):
				continue
			if not ranks.has(spec_id):
				order.append(spec_id)
			ranks[spec_id] = int(ranks.get(spec_id, 0)) + 1
	var result: Array[Dictionary] = []
	for spec_id: String in order:
		result.append({"id": spec_id, "rank": int(ranks[spec_id]), "option": UpgradeSpecializations.make_option(UpgradeSpecializations.find(spec_id), int(ranks[spec_id]))})
	return result

func _update_upgrade_row(key: String) -> void:
	if not _upgrade_rows.has(key):
		return
	var row: Dictionary = _upgrade_rows[key]
	var def: RunUpgradeData = StatsManager.run_upgrade_definitions[key]
	var card: RunUpgradeRow = row["card"]
	var level: int = int(StatsManager.run_upgrade_levels[key])
	card.update_current_stat(key)
	card.name_label.text = def.name
	# Mini-iconos de las especializaciones elegidas (el detalle va en el tooltip).
	var chosen_entries: Array = []
	for entry: Dictionary in _chosen_specializations(key):
		var option: RunUpgradeMilestone = entry["option"]
		var spec: Dictionary = UpgradeSpecializations.find(str(entry["id"]))
		var rank: int = int(entry["rank"])
		var tip: String = "%s%s\n%s\n%s" % [spec["title"], "" if rank <= 1 else " · " + UpgradeSpecializations.roman(rank), UpgradeSpecializations.describe(spec, 1) if rank <= 1 else _total_text(spec, rank), ShopHelpText.effects_summary(spec["effects"])]
		chosen_entries.append({"texture": ICONS.texture(str(option.get_meta("icon_key"))), "tip": tip})
	card.set_chosen(chosen_entries)
	# Nivel total en la esquina; la barra solo mide el avance hasta la próxima especialización.
	row["subtitle_lbl"].text = "Nv. %d" % level
	row["subtitle_lbl"].self_modulate = Color("#ff8fc0")
	row["subtitle_lbl"].visible = true
	var pending: bool = _pending_tier(key) > 0
	var cycle: int = level % UpgradeSpecializations.CHOICE_EVERY
	var next_tier: int = UpgradeSpecializations.next_choice_level(level)
	var choice_next: bool = pending or (cycle == UpgradeSpecializations.CHOICE_EVERY - 1 and not StatsManager.get_choice_pool(key, next_tier).is_empty())
	var hint: String = "Elige una especialización pendiente" if pending else "Especialización en el nivel %d" % next_tier
	row["bar"].set_progress(UpgradeSpecializations.CHOICE_EVERY if pending else cycle, choice_next, hint)
	ShopIconHelp.bind(card.bar, hint + "\nLos cinco tramos cuentan niveles hasta la próxima especialización. El rombo anuncia una elección que añade un beneficio durante este negocio.")
	row["desc_lbl"].visible = false
	card.remove_theme_stylebox_override("panel")
	var button: Button = row["buy_btn"]
	button.theme_type_variation = &"BuyButton"
	var preview: Dictionary = StatsManager.preview_run_upgrade(key)
	if pending:
		# Nivel de elección alcanzado sin opción (partida antigua): elegir es gratis.
		card.show_icons(_offer_icons(key, _pending_tier(key)))
		button.text = "ELEGIR"
		button.disabled = false
		return
	if int(preview.get("choice_tier", 0)) > 0:
		card.show_icons(_offer_icons(key, int(preview["choice_tier"])))
	else:
		var chips: Array = preview.get("chips", [])
		for chip: Dictionary in chips:
			var explanation: String = ShopHelpText.icon(str(chip["icon"]))
			if key == "damage" and chip["icon"] == "stat_hardness":
				explanation = "Golpes necesarios para romper el cubo más duro disponible. Menos golpes significa producir esa gomita más rápido."
			elif key == "energy_max":
				explanation = "Golpes disponibles por día según tu resistencia y el coste de cada golpe. Más golpes permiten romper más cubos."
			elif key == "money":
				explanation = "Premio medio estimado por cubo de la receta más avanzada disponible, antes y después de comprar la mejora."
			elif key == "launch_rate":
				explanation = "Cubos estimados que aparecen durante un día, antes y después de la mejora. Más cubos ofrecen más oportunidades de producir."
			chip["help"] = str(chip["text"]) + "\n" + explanation
		card.show_chips(chips)
	var cost: float = StatsManager.get_run_upgrade_cost(key)
	button.text = "$" + UiTheme.format_money(cost)
	button.disabled = GameManager.run_money < cost

# Efecto acumulado de una especialización repetida: «Crítico: +4%».
func _total_text(spec: Dictionary, rank: int) -> String:
	var lines: Array[String] = []
	for part: Array in spec["parts"]:
		lines.append("%s: %s%s%s" % [part[0], part[1], ("%.2f" % (float(part[2]) * rank)).rstrip("0").rstrip(".").replace(".", ","), part[3]])
	return "\n".join(lines)

func _pending_tier(key: String) -> int:
	for entry: Dictionary in StatsManager.get_pending_choices():
		if entry["id"] == key:
			return int(entry["tier"])
	return 0

func _offer_icons(key: String, tier: int) -> Array:
	var icons: Array = []
	for offer: RunUpgradeMilestone in StatsManager.get_choice_offers(key, tier):
		icons.append({"texture": ICONS.texture(str(offer.get_meta("icon_key"))), "tip": offer.title + "\n" + offer.desc + "\n" + ShopHelpText.effects_summary(offer.effects)})
	return icons

# Actualiza los valores finales también al cambiar herramientas, comodines o prestigio.
func _refresh_upgrade_stats() -> void:
	for key in _upgrade_rows:
		_update_upgrade_row(str(key))

# --- Selector de especialización (niveles 5, 10, 15…) ------------------------------
# Dos tarjetas: icono, nombre corto y el efecto exacto (o «antes → después» al repetir).

# Elecciones pendientes (partidas antiguas o depuración): selector gratis y obligatorio.
func _check_pending_forks() -> void:
	if _path_picker != null and is_instance_valid(_path_picker):
		return
	var pending: Array[Dictionary] = StatsManager.get_pending_choices()
	if not pending.is_empty():
		_open_path_picker(str(pending[0]["id"]), int(pending[0]["tier"]), true)

func _close_path_picker() -> void:
	if _path_picker != null and is_instance_valid(_path_picker):
		_path_picker.queue_free()
	_path_picker = null

func _open_path_picker(upgrade_id: String, tier: int, mandatory: bool) -> void:
	_close_path_picker()
	var options: Array[RunUpgradeMilestone] = StatsManager.get_choice_offers(upgrade_id, tier)
	if options.is_empty():
		return
	var def: RunUpgradeData = StatsManager.run_upgrade_definitions[upgrade_id]
	var overlay := Control.new()
	overlay.name = "PathPicker"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 5
	add_child(overlay)
	_path_picker = overlay
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.01, 0.08, 0.82)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ModalPanel"
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 10)
	box.add_child(title_row)
	var title_icon := TextureRect.new()
	title_icon.texture = ICONS.texture(str(UPGRADE_ICONS.get(upgrade_id, "power")))
	title_icon.custom_minimum_size = Vector2(44, 44)
	title_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_row.add_child(title_icon)
	ShopIconHelp.bind(title_icon, def.name + "\n" + ShopHelpText.icon(str(UPGRADE_ICONS[upgrade_id])))
	var title := Label.new()
	title.name = "PickerTitle"
	title.text = "%s · Nivel %d" % [def.name, tier]
	title.theme_type_variation = &"Title"
	title_row.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Elige una especialización · dura todo el negocio"
	subtitle.theme_type_variation = &"CaptionLabel"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var cost: float = StatsManager.get_run_upgrade_cost(upgrade_id)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	box.add_child(cards)
	for option: RunUpgradeMilestone in options:
		var card := PanelContainer.new()
		card.theme_type_variation = &"Card"
		card.custom_minimum_size = Vector2(196, 0)
		cards.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		card.add_child(column)
		var frame := PanelContainer.new()
		frame.theme_type_variation = &"IllustratedCard"
		frame.custom_minimum_size = Vector2(112, 112)
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(frame)
		var picture := TextureRect.new()
		picture.texture = ICONS.texture(str(option.get_meta("icon_key")))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(picture)
		ShopIconHelp.bind(picture, option.title + "\n" + option.desc + "\n" + ShopHelpText.effects_summary(option.effects))
		var option_title := Label.new()
		option_title.text = option.title
		option_title.theme_type_variation = &"CardTitle"
		option_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		option_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(option_title)
		var effect_label := Label.new()
		effect_label.name = "Effect_" + option.id
		effect_label.text = option.desc
		effect_label.theme_type_variation = &"HudSmall"
		effect_label.add_theme_color_override("font_color", EffectChips.GOOD)
		effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(effect_label)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(spacer)
		var choose := Button.new()
		choose.name = "Choose_" + option.id
		choose.theme_type_variation = &"BuyButton"
		choose.text = "ELEGIR" if mandatory else "$" + UiTheme.format_money(cost)
		choose.disabled = not mandatory and GameManager.run_money < cost
		choose.pressed.connect(_on_path_chosen.bind(upgrade_id, tier, option.id, mandatory))
		column.add_child(choose)
	if not mandatory:
		var cancel := Button.new()
		cancel.name = "CancelPicker"
		cancel.text = "CANCELAR"
		cancel.pressed.connect(func():
			SoundManager.play_event("button_back")
			_close_path_picker())
		box.add_child(cancel)

func _on_path_chosen(upgrade_id: String, tier: int, milestone_id: String, mandatory: bool) -> void:
	var done: bool = false
	if mandatory:
		done = StatsManager.choose_run_upgrade_milestone(upgrade_id, tier, milestone_id)
	else:
		done = GameManager.try_buy_run_upgrade(upgrade_id, milestone_id)
	_close_path_picker()
	if not done:
		return
	SoundManager.play_event("unlock" if mandatory else "purchase")
	_after_upgrade_change(upgrade_id)
	if mandatory:
		_check_pending_forks.call_deferred()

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
			"")
		var recipe_chips: Array[Dictionary] = [
			{"icon": "stat_hardness", "text": UiTheme.format_stat(recipe_data.max_hp), "tone": EffectChips.NEUTRAL, "help": "Dureza base: daño necesario para romper este cubo antes de aplicar modificadores. Menos dureza requiere menos golpes."},
			{"icon": "money", "text": "$%s–%s" % [UiTheme.format_money(recipe_data.min_reward), UiTheme.format_money(recipe_data.max_reward)], "tone": EffectChips.NEUTRAL, "help": "Recompensa base: rango de dinero que produce esta receta al romper el cubo, antes de aplicar bonificaciones."}]
		recipe_chips.append_array(EffectChips.from_recipe_traits(RecipeTraits.of(recipe_id)))
		_recipe_rows[recipe_id]["card"].set_chips(recipe_chips)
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
		card.setup(tool_data.name, tool_data.trait_desc, "", tool_data.trait_name.to_upper())
		card.set_chips([{"icon": "power", "text": UiTheme.format_stat(tool_data.damage), "tone": EffectChips.NEUTRAL}], false)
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
	if StatsManager.is_run_upgrade_maxed(upgrade_id):
		return
	# Una elección pendiente se resuelve gratis; la compra que llega a un nivel de elección la pide antes de cobrar.
	var pending_tier: int = _pending_tier(upgrade_id)
	if pending_tier > 0:
		_open_path_picker(upgrade_id, pending_tier, true)
		return
	var tier: int = StatsManager.run_upgrade_requires_choice(upgrade_id)
	if tier > 0:
		if GameManager.run_money >= StatsManager.get_run_upgrade_cost(upgrade_id):
			_open_path_picker(upgrade_id, tier, false)
		return
	if GameManager.try_buy_run_upgrade(upgrade_id):
		SoundManager.play_event("purchase")
		_after_upgrade_change(upgrade_id)

func _after_upgrade_change(upgrade_id: String) -> void:
	_refresh_ui()
	_update_upgrade_row(upgrade_id)
	if _upgrade_rows.has(upgrade_id):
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
