extends Control
## Logros: avance global, los tres más cercanos, todas las cadenas con su
## recompensa y el selector del color de trazo ganado.

const NEAREST: int = 3
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const MEDALS: Array[String] = ["", "medal_bronze", "medal_silver", "medal_gold", "medal_platinum"]

@onready var close_button: Button = $Panel/VBox/HeaderHBox/CloseButton
@onready var summary_label: Label = $Panel/VBox/SummaryBar/SummaryLabel
@onready var summary_bar: ProgressBar = $Panel/VBox/SummaryBar
@onready var scroll: ScrollContainer = $Panel/VBox/Scroll
@onready var list: VBoxContainer = $Panel/VBox/Scroll/List
@onready var close_modal_button: Button = $Panel/VBox/CloseModalButton

func _ready() -> void:
	visible = false
	close_button.pressed.connect(_on_close_pressed)
	close_modal_button.pressed.connect(_on_close_pressed)

func open_modal() -> void:
	visible = true
	UiTheme.pop_in($Panel)
	_refresh_ui()
	scroll.scroll_vertical = 0

func _refresh_ui() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var total: int = AchievementManager.DEFINITIONS.size()
	var unlocked: int = AchievementManager.get_unlocked_count()
	summary_bar.max_value = total
	summary_bar.value = unlocked
	summary_label.text = "%d de %d" % [unlocked, total]

	var nearest: Array = AchievementManager.DEFINITIONS.filter(func(def: Dictionary) -> bool:
		return not def.get("secret", false) and def["kind"] == "counter" and not AchievementManager.is_unlocked(def["id"]))
	nearest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _ratio(a) > _ratio(b))
	if not nearest.is_empty():
		_add_header("A punto de conseguir")
		for def: Dictionary in nearest.filter(func(def: Dictionary) -> bool: return nearest.find(def) < NEAREST):
			list.add_child(_make_row(def))

	_add_trail_picker()
	var chain: String = ""
	for def: Dictionary in AchievementManager.DEFINITIONS:
		if def["chain"] != chain:
			chain = def["chain"]
			_add_header(chain)
		list.add_child(_make_row(def))

func _ratio(def: Dictionary) -> float:
	var progress: Dictionary = AchievementManager.get_progress(def["id"])
	return clampf(progress["progress"] / maxf(progress["target"], 1.0), 0.0, 1.0)

func _add_header(text: String) -> void:
	var header := Label.new()
	header.text = text
	header.theme_type_variation = &"Title"
	list.add_child(header)

func _label(parent: Node, text: String, variation: StringName, tint: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.self_modulate = tint
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _make_row(def: Dictionary) -> Control:
	var unlocked: bool = AchievementManager.is_unlocked(def["id"])
	var hidden_secret: bool = def.get("secret", false) and not unlocked
	var tier: int = int(def["tier"])
	var tint: Color = AchievementManager.TIER_COLORS[tier]
	var card := PanelContainer.new()
	card.theme_type_variation = &"PremiumPanel" if unlocked else &"Card"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(top)
	# Medalla del nivel (bronce, plata, oro, platino); los secretos enseñan un candado.
	var medal := TextureRect.new()
	medal.texture = ICONS.texture("lock" if hidden_secret else MEDALS[tier])
	medal.custom_minimum_size = Vector2(58, 58)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.self_modulate = Color.WHITE if unlocked else Color(0.55, 0.5, 0.65, 0.85)
	top.add_child(medal)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(texts)
	_label(texts, "???" if hidden_secret else str(def["name"]), &"CardTitle")
	_label(texts, "Logro secreto: descúbrelo jugando." if hidden_secret else str(def["desc"]), &"CaptionLabel", Color("#cbb8e6"))
	var reward := VBoxContainer.new()
	reward.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(reward)
	var tier_label := _label(reward, AchievementManager.TIER_NAMES[tier].to_upper(), &"HudSmall", tint)
	tier_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Recompensa con el icono real de la estrella; verde y «OBTENIDO» cuando ya se cobró.
	var reward_label := _label(reward, "", &"HudSmall", Color("#8be9a8") if unlocked else Color("#ffd54a"))
	reward_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	preload("res://src/ui/theme/gummy_icons.gd").set_text_with_icon(reward_label, ("Obtenido +%d" if unlocked else "+%d") % int(def["reward"]), "prestige", 22.0, 4.0)
	if def.has("cosmetic"):
		var trail_label := _label(reward, "Trazo " + str(Cosmetics.trail(def["cosmetic"])["name"]), &"HudSmall", Color("#ffd54a"))
		trail_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		trail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var progress: Dictionary = AchievementManager.get_progress(def["id"])
	if not unlocked and not hidden_secret and progress["target"] > 1.0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 30)
		bar.max_value = progress["target"]
		bar.value = minf(progress["progress"], progress["target"])
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(bar)
		var text := _label(bar, AchievementManager.get_progress_text(def["id"]), &"HudSmall")
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return card

# Recompensa visible: elegir el color del trazo entre los ganados.
func _add_trail_picker() -> void:
	_add_header("Tu trazo")
	var grid := GridContainer.new()
	grid.name = "TrailPicker"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	list.add_child(grid)
	for entry: Dictionary in Cosmetics.TRAILS:
		var owned: bool = str(entry["achievement"]).is_empty() or AchievementManager.is_unlocked(entry["achievement"])
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 62)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not owned
		var selected: bool = SettingsManager.get_trail() == entry["id"]
		button.theme_type_variation = &"PrimaryButton" if selected else &"Button"
		button.text = str(entry["name"]) if owned else "Bloqueado"
		if not owned:
			button.tooltip_text = "Se gana con «%s»" % AchievementManager.get_definition(entry["achievement"]).get("name", "")
		button.pressed.connect(func():
			SettingsManager.set_trail(entry["id"])
			SoundManager.play_event("trail_select")
			var at: int = scroll.scroll_vertical
			_refresh_ui()
			scroll.set_deferred("scroll_vertical", at)
		)
		grid.add_child(button)

func _on_close_pressed() -> void:
	SoundManager.play_back()
	visible = false
