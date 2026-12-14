extends Control
## HUD de tickets del menú (solo modo Básico): UNA pieza con forma de ticket. Los cinco segmentos
## recorren el perímetro del ticket (siguiendo sus esquinas y las muescas laterales); el número de
## tickets disponibles va en el centro. Segmento dorado = ticket disponible, apagado = consumido y el
## siguiente se rellena en rosa mientras se regenera. Sin tickets aparece un pequeño «+».
## Todo el componente es un único botón. Solo presenta datos y emite `pressed`;
## SessionAccess sigue siendo la fuente de verdad.

signal pressed

const MAX_TICKETS := 5
const SHAPE := Vector2(92, 62)
const CORNER := 12.0
const NOTCH := 8.0
const STROKE := 6.0
const SEGMENT_GAP := 7.0
const ARC_STEPS := 8
const BODY := Color("#2a1550")
const BODY_BORDER := Color("#7a52c9")
const TRACK := Color("#4a3577")
const FILLED := Color("#ffd54a")
const REGEN := Color("#ff8fc0")
const BADGE := Color("#31a8e0")

var count_label: Label
var tickets: int = MAX_TICKETS
var unlimited: bool = false
var seconds_left: int = 0
var recovery_fraction: float = 0.0
var _outline: PackedVector2Array = PackedVector2Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()  # longitud acumulada hasta cada punto
var _perimeter: float = 0.0
var _pressing: bool = false
var _press_tween: Tween
var _pulse_time: float = 0.0

func _ready() -> void:
	custom_minimum_size = SHAPE
	size = SHAPE
	pivot_offset = SHAPE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build_outline()
	count_label = Label.new()
	count_label.theme_type_variation = &"HudValue"
	count_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(count_label)
	set_process(false)
	update_state(MAX_TICKETS, false, 0)

## new_tickets: disponibles (0-5). new_unlimited: tickets infinitos de desarrollo.
## seconds: tiempo restante para el siguiente ticket.
func update_state(new_tickets: int, new_unlimited: bool, seconds: int) -> void:
	if count_label == null:
		return
	var previous: int = tickets
	tickets = clampi(new_tickets, 0, MAX_TICKETS)
	unlimited = new_unlimited
	seconds_left = maxi(seconds, 0)
	recovery_fraction = 0.0 if (unlimited or tickets >= MAX_TICKETS) else clampf(1.0 - float(seconds_left) / 1800.0, 0.0, 1.0)
	count_label.text = "∞" if unlimited else str(tickets)
	count_label.self_modulate = Color.WHITE if (unlimited or tickets > 0) else REGEN
	tooltip_text = "Tickets ilimitados" if unlimited else "Tickets: %d de %d" % [tickets, MAX_TICKETS]
	# El «+» se destaca con un latido suave mientras no queden tickets.
	set_process(_shows_badge())
	if previous != tickets and is_inside_tree() and is_visible_in_tree():
		_bump()
	queue_redraw()

func time_text() -> String:
	return "%02d:%02d" % [seconds_left / 60, seconds_left % 60]

func _shows_badge() -> bool:
	return not unlimited and tickets <= 0

func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()

func _bump() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * 1.12, 0.12)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_pressing = true
		_animate_scale(0.94, 0.06)
	elif _pressing:
		_pressing = false
		_animate_scale(1.0, 0.12)
		if Rect2(Vector2.ZERO, size).has_point(button.position):
			pressed.emit()
	accept_event()

func _animate_scale(target: float, seconds: float) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_press_tween.tween_property(self, "scale", Vector2.ONE * target, seconds)

# --- Silueta del ticket -------------------------------------------------------------------------
# Recorrido horario desde el centro del borde superior: esquinas redondeadas y una muesca
# semicircular en el centro de cada lado (la silueta característica del icono de ticket).
func _build_outline() -> void:
	var inset: float = STROKE * 0.5
	var w: float = SHAPE.x - STROKE
	var h: float = SHAPE.y - STROKE
	var pts := PackedVector2Array()
	pts.append(Vector2(w * 0.5, 0.0))
	_arc_points(pts, Vector2(w - CORNER, CORNER), CORNER, -90.0, 0.0)
	_arc_points(pts, Vector2(w, h * 0.5), NOTCH, -90.0, -270.0)
	_arc_points(pts, Vector2(w - CORNER, h - CORNER), CORNER, 0.0, 90.0)
	_arc_points(pts, Vector2(CORNER, h - CORNER), CORNER, 90.0, 180.0)
	_arc_points(pts, Vector2(0.0, h * 0.5), NOTCH, 90.0, -90.0)
	_arc_points(pts, Vector2(CORNER, CORNER), CORNER, 180.0, 270.0)
	pts.append(Vector2(w * 0.5, 0.0))
	_outline = PackedVector2Array()
	for point: Vector2 in pts:
		_outline.append(point + Vector2(inset, inset))
	_lengths = PackedFloat32Array()
	_lengths.append(0.0)
	for index in range(1, _outline.size()):
		_lengths.append(_lengths[index - 1] + _outline[index].distance_to(_outline[index - 1]))
	_perimeter = _lengths[_lengths.size() - 1]

func _arc_points(into: PackedVector2Array, center: Vector2, radius: float, from_degrees: float, to_degrees: float) -> void:
	for step in range(ARC_STEPS + 1):
		var angle: float = deg_to_rad(lerpf(from_degrees, to_degrees, float(step) / ARC_STEPS))
		into.append(center + Vector2(cos(angle), sin(angle)) * radius)

## Punto del contorno a `distance` píxeles del inicio (con interpolación entre vértices).
func _point_at(distance: float) -> Vector2:
	var target: float = clampf(distance, 0.0, _perimeter)
	for index in range(1, _lengths.size()):
		if _lengths[index] >= target:
			var span: float = _lengths[index] - _lengths[index - 1]
			var t: float = 0.0 if span <= 0.0 else (target - _lengths[index - 1]) / span
			return _outline[index - 1].lerp(_outline[index], t)
	return _outline[_outline.size() - 1]

## Tramo del contorno entre dos distancias, como polilínea.
func _segment_points(from_distance: float, to_distance: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.append(_point_at(from_distance))
	for index in range(1, _lengths.size()):
		if _lengths[index] > from_distance and _lengths[index] < to_distance:
			result.append(_outline[index])
	result.append(_point_at(to_distance))
	return result

func _draw_stroke(points: PackedVector2Array, color: Color) -> void:
	if points.size() < 2:
		return
	draw_polyline(points, color, STROKE, true)
	draw_circle(points[0], STROKE * 0.5, color)
	draw_circle(points[points.size() - 1], STROKE * 0.5, color)

func _draw() -> void:
	if _outline.size() < 3:
		return
	draw_colored_polygon(_outline, BODY)
	var each: float = _perimeter / MAX_TICKETS
	for index in MAX_TICKETS:
		var start: float = index * each + SEGMENT_GAP * 0.5
		var finish: float = (index + 1) * each - SEGMENT_GAP * 0.5
		_draw_stroke(_segment_points(start, finish), TRACK)
		if unlimited or index < tickets:
			_draw_stroke(_segment_points(start, finish), FILLED)
		elif index == tickets and recovery_fraction > 0.0:
			_draw_stroke(_segment_points(start, start + (finish - start) * recovery_fraction), REGEN)
	if _shows_badge():
		var pulse: float = 1.0 + 0.14 * sin(_pulse_time * 5.0)
		var badge_center: Vector2 = Vector2(SHAPE.x - 8.0, SHAPE.y - 6.0)
		var radius: float = 11.0 * pulse
		draw_circle(badge_center, radius + 2.0, BODY)
		draw_circle(badge_center, radius, BADGE)
		draw_line(badge_center + Vector2(-5, 0) * pulse, badge_center + Vector2(5, 0) * pulse, Color.WHITE, 2.6, true)
		draw_line(badge_center + Vector2(0, -5) * pulse, badge_center + Vector2(0, 5) * pulse, Color.WHITE, 2.6, true)
