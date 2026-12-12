class_name JokerCard
extends Control
## Comodín como carta rectangular (proporción de naipe), siempre boca arriba:
## rareza, familia, cifra grande y efecto. Solo presenta datos de CardDatabase;
## quien la usa decide qué hacer al tocarla.

signal tapped(card_data: Dictionary)

## Alto / ancho de un naipe.
const ASPECT: float = 1.45
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const FAMILY_ART := {
	"fuerza": preload("res://assets/ui/icons/cards/card_fuerza.png"),
	"aguante": preload("res://assets/ui/icons/cards/card_aguante.png"),
	"negocio": preload("res://assets/ui/icons/cards/card_negocio.png"),
	"suerte": preload("res://assets/ui/icons/cards/card_suerte.png"),
	"ritmo": preload("res://assets/ui/icons/cards/card_ritmo.png"),
}

var data: Dictionary = {}
var selected: bool = false:
	set(value):
		if value == selected:
			return
		selected = value
		_animate_selection()

var _footer: String = ""
var _press_position := Vector2.ZERO
var _pressed: bool = false
var _tween: Tween
var _lift: float = 1.0
var _w: float = 100.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

## footer: texto de la banda inferior; vacío = nombre de la familia.
func setup(card_data: Dictionary, width: float, footer: String = "") -> void:
	data = card_data
	_footer = footer
	set_width(width)
	tooltip_text = str(data.get("title", "")) + "\n" + str(data.get("desc", ""))
	accessibility_name = tooltip_text
	queue_redraw()

func set_width(width: float) -> void:
	custom_minimum_size = Vector2(width, round(width * ASPECT))
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue_redraw()

## "+5% potencia" -> ["+5%", "potencia"]; sin cifra -> ["★", texto].
static func split_effect(description: String) -> Array[String]:
	var text: String = description.strip_edges()
	if text.begins_with("+") or text.begins_with("-"):
		var space: int = text.find(" ")
		if space > 0:
			var value: String = text.substr(0, space).replace("+x", "+×")
			var rest: String = text.substr(space + 1).trim_prefix("al ").trim_prefix("de ")
			return [value, rest]
	return ["★", text]

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if event.is_pressed():
		_pressed = true
		_press_position = event.position
	elif _pressed:
		_pressed = false
		# Un arrastre para desplazar la galería no cuenta como toque.
		if event.position.distance_to(_press_position) <= 18.0:
			tapped.emit(data)

func _animate_selection() -> void:
	var target: float = 1.05 if selected else 1.0
	queue_redraw()
	if not is_inside_tree():
		_lift = target
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(value: float):
		_lift = value
		queue_redraw(), _lift, target, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _box(color: Color, radius: float, border: Color = Color.TRANSPARENT, width: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.border_color = border
	box.set_border_width_all(width)
	box.shadow_size = shadow
	box.shadow_color = Color(0.03, 0.0, 0.08, 0.55)
	box.shadow_offset = Vector2(0, 5)
	return box

func _centered(font: Font, text: String, top: float, size_px: int, color: Color, max_lines: int = 1, outline: int = 0) -> void:
	var margin: float = _w * 0.1
	var width: float = _w - margin * 2.0
	# Encoge hasta que quepa en las líneas permitidas.
	var fitted: int = size_px
	while fitted > 9:
		var block: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, fitted)
		var longest: float = 0.0
		for word: String in text.split(" "):
			longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x)
		if longest <= width and block.y <= font.get_height(fitted) * max_lines + 1.0:
			break
		fitted -= 1
	var at := Vector2(margin, top + font.get_ascent(fitted))
	if outline > 0:
		draw_multiline_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, fitted, max_lines, outline, Color("#2a1244"))
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, fitted, max_lines, color)

func _draw() -> void:
	if data.is_empty() or size.x < 20.0:
		return
	# La carta conserva su proporción de naipe aunque la celda sea de otra forma
	# (la galería la reparte en rejilla): se dibuja centrada en el hueco.
	_w = minf(size.x, size.y / ASPECT)
	var w: float = _w
	var h: float = w * ASPECT
	var origin: Vector2 = (size - Vector2(w, h)) * 0.5
	draw_set_transform(origin + Vector2(w, h) * 0.5 * (1.0 - _lift), 0.0, Vector2.ONE * _lift)
	var tint: Color = data.get("color", Color("#3f9ef0"))
	var rarity: String = str(data.get("rarity", "Común"))
	var rank: int = maxi(CardDatabase.RARITIES.find(rarity), 0)
	var family: String = CardDatabase.family_of(str(data.get("effect_type", "")))
	var info: Dictionary = CardDatabase.FAMILIES[family]
	var display: Font = get_theme_font("font", "Title")
	var body: Font = get_theme_font("font", "Body")

	# Marco de rareza y cara interior: esquinas contenidas, silueta de carta.
	draw_style_box(_box(tint.darkened(0.12), w * 0.075, tint.lightened(0.4), 2, 6 + rank * 2), Rect2(Vector2.ZERO, Vector2(w, h)))
	var inset: float = w * 0.05
	draw_style_box(_box(Color("#22123c"), w * 0.045), Rect2(Vector2(inset, inset), Vector2(w, h) - Vector2(inset, inset) * 2.0))
	draw_style_box(_box(Color(tint, 0.16), w * 0.03, Color(tint, 0.55), 1), Rect2(Vector2(inset * 1.7, inset * 1.7), Vector2(w - inset * 3.4, h * 0.3)))

	_centered(display, rarity.to_upper(), h * 0.055, int(w * 0.095), tint.lightened(0.45))
	var center := Vector2(w * 0.5, h * 0.215)
	var radius: float = w * 0.153
	draw_circle(center, radius, Color(tint, 0.3))
	draw_arc(center, radius, 0.0, TAU, 48, tint.lightened(0.3), 2.0, true)
	var art: Texture2D = FAMILY_ART.get(family, ICONS.texture(str(info.get("icon", "power"))))
	draw_texture_rect(art, Rect2(center - Vector2.ONE * radius * 0.74, Vector2.ONE * radius * 1.48), false)

	var effect: Array[String] = split_effect(str(data.get("desc", "")))
	_centered(display, str(data.get("title", "")), h * 0.36, int(w * 0.115), Color.WHITE, 2)
	_centered(display, effect[0], h * 0.545, int(w * 0.23), Color("#ffd54a"), 1, int(w * 0.04))
	_centered(body, effect[1], h * 0.70, int(w * 0.088), Color("#d9c9f2"), 2)

	var band := Rect2(inset * 1.7, h - inset * 1.7 - h * 0.085, w - inset * 3.4, h * 0.085)
	draw_style_box(_box(Color(info["color"], 0.28), w * 0.03), band)
	_centered(display, _footer if not _footer.is_empty() else str(info["name"]), band.position.y + band.size.y * 0.08, int(w * 0.085), (info["color"] as Color).lightened(0.55))
	# Pips de rareza en las esquinas, como en una baraja.
	for pip in rank + 1:
		draw_circle(Vector2(inset * 2.4, inset * 2.5 + pip * w * 0.06), w * 0.017, tint.lightened(0.45))
		draw_circle(Vector2(w - inset * 2.4, inset * 2.5 + pip * w * 0.06), w * 0.017, tint.lightened(0.45))

	if selected:
		draw_style_box(_box(Color.TRANSPARENT, w * 0.085, Color.WHITE, 4), Rect2(Vector2(-3, -3), Vector2(w, h) + Vector2(6, 6)))
