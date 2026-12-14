class_name JokerCard
extends Control
## Comodín como carta rectangular (proporción de naipe), siempre boca arriba:
## rareza, familia, cifra grande y efecto. Solo presenta datos de CardDatabase;
## quien la usa decide qué hacer al tocarla.

signal tapped(card_data: Dictionary)

## Alto / ancho de un naipe.
const ASPECT: float = 1.45
## Marca de «efecto sin cifra»: split_effect no devuelve un glifo, la tarjeta dibuja una estrella.
const STAR_TOKEN: String = "*"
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

## "+5% potencia" -> ["+5%", "potencia"]; sin cifra -> [STAR_TOKEN, texto] (la tarjeta dibuja el icono de estrella).
static func split_effect(description: String) -> Array[String]:
	var text: String = description.strip_edges()
	if text.begins_with("+") or text.begins_with("-"):
		var space: int = text.find(" ")
		if space > 0:
			var value: String = text.substr(0, space).replace("+x", "+×")
			var rest: String = text.substr(space + 1).trim_prefix("al ").trim_prefix("de ")
			return [value, rest]
	return [STAR_TOKEN, text]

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

## Dibuja `text` centrado dentro de `rect`, reduciendo la fuente hasta que quepa en ancho (sin
## partir palabras) y en alto (hasta max_lines líneas). El bloque queda centrado en vertical.
func _fit_text(font: Font, text: String, rect: Rect2, base_px: int, min_px: int, color: Color, max_lines: int = 1, outline: int = 0) -> void:
	var fitted: int = base_px
	while fitted > min_px:
		var longest: float = 0.0
		for word: String in text.split(" "):
			longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x)
		var block: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted, max_lines)
		if longest <= rect.size.x and block.y <= rect.size.y + 0.5:
			break
		fitted -= 1
	var used: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted, max_lines)
	var at := Vector2(rect.position.x, rect.position.y + (rect.size.y - used.y) * 0.5 + font.get_ascent(fitted))
	if outline > 0:
		draw_multiline_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted, max_lines, outline, Color("#2a1244"))
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted, max_lines, color)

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

	# Cada elemento tiene su propia franja vertical (en unidades de ancho), sin que ninguna invada a otra:
	#   rareza · medallón · nombre · efecto · descripción · progreso.
	var margin_x: float = w * 0.1
	var text_width: float = w - margin_x * 2.0
	var band := func(top: float, height: float, left: float = 0.0, right: float = 0.0) -> Rect2:
		return Rect2(Vector2(margin_x + left * w, top * w), Vector2(text_width - (left + right) * w, height * w))

	# 1) Rareza: una píldora propia, con los puntos de rareza a los lados (sin tocar el texto).
	var rarity_rect: Rect2 = band.call(0.085, 0.11, 0.1, 0.1)
	draw_style_box(_box(Color(tint, 0.3), rarity_rect.size.y * 0.5, Color(tint, 0.75), 1), rarity_rect)
	_fit_text(display, rarity.to_upper(), rarity_rect.grow_individual(-w * 0.03, 0, -w * 0.03, 0), int(w * 0.088), int(w * 0.055), tint.lightened(0.5))
	for pip in rank + 1:
		var pip_y: float = (0.098 + float(pip) * 0.05) * w
		draw_circle(Vector2(inset * 2.1, pip_y), w * 0.017, tint.lightened(0.45))
		draw_circle(Vector2(w - inset * 2.1, pip_y), w * 0.017, tint.lightened(0.45))

	# 2) Medallón del icono, centrado y con aire alrededor.
	var center := Vector2(w * 0.5, w * 0.38)
	var radius: float = w * 0.13
	draw_circle(center, radius * 1.12, Color(tint, 0.14))
	draw_circle(center, radius, Color(tint, 0.3))
	draw_arc(center, radius, 0.0, TAU, 48, tint.lightened(0.3), 2.0, true)
	var art: Texture2D = FAMILY_ART.get(family, ICONS.texture(str(info.get("icon", "power"))))
	draw_texture_rect(art, Rect2(center - Vector2.ONE * radius * 0.78, Vector2.ONE * radius * 1.56), false)

	# 3) Nombre (hasta dos líneas), 4) efecto destacado y 5) descripción (hasta tres líneas).
	var effect: Array[String] = split_effect(str(data.get("desc", "")))
	_fit_text(display, str(data.get("title", "")), band.call(0.535, 0.165), int(w * 0.11), int(w * 0.062), Color.WHITE, 2)
	var effect_band: Rect2 = band.call(0.715, 0.185)
	if effect[0] == STAR_TOKEN:
		# Efecto sin cifra: icono real de estrella (un glifo ★ sale relleno o hueco según la fuente).
		var star_side: float = effect_band.size.y * 0.78
		draw_texture_rect(ICONS.texture("prestige"), Rect2(effect_band.get_center() - Vector2.ONE * star_side * 0.5, Vector2.ONE * star_side), false)
	else:
		_fit_text(display, effect[0], effect_band, int(w * 0.2), int(w * 0.1), Color("#ffd54a"), 1, int(w * 0.035))
	_fit_text(body, effect[1], band.call(0.915, 0.285), int(w * 0.088), int(w * 0.058), Color("#d9c9f2"), 3)

	# 6) Progreso / familia: banda inferior propia.
	var footer := Rect2(Vector2(inset * 1.7, h - inset * 1.7 - w * 0.115), Vector2(w - inset * 3.4, w * 0.115))
	draw_style_box(_box(Color(info["color"], 0.28), w * 0.03), footer)
	_fit_text(display, _footer if not _footer.is_empty() else str(info["name"]), footer.grow(-w * 0.015), int(w * 0.085), int(w * 0.055), (info["color"] as Color).lightened(0.55))

	if selected:
		draw_style_box(_box(Color.TRANSPARENT, w * 0.085, Color.WHITE, 4), Rect2(Vector2(-3, -3), Vector2(w, h) + Vector2(6, 6)))
