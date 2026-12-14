extends Control
# ============================================================================
# ResultsModal: resumen del negocio exitoso, cerrado o en quiebra.
# ============================================================================

signal return_to_menu_requested
signal tickets_requested

@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var reason_label: Label = $Panel/VBox/ReasonLabel
@onready var orders_label: Label = $Panel/VBox/StatsVBox/OrdersLabel
@onready var money_label: Label = $Panel/VBox/StatsVBox/MoneyLabel
@onready var gummies_label: Label = $Panel/VBox/StatsVBox/GummiesLabel
@onready var jackpots_label: Label = $Panel/VBox/StatsVBox/JackpotsLabel
@onready var golden_label: Label = $Panel/VBox/StatsVBox/GoldenLabel
@onready var prestige_earned_label: Label = $Panel/VBox/PrestigeContainer/VBox/PrestigeEarnedLabel
@onready var continue_btn: Button = $Panel/VBox/ContinueButton
var reward_button: Button
var ticket_button: Button
var reward_status: Label
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
var _access: SessionAccess
var _summary: Dictionary = {}

func _ready() -> void:
	visible = false
	continue_btn.pressed.connect(_on_continue_pressed)
	continue_btn.text = "VOLVER AL MENÚ"
	var scroll := ScrollContainer.new()
	scroll.set_script(preload("res://src/ui/layout/touch_scroll_container.gd"))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 120
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	$Panel/VBox.add_child(scroll)
	$Panel/VBox.move_child(scroll, 1)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	for control: Control in [reason_label, $Panel/VBox/HSeparator, $Panel/VBox/StatsVBox, $Panel/VBox/PrestigeContainer]:
		control.reparent(body)
	reward_status = Label.new()
	reward_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(reward_status)
	reward_button = Button.new()
	reward_button.theme_type_variation = &"PremiumButton"
	reward_button.custom_minimum_size.y = 60
	body.add_child(reward_button)
	reward_button.pressed.connect(_claim_reward)
	ticket_button = Button.new()
	ticket_button.custom_minimum_size.y = 56
	ticket_button.icon = preload("res://src/ui/theme/gummy_icons.gd").texture("ticket")
	ticket_button.expand_icon = true
	ticket_button.add_theme_constant_override("icon_max_width", 32)
	$Panel/VBox.add_child(ticket_button)
	$Panel/VBox.move_child(ticket_button, continue_btn.get_index())
	ticket_button.pressed.connect(func(): tickets_requested.emit())

func bind_access(access: SessionAccess) -> void:
	_access = access
	_access.tickets_changed.connect(func(_tickets: int, _unlimited: bool): refresh_access())
	_access.ad_resolved.connect(func(_id: String, _outcome: String): refresh_access())
	SaveManager.prestige_changed.connect(func(_amount: float): refresh_access())

func open_modal(summary: Dictionary) -> void:
	_summary = summary.duplicate(true)
	visible = true
	if summary.get("successful", false):
		title_label.text = "NEGOCIO EXITOSO"
	elif summary.get("end_reason", "failed") == "quit":
		title_label.text = "NEGOCIO FINALIZADO"
	else:
		title_label.text = "NEGOCIO EN QUIEBRA"
	_show_reason(summary)
	UiTheme.pop_in($Panel)
	orders_label.text = "Días completados: " + str(summary.get("completed_orders", 0))
	money_label.text = "Ganancias: $" + UiTheme.format_money(float(summary.get("money_generated", 0.0)))
	gummies_label.text = "Gomitas: " + UiTheme.format_count(float(summary.get("gummies_produced", 0)))
	jackpots_label.text = "Jackpots: " + UiTheme.format_count(float(summary.get("jackpots", 0)))
	golden_label.text = "Gomitas doradas: " + UiTheme.format_count(float(summary.get("golden_gummies", 0)))
	ICONS.set_text_with_icon(prestige_earned_label, "+ " + UiTheme.format_money(float(summary.get("earned_prestige", 0))), "prestige", 34.0)
	refresh_access()

func refresh_access() -> void:
	if not is_instance_valid(_access) or not is_instance_valid(reward_button):
		return
	var reward := _access.prestige_reward(str(_summary.get("run_id", "")))
	var amount: float = float(reward.get("amount", 0.0))
	var claimed: bool = bool(reward.get("claimed", false))
	# Duplicar es una opción solo tras perder; nunca se aplica sola, ni con Premium.
	var defeated: bool = _is_loss()
	var available: bool = defeated and amount > 0.0
	reward_button.visible = available
	reward_status.visible = available
	reward_button.disabled = claimed or (not _access.premium and not _access.ads_enabled)
	reward_button.text = "RECOMPENSA DUPLICADA" if claimed else ("DUPLICAR · BENEFICIO PREMIUM" if _access.premium else "DUPLICAR VIENDO UN ANUNCIO")
	reward_status.text = ("Extra recibido: +%s de reputación" if claimed else ("Beneficio Premium: duplica +%s de reputación sin anuncio" if _access.premium else "Opcional: +%s de reputación extra · solo días jugados")) % UiTheme.format_money(amount) if available else ""
	if claimed:
		ICONS.set_text_with_icon(prestige_earned_label, "+ %s" % UiTheme.format_money(amount * 2.0), "prestige", 34.0)
	# Premium no tiene interfaz de tickets.
	ticket_button.visible = not _access.premium
	ticket_button.text = "Tickets ilimitados · Premium" if _access.premium else ("Tickets ilimitados · Debug" if _access.infinite_tickets else "Tickets %d/5" % _access.tickets)
	if not _access.is_unlimited() and _access.tickets < SessionAccess.MAX_TICKETS:
		var seconds := _access.seconds_to_next_ticket()
		ticket_button.text += " · %02d:%02d" % [seconds / 60, seconds % 60]

## Perder = quiebra o cierre voluntario del negocio (ambos consumen ticket y permiten duplicar).
func _is_loss() -> bool:
	return str(_summary.get("end_reason", "")) in ["failed", "quit"] and not bool(_summary.get("successful", false))

func _claim_reward() -> void:
	if not _is_loss() or not _access.claim_prestige_reward(str(_summary.get("run_id", ""))):
		reward_status.text = "No disponible. Comprueba el estado y vuelve a intentarlo."
	else:
		refresh_access()

# Explica la derrota y qué reforzar en el siguiente negocio.
func _show_reason(summary: Dictionary) -> void:
	var missing: String = "$" + UiTheme.format_money(float(summary.get("missing_money", 0.0)))
	var text: String = ""
	match str(summary.get("fail_reason", "")):
		"time":
			text = "Se acabó el tiempo: faltaron %s.\nMejora Potencia o Ritmo." % missing
		"energy":
			text = "Sin resistencia: faltaron %s.\nMejora Resistencia o tu herramienta." % missing
		"tax":
			text = "No alcanzó para pagar el impuesto del día."
	reason_label.text = text
	reason_label.visible = not text.is_empty()

func _on_continue_pressed() -> void:
	SoundManager.play_click()
	# Si no se duplicó ahora, la recompensa extra ya no se puede reclamar después.
	SaveManager.expire_run_reward(str(_summary.get("run_id", "")))
	visible = false
	emit_signal("return_to_menu_requested")
