extends Control
# ============================================================================
# CardSelectionModal: cierre del día. Resume ganancias e impuesto (que se paga
# automáticamente aquí; si no se puede, el negocio termina, ver Main.gd) y deja
# elegir UN comodín entre cartas boca arriba. Tocar una carta la selecciona y
# muestra qué cambia; ELEGIR la confirma.
# ============================================================================

signal card_chosen(order_num: int)
signal unpayable

const BASE_CARDS: int = 3

@export_range(120.0, 260.0) var card_max_width: float = 208.0

@onready var cards_container: HBoxContainer = $Panel/VBox/CardsHBox
@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var subtitle_label: Label = $Panel/VBox/SubtitleLabel
@onready var earned_value: Label = $Panel/VBox/SummaryPanel/SummaryVBox/Columns/Earned/EarnedValue
@onready var tax_value: Label = $Panel/VBox/SummaryPanel/SummaryVBox/Columns/Tax/TaxValue
@onready var profit_value: Label = $Panel/VBox/SummaryPanel/SummaryVBox/Columns/Profit/ProfitValue
@onready var next_target_value: Label = $Panel/VBox/SummaryPanel/SummaryVBox/NextTargetValue
@onready var achievements_label: Label = $Panel/VBox/SummaryPanel/SummaryVBox/AchievementsLabel
@onready var preview_label: Label = $Panel/VBox/PreviewPanel/PreviewLabel
@onready var reroll_button: Button = $Panel/VBox/RerollButton
@onready var choose_button: Button = $Panel/VBox/ChooseButton

var current_completed_order: int = 1
var selected_card: Dictionary = {}
var _selection_committed: bool = false
var _prize_icon: TextureRect

func _ready() -> void:
	visible = false
	# Regalo junto al subtítulo cuando el comodín es el premio de un pedido especial.
	_prize_icon = TextureRect.new()
	_prize_icon.texture = preload("res://src/ui/theme/gummy_icons.gd").texture("prize")
	_prize_icon.custom_minimum_size = Vector2(46, 46)
	_prize_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prize_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prize_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_icon.visible = false
	var subtitle_row := HBoxContainer.new()
	subtitle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	subtitle_label.get_parent().add_child(subtitle_row)
	subtitle_label.get_parent().move_child(subtitle_row, subtitle_label.get_index())
	subtitle_label.reparent(subtitle_row)
	subtitle_row.add_child(_prize_icon)
	cards_container.resized.connect(_resize_cards)
	reroll_button.pressed.connect(_on_reroll_pressed)
	choose_button.pressed.connect(_on_choose_pressed)

func open_modal(order_completed_num: int) -> void:
	current_completed_order = order_completed_num
	_selection_committed = false
	visible = true
	UiTheme.pop_in($Panel)
	UiTheme.confetti_burst($Panel, Vector2(maxf($Panel.size.x * 0.5, 360.0), 70.0), 120)
	title_label.text = "¡DÍA %d LISTO!" % order_completed_num

	# Impuesto (objetivo del día): se paga automáticamente al completar el día.
	var tax: float = GameManager.order_target
	var earned: float = GameManager.order_progress
	if not GameManager.pay_day_tax_once():
		visible = false
		unpayable.emit()
		return

	earned_value.text = "$" + UiTheme.format_money(earned)
	tax_value.text = "-$" + UiTheme.format_money(tax)
	profit_value.text = "$" + UiTheme.format_money(GameManager.run_money)
	var next_day: int = GameManager.current_order + 1
	next_target_value.text = "Meta de mañana: $" + UiTheme.format_money(GameManager.get_order_target_for(next_day))
	var recent: Array[String] = AchievementManager.take_recent_unlocks()
	achievements_label.visible = not recent.is_empty()
	achievements_label.text = "Logros de hoy: " + ", ".join(recent)
	_deal_cards()
	GameManager.checkpoint_phase = "cards"
	SaveManager.save_active_run(GameManager.capture_run_state())

func _deal_cards(announce: bool = true) -> void:
	selected_card = {}
	for child in cards_container.get_children():
		cards_container.remove_child(child)
		child.queue_free()
	var special: bool = DayOrders.is_special(current_completed_order)
	subtitle_label.text = "Premio del pedido especial" if special else "Elige un comodín"
	_prize_icon.visible = special
	var count: int = BASE_CARDS + (1 if StatsManager.has_perk("perk_mano") else 0)
	var cards: Array[Dictionary] = []
	for card_id: String in GameManager.pending_card_ids:
		var saved_card: Dictionary = CardDatabase.get_card(card_id)
		if not saved_card.is_empty():
			cards.append(saved_card)
	if cards.is_empty():
		cards = CardDatabase.get_random_cards(count, StatsManager.get_exhausted_card_effects(), 1 if special else 0)
		GameManager.pending_card_ids.clear()
		for card_data: Dictionary in cards:
			GameManager.pending_card_ids.append(str(card_data["id"]))
	for card_data in cards:
		var card := JokerCard.new()
		var family: String = CardDatabase.family_of(card_data["effect_type"])
		var info: Dictionary = CardDatabase.FAMILIES[family]
		card.setup(card_data, card_max_width, str(info["name"]))
		card.tapped.connect(select_card)
		cards_container.add_child(card)
	# Al cambiar cartas solo suena el barajado (reroll), no además el reparto.
	if announce:
		SoundManager.play_event("card_deal")
	preview_label.text = ""
	choose_button.disabled = true
	_refresh_reroll()
	_resize_cards.call_deferred()

func select_card(card_data: Dictionary) -> void:
	if _selection_committed:
		return
	# Tocar la carta ya elegida no repite el sonido de previsualización.
	if selected_card != card_data:
		SoundManager.play_event("card_flip")
	selected_card = card_data
	for card: JokerCard in cards_container.get_children():
		card.selected = card.data == card_data
	var text: String = StatsManager.preview_card(card_data["effect_type"], float(card_data["effect_value"]))
	var family: String = CardDatabase.family_of(card_data["effect_type"])
	var info: Dictionary = CardDatabase.FAMILIES[family]
	var after: int = StatsManager.get_family_count(family) + 1
	if after % CardDatabase.SET_SIZE == 0:
		text += "\n¡Completa %s! %s" % [info["name"], info["bonus_text"]]
	preview_label.text = text
	choose_button.disabled = false

func _refresh_reroll() -> void:
	var price: float = GameManager.get_card_reroll_price()
	reroll_button.text = "OTRAS CARTAS · GRATIS" if price <= 0.0 else "OTRAS CARTAS · $" + UiTheme.format_money(price)
	reroll_button.disabled = GameManager.run_money < price

func _on_reroll_pressed() -> void:
	if _selection_committed or not GameManager.spend_run_money(GameManager.get_card_reroll_price()):
		return
	GameManager.card_rerolls_today += 1
	GameManager.pending_card_ids.clear()
	SoundManager.play_event("reroll")
	profit_value.text = "$" + UiTheme.format_money(GameManager.run_money)
	_deal_cards(false)
	SaveManager.save_active_run(GameManager.capture_run_state())

func _resize_cards() -> void:
	var cards := cards_container.get_children()
	if cards.is_empty():
		return
	var gap: int = cards_container.get_theme_constant("separation")
	var width: float = floorf(minf(card_max_width, (cards_container.size.x - gap * (cards.size() - 1) - 12.0) / cards.size()))
	for card in cards:
		if card is JokerCard and not is_equal_approx(card.custom_minimum_size.x, width):
			card.set_width(width)

func _on_choose_pressed() -> void:
	if _selection_committed or not visible or selected_card.is_empty():
		return
	_selection_committed = true
	visible = false
	SoundManager.play_event("card_select")
	StatsManager.apply_card_upgrade(
		selected_card["id"],
		selected_card["effect_type"],
		selected_card["effect_value"],
		selected_card["title"]
	)
	GameManager.pending_card_ids.clear()
	GameManager.checkpoint_phase = "market"
	SaveManager.save_active_run(GameManager.capture_run_state())
	card_chosen.emit(current_completed_order)
