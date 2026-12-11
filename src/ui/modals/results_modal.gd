extends Control
# ============================================================================
# ResultsModal: resumen del negocio exitoso, cerrado o en quiebra.
# ============================================================================

signal return_to_menu_requested

@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var reason_label: Label = $Panel/VBox/ReasonLabel
@onready var orders_label: Label = $Panel/VBox/StatsVBox/OrdersLabel
@onready var money_label: Label = $Panel/VBox/StatsVBox/MoneyLabel
@onready var gummies_label: Label = $Panel/VBox/StatsVBox/GummiesLabel
@onready var jackpots_label: Label = $Panel/VBox/StatsVBox/JackpotsLabel
@onready var golden_label: Label = $Panel/VBox/StatsVBox/GoldenLabel
@onready var prestige_earned_label: Label = $Panel/VBox/PrestigeContainer/VBox/PrestigeEarnedLabel
@onready var continue_btn: Button = $Panel/VBox/ContinueButton

func _ready() -> void:
	visible = false
	continue_btn.pressed.connect(_on_continue_pressed)

func open_modal(summary: Dictionary) -> void:
	visible = true
	if summary.get("successful", false):
		title_label.text = "🏆 NEGOCIO EXITOSO"
	elif summary.get("end_reason", "failed") == "quit":
		title_label.text = "NEGOCIO FINALIZADO"
	else:
		title_label.text = "NEGOCIO EN QUIEBRA"
	_show_reason(summary)
	UiTheme.pop_in($Panel)
	orders_label.text = "📋 Días completados en el negocio: " + str(summary.get("completed_orders", 0))
	money_label.text = "💰 Ganancias generadas: $" + UiTheme.format_money(float(summary.get("money_generated", 0.0)))
	gummies_label.text = "🍬 Gomitas producidas: " + UiTheme.format_count(float(summary.get("gummies_produced", 0)))
	jackpots_label.text = "⭐ Jackpots conseguidos: " + UiTheme.format_count(float(summary.get("jackpots", 0)))
	golden_label.text = "✨ Gomitas doradas: " + UiTheme.format_count(float(summary.get("golden_gummies", 0)))
	prestige_earned_label.text = "+ " + UiTheme.format_money(float(summary.get("earned_prestige", 0))) + " ⭐"

# Explica la derrota y qué reforzar en el siguiente negocio.
func _show_reason(summary: Dictionary) -> void:
	var missing: String = "$" + UiTheme.format_money(float(summary.get("missing_money", 0.0)))
	var text: String = ""
	match str(summary.get("fail_reason", "")):
		"time":
			text = "Se acabó el tiempo: faltaron %s.\nPrueba a mejorar Potencia o Ritmo." % missing
		"energy":
			text = "Te quedaste sin resistencia: faltaron %s.\nPrueba a mejorar Resistencia o tu herramienta." % missing
		"tax":
			text = "No alcanzó para pagar el impuesto del día."
	reason_label.text = text
	reason_label.visible = not text.is_empty()

func _on_continue_pressed() -> void:
	SoundManager.play_click()
	visible = false
	emit_signal("return_to_menu_requested")
