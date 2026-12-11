extends Control
## Guía rápida: se muestra antes de la primera partida y desde el menú.
## Solo explica reglas existentes; los valores salen del balance real.

signal start_requested

const COLLECTION_ART: Script = preload("res://src/ui/theme/collection_art.gd")
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")

@onready var steps: VBoxContainer = $Panel/VBox/Scroll/Steps
@onready var action_button: Button = $Panel/VBox/ActionButton

var _start_after: bool = false

func _ready() -> void:
	visible = false
	action_button.pressed.connect(_on_action_pressed)

func open_modal(start_after: bool) -> void:
	_start_after = start_after
	action_button.text = "¡A JUGAR!" if start_after else "ENTENDIDO"
	_build_steps()
	visible = true
	UiTheme.pop_in($Panel)

func _build_steps() -> void:
	for child in steps.get_children():
		child.queue_free()
	_add_step(COLLECTION_ART.texture_for("tool_fists"), "1 · Desliza para golpear",
		"Pasa el dedo a través de los cubos hasta romperlos. Para golpear otra vez, sal y vuelve a entrar.")
	_add_step(ICONS.texture("time"), "2 · Cumple la meta del día",
		"Tienes %d s. Cada golpe gasta resistencia ⚡. Lo que ganes por encima de la meta es BONUS." % int(GameManager.get_round_time()))
	_add_step(preload("res://assets/ui/backgrounds/floaters/hard_candy.png"), "3 · Evita el caramelo duro",
		"El bloque granate te quita resistencia y rompe tu racha.")
	_add_step(COLLECTION_ART.texture_for("bear_classic"), "4 · Haz crecer el negocio",
		"Al cerrar el día se paga el impuesto (igual a la meta), eliges un comodín y compras mejoras, recetas y herramientas.")

func _add_step(texture: Texture2D, title: String, text: String) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(84, 84)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	for entry: Array in [[title, &"CardTitle"], [text, &"Body"]]:
		var label := Label.new()
		label.text = entry[0]
		label.theme_type_variation = entry[1]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
	steps.add_child(card)

func _on_action_pressed() -> void:
	SoundManager.play_click()
	SettingsManager.mark_tutorial_seen()
	visible = false
	if _start_after:
		start_requested.emit()

# Botón Atrás: cierra sin iniciar la partida.
func _on_close_pressed() -> void:
	SoundManager.play_click()
	visible = false
