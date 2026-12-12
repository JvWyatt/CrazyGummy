@tool
extends RefCounted
## Acabados globales (kit "caramelo": todo dibujado por código), regenerados por TypographyTheme también en el editor.
## Las medidas de contenido conservan el contrato de los Containers existentes.

const BG := Color("#170d2b")
const PANEL := Color("#231440")
const ROW := Color("#2e1c52")
const BORDER := Color("#7a58b0")
const AQUA := Color("#7ce8d5")
const CORAL := Color("#ff8fa3")
const GOLD := Color(1.0, 0.835, 0.29)
const TEXT := Color("#f8f2ff")
const DIM := Color("#c1b6d2")
const SUCCESS := Color("#91e8b8")
const DANGER := Color("#ff788d")
const SLIDER_THUMB_PATH := "res://assets/ui/icons/slider_thumb.svg"
const CandyBox: Script = preload("res://src/ui/theme/candy_style_box.gd")
const PINK := Color("#ff5c9a")
const VIOLET := Color("#7f4fc9")
const BLUE := Color("#2fa8e0")
const RED := Color("#e2486b")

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
	box.shadow_color = Color(0.035, 0.0, 0.09, 0.5)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 4)
	return box

## Panel con relieve inferior, el mismo lenguaje que los botones.
static func raised(bg: Color, border: Color, radius: int, padding: Vector2, shadow: int = 6) -> StyleBoxFlat:
	var box := panel(bg, border, radius, padding, shadow)
	box.set_border_width_all(3)
	box.border_width_bottom = 8
	box.content_margin_bottom = padding.y + 5.0
	return box

static func candy(color: Color, radius: int = 22, padding: Vector2 = Vector2(20, 8), lip: float = 7.0, sink: float = 0.0, gloss: float = 0.2, shadow: int = 6) -> StyleBox:
	var box: StyleBox = CandyBox.new()
	box.set("face", color)
	box.set("lip", color.darkened(0.45))
	box.set("edge", color.lightened(0.22))
	box.set("radius", radius)
	box.set("lip_height", lip)
	box.set("sink", sink)
	box.set("gloss", gloss)
	box.set("shadow", shadow)
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = maxf(0.0, padding.y - lip * 0.5 + sink)
	box.content_margin_bottom = padding.y + lip * 0.5 - sink
	return box

static func _buttons(theme: Theme, type_name: String, color: Color, text: Color) -> void:
	if type_name != "Button":
		theme.set_type_variation(type_name, "Button")
	theme.set_stylebox("normal", type_name, candy(color))
	theme.set_stylebox("hover", type_name, candy(color.lightened(0.08)))
	theme.set_stylebox("pressed", type_name, candy(color.darkened(0.08), 22, Vector2(20, 8), 7.0, 5.0, 0.12, 2))
	theme.set_stylebox("hover_pressed", type_name, candy(color.darkened(0.08), 22, Vector2(20, 8), 7.0, 5.0, 0.12, 2))
	theme.set_stylebox("disabled", type_name, candy(Color("#4a3d66"), 22, Vector2(20, 8), 7.0, 3.0, 0.07, 2))
	var focus := panel(Color.TRANSPARENT, Color.WHITE, 24, Vector2(20, 8), 0)
	focus.draw_center = false
	theme.set_stylebox("focus", type_name, focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, type_name, text)
	theme.set_color("font_disabled_color", type_name, Color("#b3a5cf"))

static func _variation(theme: Theme, type_name: String, box: StyleBox) -> void:
	theme.set_type_variation(type_name, "PanelContainer")
	theme.set_stylebox("panel", type_name, box)

static func apply(theme: Theme) -> void:
	var palette := {"bg": BG, "panel": PANEL, "row": ROW, "border": BORDER, "accent": GOLD, "action": AQUA, "premium": GOLD, "text": TEXT, "text_dim": DIM, "success": SUCCESS, "danger": DANGER, "warning": CORAL, "disabled": Color("#454057")}
	for key in palette:
		theme.set_color("color_" + key, "Palette", palette[key])
	theme.set_color("color_scrim", "Palette", Color(0.05, 0.015, 0.11, 0.8))
	_buttons(theme, "Button", VIOLET, TEXT)
	_buttons(theme, "PrimaryButton", PINK, Color.WHITE)
	_buttons(theme, "DangerButton", RED, Color.WHITE)
	_buttons(theme, "PremiumButton", Color("#ffbe2e"), Color("#4a2a05"))
	_buttons(theme, "BuyButton", BLUE, Color.WHITE)
	_buttons(theme, "TabButton", Color("#4d3680"), TEXT)
	theme.set_stylebox("pressed", "TabButton", candy(PINK))
	theme.set_stylebox("hover_pressed", "TabButton", candy(PINK.lightened(0.08)))
	theme.set_type_variation("CloseButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: float = 4.0 if state in ["pressed", "hover_pressed"] else 0.0
		var close := candy(RED.lightened(0.08) if state == "hover" else RED, 18, Vector2(4, 4), 6.0, down, 0.2, 4)
		theme.set_stylebox(state, "CloseButton", close)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(state, "CloseButton", Color.WHITE)
	theme.set_font_size("font_size", "CloseButton", 34)
	theme.set_constant("outline_size", "CloseButton", 8)
	theme.set_color("font_outline_color", "CloseButton", Color("#5a0f2e"))
	theme.set_stylebox("focus", "CloseButton", panel(Color.TRANSPARENT, Color.WHITE, 18, Vector2(4, 4), 0))
	theme.set_color("font_color", "BonusValue", Color("#3b2919"))
	theme.set_color("font_color", "PremiumTitle", GOLD)
	theme.set_stylebox("panel", "PanelContainer", raised(Color(PANEL, 0.96), BORDER, 26, Vector2(18, 12)))
	_variation(theme, "ModalPanel", raised(Color("#1f1138"), Color("#9a6fd4"), 34, Vector2(24, 22), 14))
	_variation(theme, "Card", raised(ROW, BORDER, 22, Vector2(16, 12), 4))
	_variation(theme, "CompactCard", raised(ROW, BORDER, 18, Vector2(10, 6), 4))
	_variation(theme, "IllustratedCard", raised(Color("#1d3a63"), BORDER, 18, Vector2(10, 6), 4))
	_variation(theme, "StatPanel", raised(ROW, BORDER, 20, Vector2(16, 12), 4))
	_variation(theme, "PremiumPanel", raised(Color("#3a2150"), GOLD.darkened(0.12), 24, Vector2(18, 12)))
	_variation(theme, "ToastPanel", raised(Color("#3a2150"), GOLD, 30, Vector2(18, 12), 14))
	_variation(theme, "TooltipPanel", panel(BG, AQUA.darkened(0.2), 16, Vector2(14, 10), 6))
	_variation(theme, "SummaryPanel", raised(ROW, BORDER, 22, Vector2(18, 10), 4))
	_variation(theme, "PillPanel", raised(Color(PANEL, 0.97), BORDER, 24, Vector2(18, 6)))
	for bar_type in ["ProgressBar", "MoneyBar", "BonusBar", "EnergyBar", "TimeBar", "StreakBar", "HardnessBar", "GoalBar"]:
		if bar_type != "ProgressBar":
			theme.set_type_variation(bar_type, "ProgressBar")
		var thin: bool = bar_type in ["ProgressBar", "HardnessBar", "StreakBar"]
		var track := panel(Color("#160b2a"), Color("#6b4f9a"), 8 if thin else 24, Vector2.ZERO, 0)
		theme.set_stylebox("background", bar_type, track)
		var color: Color = {"MoneyBar": PINK, "GoalBar": PINK, "BonusBar": Color("#ffbe2e"), "EnergyBar": Color("#35bd74"), "TimeBar": BLUE, "StreakBar": CORAL, "HardnessBar": AQUA}.get(bar_type, Color("#4fd68a"))
		theme.set_stylebox("fill", bar_type, candy(color, 8 if thin else 22, Vector2.ZERO, 0.0 if thin else 4.0, 0.0, 0.25, 0))
	var tab_panel := panel(Color(BG, 0.7), BORDER.darkened(0.3), 22, Vector2(8, 12), 0)
	theme.set_stylebox("panel", "TabContainer", tab_panel)
	for tab_type in ["TabContainer", "TabBar"]:
		for state in ["tab_selected", "tab_unselected", "tab_hovered", "tab_focused", "tab_disabled"]:
			var color: Color = PINK if state == "tab_selected" else Color("#4d3680")
			theme.set_stylebox(state, tab_type, candy(color, 18, Vector2(16, 14), 5.0, 0.0, 0.18, 0))
		theme.set_constant("icon_max_width", tab_type, 34)
		theme.set_constant("h_separation", tab_type, 6)
		theme.set_color("font_selected_color", tab_type, Color.WHITE)
		theme.set_color("font_unselected_color", tab_type, DIM)
		theme.set_color("font_hovered_color", tab_type, TEXT)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", panel(VIOLET, Color.TRANSPARENT, 5, Vector2(4, 2), 0))
	theme.set_stylebox("scroll", "VScrollBar", panel(BG, Color.TRANSPARENT, 5, Vector2(4, 2), 0))
	theme.set_stylebox("slider", "HSlider", panel(BG, BORDER, 8, Vector2(0, 5), 0))
	for state in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(state, "HSlider", panel(PINK, Color.TRANSPARENT, 8, Vector2(0, 5), 0))
	if ResourceLoader.exists(SLIDER_THUMB_PATH):
		for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
			theme.set_icon(state, "HSlider", load(SLIDER_THUMB_PATH) as Texture2D)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var row := panel(ROW if state in ["normal", "pressed"] else ROW.lightened(0.08), BORDER, 18, Vector2(18, 8), 0)
		theme.set_stylebox(state, "CheckButton", row)
	theme.set_stylebox("focus", "CheckButton", panel(Color.TRANSPARENT, AQUA, 18, Vector2(18, 8), 0))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "CheckButton", TEXT)
	var separator := StyleBoxLine.new()
	separator.color = BORDER
	separator.thickness = 2
	theme.set_stylebox("separator", "HSeparator", separator)
	theme.set_constant("hover_scale_percent", "Motion", 102)
