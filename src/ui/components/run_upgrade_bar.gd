class_name RunUpgradeBar
extends Control
## Barra cíclica de una mejora del mercado: cinco tramos que se llenan con cada nivel y se vacían
## al completar la especialización (niveles 5, 10, 15…). No representa un máximo de la categoría.
## El rombo del extremo se enciende cuando la próxima compra ofrece una elección.
## Pulsar la barra muestra una pista breve. Solo presenta datos: quien la usa decide qué contar.

signal mark_pressed(text: String)

const FILL_COLOR := Color("#ff5c9a")
const FILL_READY := Color("#ffbe2e")
const EMPTY_COLOR := Color("#2d1a52")
const MARK_LIT := Color("#ffd54a")
const MARK_DIM := Color("#7a5cb0")
const GAP: float = 4.0
const MARK_SPACE: float = 26.0

var segments: int = 5
var filled: int = 0
var choice_next: bool = false
var hint: String = ""

func _init() -> void:
	custom_minimum_size = Vector2(0, 26)
	mouse_filter = Control.MOUSE_FILTER_STOP

## `filled`: tramos llenos (0–5). `choice_next`: la próxima compra ofrece una especialización.
func set_progress(p_filled: int, p_choice_next: bool, p_hint: String) -> void:
	filled = clampi(p_filled, 0, segments)
	choice_next = p_choice_next
	hint = p_hint
	tooltip_text = p_hint
	queue_redraw()

func _slot_rect(index: int) -> Rect2:
	var usable: float = maxf(10.0, size.x - MARK_SPACE)
	var slot_width: float = (usable - GAP * float(segments - 1)) / float(segments)
	return Rect2(Vector2(float(index) * (slot_width + GAP), size.y - 14.0), Vector2(slot_width, 11.0))

func _draw() -> void:
	var ready_to_choose: bool = filled >= segments
	for index in segments:
		var style := StyleBoxFlat.new()
		style.bg_color = (FILL_READY if ready_to_choose else FILL_COLOR) if index < filled else EMPTY_COLOR
		style.set_corner_radius_all(4)
		style.border_color = Color(1, 1, 1, 0.18) if index < filled else Color("#4a3280")
		style.set_border_width_all(1)
		draw_style_box(style, _slot_rect(index))
	var last: Rect2 = _slot_rect(segments - 1)
	var center := Vector2(last.end.x + MARK_SPACE * 0.5 + 2.0, last.get_center().y)
	var lit: bool = choice_next or ready_to_choose
	var radius: float = 9.0 if lit else 7.0
	var points := PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])
	draw_colored_polygon(points, MARK_LIT if lit else Color("#22123c"))
	var edge: Color = MARK_LIT.lightened(0.4) if lit else MARK_DIM
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), edge, 2.0, true)

func _gui_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if pressed and not hint.is_empty():
		mark_pressed.emit(hint)
