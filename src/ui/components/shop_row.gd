class_name ShopRow
extends PanelContainer
## Fila de tienda: arte, nombre, qué hace y una acción. La usan Ofertas, el
## Recetario y el Taller. Quien la crea decide precios y compras.

var action_button: Button
var extra_button: Button
var name_label: Label
var tag_label: Label
var info_label: Label
var stats_label: Label
var chips_box: HFlowContainer   # fichas icono + cifra (sustituyen a la frase explicativa)
var _chips: Array = []
var _chips_replace_info: bool = true
var art_rect: TextureRect
var is_locked: bool = false

var _title: String = ""
var _info: String = ""
var _stats: String = ""

func _init() -> void:
	theme_type_variation = &"Card"
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := _box(HBoxContainer.new(), self, 14)

	var frame := PanelContainer.new()
	frame.name = "ArtFrame"
	frame.theme_type_variation = &"IllustratedCard"
	frame.custom_minimum_size = Vector2(112, 112)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(frame)
	art_rect = TextureRect.new()
	art_rect.name = "ArtTexture"
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art_rect)

	var texts := _box(VBoxContainer.new(), row, 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	tag_label = _label(texts, &"HudSmall")
	tag_label.self_modulate = Color("#ff8fc0")
	name_label = _label(texts, &"CardTitle")
	info_label = _label(texts, &"Body")
	chips_box = HFlowContainer.new()
	chips_box.name = "Chips"
	chips_box.add_theme_constant_override("h_separation", 6)
	chips_box.add_theme_constant_override("v_separation", 4)
	chips_box.mouse_filter = Control.MOUSE_FILTER_PASS
	chips_box.visible = false
	texts.add_child(chips_box)
	stats_label = _label(texts, &"CaptionLabel")
	stats_label.self_modulate = Color("#cbb8e6")

	var actions := _box(VBoxContainer.new(), row, 8)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action_button = Button.new()
	action_button.name = "ActionButton"
	action_button.theme_type_variation = &"BuyButton"
	action_button.custom_minimum_size = Vector2(168, 64)
	actions.add_child(action_button)
	extra_button = Button.new()
	extra_button.name = "ExtraButton"
	extra_button.custom_minimum_size = Vector2(168, 52)
	extra_button.visible = false
	actions.add_child(extra_button)

func _box(box: BoxContainer, parent: Node, separation: int) -> BoxContainer:
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box

func _label(parent: Node, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	parent.add_child(label)
	return label

func setup(title: String, info: String, stats: String = "", tag: String = "") -> void:
	_title = title
	_info = info
	_stats = stats
	_show(tag_label, tag)
	_apply_texts()

## Muestra fichas en lugar de la frase explicativa; la frase pasa al tooltip de la fila.
func set_chips(chips: Array, replace_info: bool = true) -> void:
	_chips = chips
	_chips_replace_info = replace_info
	_apply_texts()

func set_art(texture: Texture2D, flip: bool = false) -> void:
	art_rect.texture = texture
	art_rect.flip_h = flip

## Bloqueada: silueta y sin datos, para conservar la sorpresa.
func set_locked(locked: bool) -> void:
	is_locked = locked
	art_rect.self_modulate = Color(0.05, 0.02, 0.12, 0.85) if locked else Color.WHITE
	_apply_texts()

func _apply_texts() -> void:
	_show(name_label, "Por descubrir" if is_locked else _title)
	var use_chips: bool = not _chips.is_empty() and not is_locked
	_show(info_label, "" if is_locked else ("" if use_chips and _chips_replace_info else _info))
	_show(stats_label, "" if is_locked else _stats)
	chips_box.visible = use_chips
	if use_chips:
		EffectChips.fill(chips_box, _chips, 24.0)
	tooltip_text = ""
	var description: String = _title + "\n" + _info
	if has_meta("item_id") and not str(get_meta("item_id")).begins_with("tool_"):
		description += "\nReceta: al ponerla en producción pueden aparecer sus cubos. Rómpelos para producir gomitas y ganar dinero."
		for key: String in RecipeTraits.of(str(get_meta("item_id"))):
			description += "\n" + str(ShopHelpText.RECIPE[key])
	elif has_meta("item_id"):
		description += "\nHerramienta: su potencia determina el daño de tus golpes y su rasgo añade el beneficio descrito al equiparla."
	ShopIconHelp.bind(art_rect, "Por descubrir: desbloquea la receta o herramienta anterior para consultar sus beneficios." if is_locked else description)

func _show(label: Label, text: String) -> void:
	label.text = text
	label.visible = not text.is_empty()
