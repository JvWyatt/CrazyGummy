extends RefCounted
## Biblioteca única de iconos de la interfaz. Todos comparten el mismo lenguaje que
## las ilustraciones de las tiendas (gelatina translúcida, luz suave, sin contorno):
## se generaron con PixelLab a partir de ellas (ver tools/asset_pipeline/icons_spec.md).
## Las herramientas y las gomitas no tienen icono propio: se usa su ilustración de la
## tienda (CollectionArt), de modo que icono y producto son siempre la misma imagen.
const ART: Script = preload("res://src/ui/theme/collection_art.gd")
const ROOT: String = "res://assets/ui/icons/"
const LIBRARY_ICONS := {
	# Recursos y estadísticas
	"money": preload("res://assets/ui/icons/resources/coin.png"),
	"ticket": preload("res://assets/ui/icons/resources/ticket.png"),
	"time": preload("res://assets/ui/icons/resources/time.png"),
	"luck": preload("res://assets/ui/icons/resources/luck.png"),
	"energy": preload("res://assets/ui/icons/resources/energy.png"),   # Resistencia y familia Aguante (rayo)
	"power": preload("res://assets/ui/icons/resources/glove.png"),    # Potencia y familia Fuerza
	"rate": preload("res://assets/ui/icons/resources/rate.png"),      # Ritmo: cubos en fila con líneas de velocidad y cronómetro
	"prestige": preload("res://assets/ui/icons/resources/star.png"),
	"bag": preload("res://assets/ui/icons/resources/bag.png"),        # Negocio
	"streak_flame": preload("res://assets/ui/icons/resources/streak_flame.png"),
	# Navegación y botones
	"settings": preload("res://assets/ui/icons/nav/gear.png"),
	"stats": preload("res://assets/ui/icons/nav/info.png"),
	"pause": preload("res://assets/ui/icons/nav/pause.png"),
	"lock": preload("res://assets/ui/icons/nav/lock.png"),
	"progress": preload("res://assets/ui/icons/nav/progress.png"),
	"card": preload("res://assets/ui/icons/nav/cards.png"),
	"achievement": preload("res://assets/ui/icons/nav/trophy.png"),
	# Tienda
	"tab_cart": preload("res://assets/ui/icons/shop/tab_cart.png"),
	"tab_upgrade": preload("res://assets/ui/icons/shop/tab_upgrade.png"),
	"tab_recipe": preload("res://assets/ui/icons/shop/tab_recipe.png"),
	"tab_workshop": preload("res://assets/ui/icons/shop/tab_workshop.png"),
	"tag": preload("res://assets/ui/icons/shop/offer_tag.png"),
	"perk_case": preload("res://assets/ui/icons/shop/perk_case.png"),
	"perk_crit": preload("res://assets/ui/icons/shop/perk_crit.png"),
	"offer_coffee": preload("res://assets/ui/icons/shop/offer_coffee.png"),
	"offer_tips": preload("res://assets/ui/icons/shop/offer_tips.png"),
	"offer_sugar": preload("res://assets/ui/icons/shop/offer_sugar.png"),
	"offer_mitt": preload("res://assets/ui/icons/shop/offer_mitt.png"),
	"offer_magnet": preload("res://assets/ui/icons/shop/offer_magnet.png"),
	"offer_shield": preload("res://assets/ui/icons/shop/offer_shield.png"),
	"offer_scroll": preload("res://assets/ui/icons/shop/offer_scroll.png"),
	"offer_amulet": preload("res://assets/ui/icons/shop/offer_amulet.png"),
	"offer_handshake": preload("res://assets/ui/icons/shop/offer_handshake.png"),
	"offer_pot": preload("res://assets/ui/icons/shop/offer_pot.png"),
	# Estadísticas (cada dato tiene su propio icono)
	"stat_energy_cost": preload("res://assets/ui/icons/stats/stat_energy_cost.png"),
	"stat_crit_chance": preload("res://assets/ui/icons/shop/perk_crit.png"),
	"stat_crit_power": preload("res://assets/ui/icons/stats/stat_crit_power.png"),
	"stat_hardness": preload("res://assets/ui/icons/stats/stat_hardness.png"),
	"stat_reward_min": preload("res://assets/ui/icons/stats/stat_reward_min.png"),
	"stat_reward_max": preload("res://assets/ui/icons/stats/stat_reward_max.png"),
	"stat_jackpot": preload("res://assets/ui/icons/stats/stat_jackpot.png"),
	"stat_jackpot_prize": preload("res://assets/ui/icons/stats/stat_jackpot_prize.png"),
	"stat_golden": preload("res://assets/ui/icons/stats/stat_golden.png"),
	"stat_candy_break": preload("res://assets/ui/icons/stats/stat_candy_break.png"),
	# Recompensas
	"medal_bronze": preload("res://assets/ui/icons/rewards/medal_bronze.png"),
	"medal_silver": preload("res://assets/ui/icons/rewards/medal_silver.png"),
	"medal_gold": preload("res://assets/ui/icons/rewards/medal_gold.png"),
	"medal_platinum": preload("res://assets/ui/icons/rewards/medal_platinum.png"),
	"special_bell": preload("res://assets/ui/icons/rewards/special_bell.png"),
	"prize": preload("res://assets/ui/icons/rewards/prize_gift.png"),
}

static func texture(key: String) -> Texture2D:
	if LIBRARY_ICONS.has(key):
		return LIBRARY_ICONS[key]
	# "recipe" = la gomita básica; las herramientas y recetas usan su ilustración de tienda.
	if key == "recipe":
		return ART.texture_for("bear_classic")
	return ART.texture_for(key)

static func for_title(title: String) -> String:
	if "Suerte" in title or "Jackpot" in title or "Fortuna" in title or "dorada" in title:
		return "luck"
	if "Potencia" in title or "Maestría" in title or "crítico" in title:
		return "power"
	if "Resistencia" in title or "Experiencia" in title or "golpe" in title:
		return "energy"
	if "Ritmo" in title:
		return "rate"
	if "Ganancias" in title or "Negociación" in title or "Proveedor" in title or "Recompensa" in title:
		return "money"
	if "comodines" in title or "Comodines" in title:
		return "card"
	if "Gomitas" in title or "Dureza" in title:
		return "recipe"
	return "progress"

static func replace_label(label: Label, key: String) -> void:
	var icon := label.get_node_or_null("GummyIcon") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "GummyIcon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		label.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.text = ""
	label.custom_minimum_size = Vector2(32, 32)
	icon.texture = texture(key)

# --- Iconos junto al texto (nunca glifos de fuente: se ven rellenos o vacíos según la fuente) ---
const TRAILING_ICON := "TrailingIcon"
const _BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled", "hover_pressed"]

## Escribe `text` en una etiqueta de UNA línea y dibuja el icono justo detrás del texto.
static func set_text_with_icon(label: Label, text: String, key: String = "prestige", icon_size: float = 26.0, gap: float = 6.0) -> void:
	label.text = text
	# Una etiqueta centrada no respeta el hueco reservado: se aloja en una fila centrada
	# [texto][icono] y el propio layout de Godot hace el trabajo.
	if label.has_meta("icon_row") or label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		_icon_in_row(label, key, icon_size, gap)
	else:
		_attach_trailing_icon(label, key, icon_size, gap)

static func _icon_in_row(label: Label, key: String, icon_size: float, gap: float) -> void:
	var row: HBoxContainer = null
	if label.has_meta("icon_row"):
		row = label.get_meta("icon_row") as HBoxContainer
	else:
		var parent: Node = label.get_parent()
		var index: int = label.get_index()
		row = HBoxContainer.new()
		row.name = "IconRow"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.size_flags_horizontal = label.size_flags_horizontal
		row.size_flags_vertical = label.size_flags_vertical
		parent.add_child(row)
		parent.move_child(row, index)
		label.reparent(row, false)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		# Una etiqueta que se ajusta a su texto no puede partir líneas (saldría una letra por línea).
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		var icon := TextureRect.new()
		icon.name = TRAILING_ICON
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		label.set_meta("icon_row", row)
		label.visibility_changed.connect(func(): row.visible = label.visible)
		row.visible = label.visible
	row.add_theme_constant_override("separation", int(gap))
	var row_icon := row.get_node(TRAILING_ICON) as TextureRect
	row_icon.visible = not key.is_empty()
	if row_icon.visible:
		row_icon.texture = texture(key)
	row_icon.custom_minimum_size = Vector2(icon_size, icon_size)

## Botón con el icono pegado a la derecha del texto (p. ej. un precio en estrellas).
## Con `key` vacío se quita el icono (el texto vuelve a centrarse solo).
static func set_button_icon(button: Button, key: String, icon_size: float = 24.0) -> void:
	_attach_trailing_icon(button, key, icon_size, 8.0)

static func _attach_trailing_icon(control: Control, key: String, icon_size: float, gap: float) -> void:
	var icon := control.get_node_or_null(TRAILING_ICON) as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = TRAILING_ICON
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		control.add_child(icon)
		control.resized.connect(_place_trailing_icon.bind(control))
	var visible_icon: bool = not key.is_empty()
	icon.visible = visible_icon
	if visible_icon:
		icon.texture = texture(key)
	icon.set_meta("icon_size", icon_size)
	icon.set_meta("gap", gap)
	# El hueco se reserva en el margen derecho del StyleBox: el texto queda centrado con el icono.
	var states: Array = _BUTTON_STATES if control is Button else ["normal"]
	for state: String in states:
		var base: StyleBox = null
		if control.has_meta("icon_base_" + state):
			base = control.get_meta("icon_base_" + state) as StyleBox
		else:
			var current: StyleBox = control.get_theme_stylebox(state)
			base = current.duplicate() if current != null else StyleBoxEmpty.new()
			control.set_meta("icon_base_" + state, base)
		var box: StyleBox = base.duplicate()
		box.content_margin_right = base.get_margin(SIDE_RIGHT) + (icon_size + gap if visible_icon else 0.0)
		control.add_theme_stylebox_override(state, box)
	_place_trailing_icon(control)

static func _place_trailing_icon(control: Control) -> void:
	if not is_instance_valid(control):
		return
	var icon := control.get_node_or_null(TRAILING_ICON) as TextureRect
	if icon == null or not icon.visible:
		return
	var icon_size: float = float(icon.get_meta("icon_size", 26.0))
	var gap: float = float(icon.get_meta("gap", 6.0))
	var box: StyleBox = control.get_theme_stylebox("normal")
	var text: String = control.get("text")
	var alignment: int = control.get("alignment") if control is Button else control.get("horizontal_alignment")
	var text_width: float = control.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, control.get_theme_font_size("font_size")).x
	var left: float = box.get_margin(SIDE_LEFT)
	var available: float = control.size.x - left - box.get_margin(SIDE_RIGHT)
	var start: float = left
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		start += (available - text_width) * 0.5
	elif alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		start += available - text_width
	# El contorno del texto ocupa unos píxeles más allá del avance de la fuente.
	var outline: float = float(control.get_theme_constant("outline_size")) * 0.5
	icon.size = Vector2(icon_size, icon_size)
	icon.position = Vector2(start + text_width + gap + outline, (control.size.y - icon_size) * 0.5)
