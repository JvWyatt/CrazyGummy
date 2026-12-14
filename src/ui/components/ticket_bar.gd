extends Control
## HUD de tiquetes del menú (solo Básico): cinco segmentos sobre la silueta
## cóncava del tiquete y contador central. Dorado = disponible, apagado = consumido y el
## siguiente se rellena en rosa mientras se regenera. Sin tickets aparece un pequeño «+».
## Todo el componente es un único botón. Solo presenta datos y emite `pressed`;
## SessionAccess sigue siendo la fuente de verdad.

signal pressed

const MAX_TICKETS := 5
const SHAPE := Vector2(72, 56)
const STROKE := 4.0
const SEGMENT_GAP := 3.0  # Píxeles de contorno entre segmentos.
const BODY := Color("#2a1550")
const BODY_BORDER := Color("#7a52c9")
const TRACK := Color("#4a3577")
const FILLED := Color("#ffd54a")
const REGEN := Color("#ff8fc0")
const BADGE := Color("#31a8e0")

var counter_label: Label
var _outline := PackedVector2Array([
	Vector2(36, 5), Vector2(61, 5), Vector2(67, 11), Vector2(67, 20),
	Vector2(61, 23), Vector2(59, 28), Vector2(61, 33), Vector2(67, 36),
	Vector2(67, 45), Vector2(61, 51), Vector2(11, 51), Vector2(5, 45),
	Vector2(5, 36), Vector2(11, 33), Vector2(13, 28), Vector2(11, 23),
	Vector2(5, 20), Vector2(5, 11), Vector2(11, 5), Vector2(36, 5),
])
var tickets: int = MAX_TICKETS
var unlimited: bool = false
var seconds_left: int = 0
var recovery_fraction: float = 0.0
var _pressing: bool = false
var _press_tween: Tween
var _pulse_time: float = 0.0

func _ready() -> void:
	custom_minimum_size = SHAPE
	size = SHAPE
	pivot_offset = SHAPE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	counter_label = Label.new()
	counter_label.theme_type_variation = &"Body"
	counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(counter_label)
	counter_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_process(false)
	update_state(MAX_TICKETS, false, 0)

## new_tickets: disponibles (0-5). new_unlimited: tickets infinitos de desarrollo.
## seconds: tiempo restante para el siguiente ticket.
func update_state(new_tickets: int, new_unlimited: bool, seconds: int) -> void:
	if counter_label == null:
		return
	var previous: int = tickets
	tickets = clampi(new_tickets, 0, MAX_TICKETS)
	unlimited = new_unlimited
	seconds_left = maxi(seconds, 0)
	recovery_fraction = 0.0 if (unlimited or tickets >= MAX_TICKETS) else clampf(1.0 - float(seconds_left) / 1800.0, 0.0, 1.0)
	counter_label.text = "∞" if unlimited else "%d/5" % tickets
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
	if not is_visible_in_tree(): return
	_pulse_time += delta
	queue_redraw()

func _bump() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * 1.12, 0.12)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		pressed.emit()
		accept_event()
		return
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

## Intervalo por longitud de arco: los cinco segmentos siguen TODAS las muescas.
func segment_points(start: float, finish: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var distance := 0.0
	for index: int in _outline.size() - 1:
		var a := _outline[index]
		var b := _outline[index + 1]
		var length := a.distance_to(b)
		if finish > distance and start < distance + length:
			result.append(a.lerp(b, clampf((start - distance) / length, 0.0, 1.0)))
			result.append(a.lerp(b, clampf((finish - distance) / length, 0.0, 1.0)))
		distance += length
	return result

func perimeter_length() -> float:
	var total := 0.0
	for index: int in _outline.size() - 1:
		total += _outline[index].distance_to(_outline[index + 1])
	return total

func _draw_segment(start: float, finish: float, color: Color) -> void:
	var points := segment_points(start, finish)
	if points.size() < 2: return
	draw_polyline(points, color, STROKE, true)

func _draw() -> void:
	draw_colored_polygon(_outline, BODY)
	draw_polyline(_outline, BODY_BORDER, 6.0 if has_focus() else 2.0, true)
	var each: float = perimeter_length() / MAX_TICKETS
	var gap: float = SEGMENT_GAP
	for index in MAX_TICKETS:
		var start: float = index * each + gap * 0.5
		var finish: float = start + each - gap
		_draw_segment(start, finish, TRACK)
		if unlimited or index < tickets:
			_draw_segment(start, finish, FILLED)
		elif index == tickets and recovery_fraction > 0.0:
			_draw_segment(start, lerpf(start, finish, recovery_fraction), REGEN)
	if _shows_badge():
		var pulse: float = 1.0 + 0.14 * sin(_pulse_time * 5.0)
		var badge_center: Vector2 = Vector2(SHAPE.x - 8.0, SHAPE.y - 8.0)
		var radius: float = 8.0 * pulse
		draw_circle(badge_center, radius + 2.0, BODY)
		draw_circle(badge_center, radius, BADGE)
		draw_line(badge_center + Vector2(-5, 0) * pulse, badge_center + Vector2(5, 0) * pulse, Color.WHITE, 2.6, true)
		draw_line(badge_center + Vector2(0, -5) * pulse, badge_center + Vector2(0, 5) * pulse, Color.WHITE, 2.6, true)
