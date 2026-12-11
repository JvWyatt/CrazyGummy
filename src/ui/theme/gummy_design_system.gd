@tool
extends RefCounted
## Acabados globales, regenerados por TypographyTheme también en el editor.
## Las medidas de contenido conservan el contrato de los Containers existentes.

const BG := Color("#141323")
const PANEL := Color("#211f36")
const ROW := Color("#2d2945")
const BORDER := Color("#655c83")
const AQUA := Color("#7ce8d5")
const CORAL := Color("#ff8fa3")
const GOLD := Color(1.0, 0.835, 0.29)
const TEXT := Color("#f8f2ff")
const DIM := Color("#c1b6d2")
const SUCCESS := Color("#91e8b8")
const DANGER := Color("#ff788d")
const SLIDER_THUMB_PATH := "res://assets/ui/icons/slider_thumb.svg"
const SURFACE_SOURCE := "res://assets/ui/surfaces/source/"
const PANEL_ASSETS := {
	"red_close_button": "res://assets/ui/buttons/close.png",
	"navy_panel": "res://assets/ui/panels/navy_panel.png",
	"small_dark_panel": "res://assets/ui/panels/small_dark_panel.png",
	"large_nav_panel": "res://assets/ui/panels/large_nav_panel.png",
}

static func library_box(asset: String, cuts: Vector2, padding: Vector2, tint: Color = Color.WHITE) -> StyleBox:
	var path: String = str(PANEL_ASSETS.get(asset, SURFACE_SOURCE + asset + ".png"))
	return _texture_box(path, cuts, padding, tint)

static func _texture_box(path: String, cuts: Vector2, padding: Vector2, tint: Color) -> StyleBox:
	# Cortes independientes del padding: el marco no aumenta el área de contenido.
	if not ResourceLoader.exists(path):
		return panel(PANEL, BORDER, 22, padding)
	var box := StyleBoxTexture.new()
	box.texture = load(path) as Texture2D
	box.texture_margin_left = cuts.x
	box.texture_margin_right = cuts.x
	box.texture_margin_top = cuts.y
	box.texture_margin_bottom = cuts.y
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	box.modulate_color = tint
	return box

static func library_button(asset: String, tint: Color = Color.WHITE) -> StyleBox:
	# Fuentes normalizadas a 48 px: los cortes caben en todas las acciones táctiles.
	return surface_box(asset, Vector2(22, 18), Vector2(24, 10), tint)

static func surface_box(asset: String, cuts: Vector2, padding: Vector2, tint: Color) -> StyleBox:
	var path := "res://assets/ui/surfaces/" + asset + ".png"
	if ResourceLoader.exists(path):
		return _texture_box(path, cuts, padding, tint)
	return library_box(asset, cuts, padding, tint)

static func panel(bg: Color, border: Color, radius: int, padding: Vector2, shadow: int = 5) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	box.shadow_color = Color(0.035, 0.02, 0.08, 0.55)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 4)
	return box

static func _buttons(theme: Theme, type_name: String, asset: String, normal: Color, text: Color) -> void:
	if type_name != "Button":
		theme.set_type_variation(type_name, "Button")
	theme.set_stylebox("normal", type_name, library_button(asset, normal))
	theme.set_stylebox("hover", type_name, library_button(asset, normal.lightened(0.12)))
	theme.set_stylebox("pressed", type_name, library_button(asset, normal.darkened(0.18)))
	theme.set_stylebox("hover_pressed", type_name, library_button(asset, normal.darkened(0.18)))
	theme.set_stylebox("disabled", type_name, library_button("gray_button_bar", Color("#575265")))
	var focus := panel(Color.TRANSPARENT, AQUA, 24, Vector2(24, 10), 0)
	focus.draw_center = false
	theme.set_stylebox("focus", type_name, focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, type_name, text)
	theme.set_color("font_disabled_color", type_name, DIM)

static func _variation(theme: Theme, type_name: String, box: StyleBox) -> void:
	theme.set_type_variation(type_name, "PanelContainer")
	theme.set_stylebox("panel", type_name, box)

static func apply(theme: Theme) -> void:
	var palette := {"bg": BG, "panel": PANEL, "row": ROW, "border": BORDER, "accent": GOLD, "action": AQUA, "premium": GOLD, "text": TEXT, "text_dim": DIM, "success": SUCCESS, "danger": DANGER, "warning": CORAL, "disabled": Color("#454057")}
	for key in palette:
		theme.set_color("color_" + key, "Palette", palette[key])
	theme.set_color("color_scrim", "Palette", Color(0.04, 0.025, 0.075, 0.76))
	_buttons(theme, "Button", "lavender_button_bar", Color("#62547d"), TEXT)
	_buttons(theme, "PrimaryButton", "cyan_round_panel", Color("#b5eee9"), Color("#102f42"))
	_buttons(theme, "DangerButton", "red_button_bar", Color("#a45b79"), TEXT)
	_buttons(theme, "PremiumButton", "yellow_button_bar", Color.WHITE, Color("#3b2919"))
	theme.set_type_variation("CloseButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var close := library_box("red_close_button", Vector2.ZERO, Vector2(4, 4))
		if close is StyleBoxTexture:
			close.modulate_color = Color("#bbbbcc") if state in ["pressed", "hover_pressed"] else Color.WHITE
		theme.set_stylebox(state, "CloseButton", close)
	theme.set_stylebox("focus", "CloseButton", panel(Color.TRANSPARENT, AQUA, 16, Vector2(4, 4), 0))
	theme.set_color("font_color", "BonusValue", Color("#3b2919"))
	theme.set_color("font_color", "PremiumTitle", GOLD)
	theme.set_stylebox("panel", "PanelContainer", library_box("navy_panel", Vector2(32, 32), Vector2(18, 14)))
	_variation(theme, "ModalPanel", library_box("navy_panel", Vector2(32, 32), Vector2(24, 24)))
	_variation(theme, "Card", panel(ROW, BORDER, 20, Vector2(18, 16)))
	_variation(theme, "CompactCard", panel(ROW, BORDER, 16, Vector2(10, 6), 4))
	_variation(theme, "IllustratedCard", panel(Color("#1b3152"), BORDER, 16, Vector2(10, 6), 4))
	_variation(theme, "StatPanel", library_box("small_dark_panel", Vector2(28, 28), Vector2(18, 16)))
	_variation(theme, "PremiumPanel", panel(Color("#32283d"), GOLD.darkened(0.25), 24, Vector2(18, 16)))
	_variation(theme, "ToastPanel", panel(Color("#30263e"), GOLD, 22, Vector2(18, 14), 10))
	_variation(theme, "TooltipPanel", panel(BG, AQUA.darkened(0.3), 14, Vector2(12, 8), 6))
	_variation(theme, "SummaryPanel", library_box("large_nav_panel", Vector2(24, 24), Vector2(16, 12)))
	var track := panel(BG, BORDER, 12, Vector2.ZERO, 0)
	for bar_type in ["ProgressBar", "MoneyBar", "BonusBar", "EnergyBar", "TimeBar", "StreakBar", "HardnessBar"]:
		if bar_type != "ProgressBar":
			theme.set_type_variation(bar_type, "ProgressBar")
		theme.set_stylebox("background", bar_type, track)
		var color: Color = {"MoneyBar": Color("#47877e"), "BonusBar": Color.WHITE, "EnergyBar": Color("#38746c"), "TimeBar": Color("#845267"), "StreakBar": CORAL, "HardnessBar": AQUA}.get(bar_type, SUCCESS)
		var fill := panel(color, color.lightened(0.2), 10, Vector2.ZERO, 0)
		fill.set_border_width_all(1)
		theme.set_stylebox("fill", bar_type, fill)
		# Superficies vacías y rellenas separadas: sigue dibujando el valor real.
		# Dureza y logros son delgados; conservan su acabado simple y legible.
		if bar_type in ["MoneyBar", "EnergyBar", "TimeBar", "BonusBar"]:
			theme.set_stylebox("background", bar_type, surface_box("dark_oval_panel", Vector2(18, 14), Vector2.ZERO, Color.WHITE))
			var asset: String = {"MoneyBar": "cyan_round_panel", "EnergyBar": "cyan_round_panel", "TimeBar": "lavender_button_bar", "BonusBar": "yellow_button_bar"}[bar_type]
			var tint := Color("#386372") if bar_type != "BonusBar" else Color.WHITE
			theme.set_stylebox("fill", bar_type, surface_box(asset, Vector2(18, 14), Vector2.ZERO, tint))
	var tab_panel := panel(BG, BORDER.darkened(0.25), 18, Vector2(8, 12), 0)
	theme.set_stylebox("panel", "TabContainer", tab_panel)
	for tab_type in ["TabContainer", "TabBar"]:
		for state in ["tab_selected", "tab_unselected", "tab_hovered", "tab_focused", "tab_disabled"]:
			var selected: bool = state == "tab_selected"
			var box := panel(Color("#345651") if selected else PANEL, AQUA if selected else BORDER, 14, Vector2(18, 14), 0)
			theme.set_stylebox(state, tab_type, box)
		theme.set_color("font_selected_color", tab_type, TEXT)
		theme.set_color("font_unselected_color", tab_type, DIM)
		theme.set_color("font_hovered_color", tab_type, TEXT)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", panel(AQUA.darkened(0.3), Color.TRANSPARENT, 5, Vector2(4, 2), 0))
	theme.set_stylebox("scroll", "VScrollBar", panel(BG, Color.TRANSPARENT, 5, Vector2(4, 2), 0))
	theme.set_stylebox("slider", "HSlider", panel(BG, BORDER, 6, Vector2(0, 3), 0))
	for state in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(state, "HSlider", panel(AQUA, Color.TRANSPARENT, 6, Vector2(0, 3), 0))
	if ResourceLoader.exists(SLIDER_THUMB_PATH):
		for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
			theme.set_icon(state, "HSlider", load(SLIDER_THUMB_PATH) as Texture2D)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var row := panel(ROW if state == "normal" else ROW.lightened(0.08), BORDER, 18, Vector2(18, 8), 0)
		theme.set_stylebox(state, "CheckButton", row)
	theme.set_stylebox("focus", "CheckButton", panel(Color.TRANSPARENT, AQUA, 18, Vector2(18, 8), 0))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "CheckButton", TEXT)
	var separator := StyleBoxLine.new()
	separator.color = BORDER
	separator.thickness = 2
	theme.set_stylebox("separator", "HSeparator", separator)
	theme.set_constant("hover_scale_percent", "Motion", 101)
