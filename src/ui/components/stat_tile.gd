class_name StatTile
extends PanelContainer
## Tarjeta de una estadística: insignia de color con su icono, etiqueta pequeña y valor grande.
## Se construye por código; el color de la sección da la identidad (insignia, valor y borde).
## Solo presenta datos: el valor ya viene formateado.

const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const BADGE_SIZE: float = 62.0

var value_label: Label
var name_label: Label

## icon: textura ya resuelta (cada estadística usa la suya). accent: color de la sección.
static func create(icon: Texture2D, title: String, value: String, accent: Color) -> StatTile:
	var tile := StatTile.new()
	tile.setup(icon, title, value, accent)
	return tile

func _init() -> void:
	theme_type_variation = &"StatPanel"
	custom_minimum_size = Vector2(0, 88)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func setup(icon: Texture2D, title: String, value: String, accent: Color) -> void:
	for child in get_children():
		child.queue_free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(accent.r * 0.3, accent.g * 0.3, accent.b * 0.3, 0.9)
	badge_style.border_color = Color(accent, 0.75)
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(18)
	badge_style.set_content_margin_all(5)
	badge_style.shadow_color = Color(0, 0, 0, 0.35)
	badge_style.shadow_size = 3
	badge_style.shadow_offset = Vector2(0, 2)
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(picture)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	name_label = Label.new()
	name_label.text = title
	name_label.theme_type_variation = &"CaptionLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)
	value_label = Label.new()
	value_label.text = value
	value_label.theme_type_variation = &"ValueLabel"
	value_label.add_theme_color_override("font_color", accent.lightened(0.35))
	value_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(value_label)
	tooltip_text = title + "\n" + value
