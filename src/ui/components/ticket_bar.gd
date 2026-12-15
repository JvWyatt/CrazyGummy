extends Control
## HUD circular de tiquetes del menú (solo Básico): cinco segmentos en un anillo y el icono de
## tiquete centrado. Dorado = disponible, apagado = consumido y el siguiente se rellena en rosa
## mientras se regenera. Sin tiquetes aparece un pequeño «+». Todo el componente es un único
## botón. Solo presenta datos y emite `pressed`; SessionAccess sigue siendo la fuente de verdad.

signal pressed

const MAX_TICKETS := 5
const SHAPE := Vector2(56, 56)
const RING_RADIUS := 25.0
const STROKE := 4.0
const SEGMENT_GAP_DEGREES := 12.0
const BODY := Color("#2a1550")
const BODY_BORDER := Color("#7a52c9")
const TRACK := Color("#4a3577")
const FILLED := Color("#ffd54a")
const REGEN := Color("#ff8fc0")
const BADGE := Color("#31a8e0")
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")

var icon: TextureRect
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
	icon = TextureRect.new()
	icon.texture = ICONS.texture("ticket")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = -14.0
	icon.offset_top = -14.0
	icon.offset_right = 14.0
	icon.offset_bottom = 14.0
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_process(false)
	update_state(MAX_TICKETS, false, 0)

## new_tickets: disponibles (0-5). new_unlimited: tickets infinitos de desarrollo.
## seconds: tiempo restante para el siguiente ticket.
func update_state(new_tickets: int, new_unlimited: bool, seconds: int) -> void:
	if icon == null:
		return
	var previous: int = tickets
	tickets = clampi(new_tickets, 0, MAX_TICKETS)
	unlimited = new_unlimited
	seconds_left = maxi(seconds, 0)
	recovery_fraction = 0.0 if (unlimited or tickets >= MAX_TICKETS) else clampf(1.0 - float(seconds_left) / 1800.0, 0.0, 1.0)
	icon.self_modulate = Color.WHITE if (unlimited or tickets > 0) else Color(0.55, 0.45, 0.7, 0.75)
	# Sin tooltip emergente: es un botón de interfaz. El estado queda para lectores de pantalla.
	accessibility_name = "Tickets ilimitados" if unlimited else "Tickets: %d de %d" % [tickets, MAX_TICKETS]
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
	if not is_visible_in_tree():
		return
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

## Intervalo angular del segmento `index`, con la separación ya aplicada.
func segment_angles(index: int) -> Vector2:
	var each: float = TAU / MAX_TICKETS
	var gap: float = deg_to_rad(SEGMENT_GAP_DEGREES)
	var start: float = -PI * 0.5 + index * each + gap * 0.5
	return Vector2(start, start + each - gap)

func _draw_segment(center: Vector2, start: float, finish: float, color: Color) -> void:
	draw_arc(center, RING_RADIUS, start, finish, 24, color, STROKE, true)
	draw_circle(center + Vector2(cos(start), sin(start)) * RING_RADIUS, STROKE * 0.5, color)
	draw_circle(center + Vector2(cos(finish), sin(finish)) * RING_RADIUS, STROKE * 0.5, color)

func _draw() -> void:
	var center: Vector2 = SHAPE * 0.5
	draw_circle(center, SHAPE.x * 0.5, BODY_BORDER)
	draw_circle(center, SHAPE.x * 0.5 - 2.0, BODY)
	if has_focus():
		draw_arc(center, SHAPE.x * 0.5 - 1.0, 0.0, TAU, 48, BODY_BORDER, 4.0, true)
	for index in MAX_TICKETS:
		var span: Vector2 = segment_angles(index)
		_draw_segment(center, span.x, span.y, TRACK)
		if unlimited or index < tickets:
			_draw_segment(center, span.x, span.y, FILLED)
		elif index == tickets and recovery_fraction > 0.0:
			_draw_segment(center, span.x, lerpf(span.x, span.y, recovery_fraction), REGEN)
	if _shows_badge():
		var pulse: float = 1.0 + 0.14 * sin(_pulse_time * 5.0)
		var badge_center: Vector2 = Vector2(SHAPE.x - 8.0, SHAPE.y - 8.0)
		var radius: float = 8.0 * pulse
		draw_circle(badge_center, radius + 2.0, BODY)
		draw_circle(badge_center, radius, BADGE)
		draw_line(badge_center + Vector2(-5, 0) * pulse, badge_center + Vector2(5, 0) * pulse, Color.WHITE, 2.6, true)
		draw_line(badge_center + Vector2(0, -5) * pulse, badge_center + Vector2(0, 5) * pulse, Color.WHITE, 2.6, true)
