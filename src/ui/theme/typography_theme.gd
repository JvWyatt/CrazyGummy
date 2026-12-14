@tool
class_name TypographyTheme
extends Theme
## Genera las variantes de Control desde Title, Subtitle y Body.
## Se ejecuta también en el editor: cambiar un rol actualiza todas las escenas.

var _updating: bool = false

@export_group("Tipografía global")
@export var title: TypographyStyle:
	set(value):
		_watch_style(title, value)
		title = value
		refresh_typography()
@export var subtitle: TypographyStyle:
	set(value):
		_watch_style(subtitle, value)
		subtitle = value
		refresh_typography()
@export var body: TypographyStyle:
	set(value):
		_watch_style(body, value)
		body = value
		refresh_typography()
@export var emoji_fallback: Font:
	set(value):
		emoji_fallback = value
		refresh_typography()

func _watch_style(previous: TypographyStyle, next: TypographyStyle) -> void:
	if previous and previous.changed.is_connected(refresh_typography):
		previous.changed.disconnect(refresh_typography)
	if next and not next.changed.is_connected(refresh_typography):
		next.changed.connect(refresh_typography)

func refresh_typography() -> void:
	if _updating or not title or not subtitle or not body:
		return
	_updating = true
	var was_blocked: bool = is_blocking_signals()
	set_block_signals(true)
	preload("res://src/ui/theme/gummy_design_system.gd").apply(self)
	var title_font := title.make_font(emoji_fallback)
	var subtitle_font := subtitle.make_font(emoji_fallback)
	var body_font := body.make_font(emoji_fallback)
	default_font = body_font
	default_font_size = body.font_size
	_apply_style("Label", body, body_font)
	_apply_style("Button", body, body_font)
	_apply_style("TabBar", body, body_font)
	set_font("title_font", "Window", title_font)
	set_font_size("title_font_size", "Window", title.font_size)
	_apply_style("TooltipLabel", body, body_font)
	for variant in ["Title", "TitleLabel"]:
		set_type_variation(variant, "Label")
		_apply_style(variant, title, title_font)
	set_type_variation("PremiumTitle", "Label")
	_apply_style("PremiumTitle", title, title_font, false)
	set_type_variation("BonusValue", "Label")
	_apply_style("BonusValue", title, title_font, false)
	set_font_size("font_size", "BonusValue", 28)
	set_constant("outline_size", "BonusValue", 0)
	for variant in ["Subtitle", "SubtitleLabel", "CardTitle", "ValueLabel", "JokerTitle"]:
		set_type_variation(variant, "Label")
		_apply_style(variant, subtitle, subtitle_font)
	for variant in ["Body", "CaptionLabel", "JokerDescription"]:
		set_type_variation(variant, "Label")
		_apply_style(variant, body, body_font)
	# Nombres sobre el arte: texto blanco con contorno negro, sin placa opaca.
	for variant in ["CollectionNameTitle", "CollectionNameBody"]:
		var profile: TypographyStyle = subtitle if variant == "CollectionNameTitle" else body
		set_type_variation(variant, "Label")
		_apply_style(variant, profile, subtitle_font if variant == "CollectionNameTitle" else body_font)
		set_color("font_color", variant, Color.WHITE)
		set_color("font_outline_color", variant, Color(0.0, 0.0, 0.0, 1.0))
		set_constant("outline_size", variant, maxi(profile.outline_size, 4))
	# Rótulos de espectáculo: mismo tipo display que Title, a mayor tamaño y con
	# contorno grueso para leerse sobre arte y gameplay en movimiento.
	# HUD: cifras en display sobre píldoras o barras, sin depender de paneles.
	var hud_sizes := {"HudPill": 32, "HudMoney": 32, "BarValue": 26, "HudValue": 40, "HudSmall": 19, "HudRule": 20}
	var pill: StyleBox = preload("res://src/ui/theme/gummy_design_system.gd").raised(Color(0.14, 0.08, 0.25, 0.95), Color("#7a58b0"), 24, Vector2(16, 2), 5)
	for variant: String in hud_sizes:
		set_type_variation(variant, "Label")
		_apply_style(variant, title, title_font)
		set_font_size("font_size", variant, hud_sizes[variant])
		set_color("font_color", variant, Color.WHITE)
		set_color("font_outline_color", variant, Color("#2a1244"))
		set_constant("outline_size", variant, 8 if variant in ["BarValue", "HudSmall", "HudValue", "HudRule"] else 0)
	set_color("font_color", "HudMoney", Color("#ffd54a"))
	set_color("font_color", "HudRule", Color("#ffd54a"))
	set_stylebox("normal", "HudPill", pill)
	set_stylebox("normal", "HudMoney", pill)
	var display_sizes := {"Wordmark": 84, "BigNumber": 120, "Banner": 52, "FloatingValue": 30}
	for variant: String in display_sizes:
		set_type_variation(variant, "Label")
		_apply_style(variant, title, title_font)
		set_font_size("font_size", variant, display_sizes[variant])
		set_color("font_color", variant, Color.WHITE)
		set_color("font_outline_color", variant, Color("#2a1244"))
		set_constant("outline_size", variant, maxi(8, int(display_sizes[variant]) / 6))
		set_color("font_shadow_color", variant, Color(0.04, 0.0, 0.1, 0.6))
		set_constant("shadow_offset_x", variant, 0)
		set_constant("shadow_offset_y", variant, maxi(3, int(display_sizes[variant]) / 14))
		set_constant("shadow_outline_size", variant, maxi(8, int(display_sizes[variant]) / 6))
		set_constant("line_spacing", variant, -12 if variant == "Wordmark" else 0)
	# Los emojis son arte, pero usan la misma fuente/fallback global de Body.
	set_type_variation("IconLabel", "Label")
	_apply_style("IconLabel", body, body_font)
	set_font_size("font_size", "IconLabel", get_constant("icon_size", "TypographyMetrics") if has_constant("icon_size", "TypographyMetrics") else 32)
	# Los botones hablan con la tipografía display, a tamaño de acción.
	var button_font := title.make_font(emoji_fallback)
	for variant in ["Button", "PrimaryButton", "DangerButton", "PremiumButton", "BuyButton", "TabButton", "CloseButton"]:
		if variant != "Button":
			set_type_variation(variant, "Button")
		set_font("font", variant, button_font)
		set_font_size("font_size", variant, 22)
		set_constant("line_spacing", variant, 0)
		set_color("font_outline_color", variant, Color(0.1, 0.02, 0.2, 0.55))
		set_constant("outline_size", variant, 0 if variant == "PremiumButton" else 4)
	# El botón de cerrar lleva solo una X: debe leerse al instante (la tipografía de botón es de 22 px).
	set_font_size("font_size", "CloseButton", 40)
	set_constant("outline_size", "CloseButton", 8)
	# Acción principal del menú: el acabado de PrimaryButton con tipografía display.
	set_type_variation("HeroButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		set_stylebox(state, "HeroButton", get_stylebox(state, "PrimaryButton"))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		set_color(state, "HeroButton", get_color(state, "PrimaryButton"))
	_apply_style("HeroButton", title, title_font, false)
	set_font_size("font_size", "HeroButton", 40)
	set_constant("outline_size", "HeroButton", 0)
	set_constant("icon_max_width", "HeroButton", 48)
	# Contraste y estados de botones siguen centralizados en el Theme.
	set_font("font", "TabContainer", body_font)
	set_font_size("font_size", "TabContainer", body.font_size)
	for rich_type in ["RichTextLabel", "BodyRichText"]:
		if rich_type != "RichTextLabel":
			set_type_variation(rich_type, "RichTextLabel")
		for key in ["normal_font", "italics_font", "mono_font"]:
			set_font(key, rich_type, body_font)
		for key in ["bold_font", "bold_italics_font"]:
			set_font(key, rich_type, body.make_font(emoji_fallback, true))
		for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
			set_font_size(key, rich_type, body.font_size)
		set_color("default_color", rich_type, body.color)
		set_constant("line_separation", rich_type, body.line_spacing)
	_updating = false
	set_block_signals(was_blocked)
	emit_changed()

func _apply_style(type_name: String, style: TypographyStyle, style_font: Font, apply_color: bool = true) -> void:
	set_font("font", type_name, style_font)
	set_font_size("font_size", type_name, style.font_size)
	if apply_color:
		set_color("font_color", type_name, style.color)
	set_color("font_outline_color", type_name, style.outline_color)
	set_constant("outline_size", type_name, style.outline_size)
	set_constant("line_spacing", type_name, style.line_spacing)
