extends Control
## HUD circular de tickets del menú (solo modo Básico): icono de ticket en el centro y un anillo de
## cinco segmentos (sin cifra: el anillo ya lo dice). Cada segmento lleno es un ticket disponible; el siguiente se rellena en rosa mientras
## se regenera. Sin tickets aparece un pequeño «+» que invita a recuperarlos con un anuncio.
## Solo presenta datos y emite `pressed`; SessionAccess sigue siendo la fuente de verdad.

signal pressed

const MAX_TICKETS := 5
const SIZE := 68.0
const RING_RADIUS := 27.0
const RING_WIDTH := 6.0
const SEGMENT_GAP_DEGREES := 12.0
const DISC := Color("#241044")
const DISC_BORDER := Color("#7a52c9")
const TRACK := Color("#3f2d69")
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
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)
	pivot_offset = Vector2(SIZE, SIZE) * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icon = TextureRect.new()
	icon.texture = ICONS.texture("ticket")
	# Centrado, de 34 px, dentro del anillo (los márgenes fijan el tamaño sin depender de la textura).
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin: float = (SIZE - 34.0) * 0.5
	icon.offset_left = margin
	icon.offset_top = margin
	icon.offset_right = -margin
	icon.offset_bottom = -margin
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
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
	# Sin tickets el icono se apaga; el «+» y el anillo vacío piden recuperarlos.
	icon.self_modulate = Color.WHITE if (unlimited or tickets > 0) else Color(0.55, 0.45, 0.7, 0.75)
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
	tween.tween_property(self, "scale", Vector2.ONE * 1.14, 0.12)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_pressing = true
		_animate_scale(0.92, 0.06)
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

func _draw() -> void:
	var center := Vector2(SIZE, SIZE) * 0.5
	draw_circle(center, SIZE * 0.5, DISC_BORDER)
	draw_circle(center, SIZE * 0.5 - 3.0, DISC)
	var segment_span: float = 360.0 / MAX_TICKETS - SEGMENT_GAP_DEGREES
	for index in MAX_TICKETS:
		var start: float = -90.0 + SEGMENT_GAP_DEGREES * 0.5 + index * 360.0 / MAX_TICKETS
		_arc(center, start, start + segment_span, TRACK)
		if unlimited or index < tickets:
			_arc(center, start, start + segment_span, FILLED)
		elif index == tickets and recovery_fraction > 0.0:
			_arc(center, start, start + segment_span * recovery_fraction, REGEN)
	if _shows_badge():
		var pulse: float = 1.0 + 0.14 * sin(_pulse_time * 5.0)
		var badge_center: Vector2 = center + Vector2(24, 24)
		var radius: float = 11.0 * pulse
		draw_circle(badge_center, radius + 2.0, DISC)
		draw_circle(badge_center, radius, BADGE)
		draw_line(badge_center + Vector2(-5, 0) * pulse, badge_center + Vector2(5, 0) * pulse, Color.WHITE, 2.6, true)
		draw_line(badge_center + Vector2(0, -5) * pulse, badge_center + Vector2(0, 5) * pulse, Color.WHITE, 2.6, true)

func _arc(center: Vector2, from_degrees: float, to_degrees: float, color: Color) -> void:
	draw_arc(center, RING_RADIUS, deg_to_rad(from_degrees), deg_to_rad(to_degrees), 20, color, RING_WIDTH, true)
