class_name RunUpgradeRow
extends PanelContainer
## Fila de una mejora del mercado: mismo lenguaje que las filas de Ofertas, Recetas y Taller
## (marco ilustrado a la izquierda, texto en el centro y acción a la derecha), con la barra de
## nivel y la línea de impacto. Solo presenta datos: quien la crea decide qué mostrar y comprar.
##
##   [icono]  Nombre ........................ Nivel 3        [  $12  ]
##            ◇ ▮▮▮▯▯▯▯▯▯▯ ◇ ... ◇                          Potencia: 5.0
##            línea de impacto («Osito: 4 → 3 golpes»)

var art_rect: TextureRect
var name_label: Label
var subtitle_label: Label       # «Nivel 3» / «MAESTRÍA»
var info_label: Label           # aviso breve al pulsar una marca (oculto normalmente)
var chips_box: HFlowContainer   # fichas icono + cifra del próximo nivel
var chosen_box: HBoxContainer   # mini-iconos de las opciones elegidas
var current_stat_label: Label   # valor actual de la estadística
var action_button: Button
var bar: RunUpgradeBar

func _init() -> void:
	theme_type_variation = &"Card"
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(row)

	var frame := PanelContainer.new()
	frame.name = "ArtFrame"
	frame.theme_type_variation = &"IllustratedCard"
	frame.custom_minimum_size = Vector2(84, 84)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(frame)
	art_rect = TextureRect.new()
	art_rect.name = "ArtTexture"
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art_rect)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 0)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(center)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	title_row.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(title_row)
	name_label = Label.new()
	name_label.theme_type_variation = &"CardTitle"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(name_label)
	chosen_box = HBoxContainer.new()
	chosen_box.name = "ChosenIcons"
	chosen_box.add_theme_constant_override("separation", 2)
	chosen_box.mouse_filter = Control.MOUSE_FILTER_PASS
	title_row.add_child(chosen_box)
	subtitle_label = Label.new()
	subtitle_label.theme_type_variation = &"HudSmall"
	subtitle_label.self_modulate = Color("#ff8fc0")
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(subtitle_label)
	bar = RunUpgradeBar.new()
	bar.name = "LevelBar"
	center.add_child(bar)
	chips_box = HFlowContainer.new()
	chips_box.name = "Chips"
	chips_box.add_theme_constant_override("h_separation", 6)
	chips_box.add_theme_constant_override("v_separation", 4)
	chips_box.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(chips_box)
	info_label = Label.new()
	info_label.visible = false
	info_label.theme_type_variation = &"CaptionLabel"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(info_label)

	var actions := VBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_theme_constant_override("separation", 4)
	actions.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(actions)
	action_button = Button.new()
	action_button.name = "ActionButton"
	action_button.theme_type_variation = &"BuyButton"
	action_button.custom_minimum_size = Vector2(150, 62)
	actions.add_child(action_button)
	current_stat_label = Label.new()
	current_stat_label.theme_type_variation = &"CaptionLabel"
	current_stat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	current_stat_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	current_stat_label.custom_minimum_size = Vector2(150, 0)
	current_stat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(current_stat_label)

# Mini-iconos con tooltip de las opciones ya elegidas: [{"texture": Texture2D, "tip": String}].
func set_chosen(entries: Array) -> void:
	for child in chosen_box.get_children():
		chosen_box.remove_child(child)
		child.queue_free()
	for entry: Dictionary in entries:
		var picture := TextureRect.new()
		picture.texture = entry["texture"]
		picture.tooltip_text = str(entry["tip"])
		picture.custom_minimum_size = Vector2(34, 34)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_PASS
		chosen_box.add_child(picture)
		ShopIconHelp.bind(picture, str(entry["tip"]))

# Solo iconos (las opciones que se ofrecen al llegar al próximo nivel de elección).
func show_icons(entries: Array) -> void:
	for child in chips_box.get_children():
		chips_box.remove_child(child)
		child.queue_free()
	for entry: Dictionary in entries:
		var picture := TextureRect.new()
		picture.texture = entry["texture"]
		picture.custom_minimum_size = Vector2(40, 40)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chips_box.add_child(picture)
		ShopIconHelp.bind(picture, str(entry["tip"]))

func show_chips(chips: Array) -> void:
	EffectChips.fill(chips_box, chips, 24.0)

func set_art(texture: Texture2D) -> void:
	art_rect.texture = texture

# Valor actual de la estadística que mejora cada mejora (valores finales de la run).
func update_current_stat(stat_key: String) -> void:
	var text: String = ""
	match stat_key:
		"damage":
			text = "Potencia: " + UiTheme.format_stat(StatsManager.get_final_damage())
		"energy_max":
			text = "Resistencia: " + UiTheme.format_stat(StatsManager.get_final_max_energy())
		"luck":
			text = "Jackpot: " + UiTheme.format_stat(StatsManager.get_final_jackpot_bonus() * 100.0) + "%"
		"money":
			text = "Ganancias: x" + UiTheme.format_stat(StatsManager.get_final_money_multiplier())
		"launch_rate":
			text = "Ritmo: " + UiTheme.format_stat(StatsManager.get_final_launch_rate()) + "/s"
	current_stat_label.text = text
	current_stat_label.visible = not text.is_empty()
