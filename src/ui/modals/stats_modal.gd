extends Control
# ============================================================================
# StatsModal: pantalla de "Estadísticas". Muestra los valores finales calculados por
# StatsManager que no se consultan en el HUD ni en los precios, más un resumen del
# negocio en curso. Solo lectura, sin desgloses de bonificaciones.
#
# PRESENTACIÓN: un resumen del negocio y tres secciones con identidad de color
# (Golpes, Economía, Suerte), cada una con tarjetas StatTile: insignia con el icono
# propio de la estadística, etiqueta y valor. Al final, el acceso a los comodines.
# ============================================================================

signal modal_closed
signal open_cards_requested

# Dos columnas con el mismo ancho y alto en todas las casillas.
@export var card_min_width: float = 240.0
@export_range(1, 4) var max_columns: int = 2
@export var grid_separation: int = 10

@onready var close_button: Button = $Panel/VBox/HeaderHBox/CloseButton
@onready var continue_button: Button = $Panel/VBox/ContinueButton
@onready var stats_container: VBoxContainer = $Panel/VBox/ScrollContainer/StatsVBox

# Rejilla única: todas las estadísticas comparten el mismo flujo visual.
var _stats_grid: ResponsiveGrid = null

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	continue_button.pressed.connect(_on_close_pressed)
	StatsManager.stats_updated.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	# Al elegir un comodín no reconstruye tarjetas de una pantalla cerrada.
	# open_modal() siempre consulta los valores actuales al mostrarla.
	if is_visible_in_tree():
		_refresh_ui()

func open_modal() -> void:
	visible = true
	UiTheme.pop_in($Panel)
	_refresh_ui()

const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const ACCENT_BUSINESS := Color("#3fb6f0")
const ACCENT_HITS := Color("#ff8a50")
const ACCENT_ECONOMY := Color("#ffbe2e")
const ACCENT_LUCK := Color("#4fd68a")

func _refresh_ui() -> void:
	for child in stats_container.get_children():
		stats_container.remove_child(child)
		child.queue_free()
	_stats_grid = null
	_add_summary()

	var jackpot_bonus: float = StatsManager.get_final_jackpot_bonus() * 100.0
	var golden_gummy_chance: float = StatsManager.get_golden_gummy_chance() * 100.0
	var candy_break: float = StatsManager.get_candy_break_chance()

	# Golpes: consumo de resistencia, críticos, dureza de los cubos y caramelos duros.
	_add_section("GOLPES", ACCENT_HITS, [
		["stat_energy_cost", "Coste por golpe", _number(StatsManager.get_final_energy_cost())],
		["stat_crit_chance", "Prob. de crítico", _number(StatsManager.get_final_critical_chance() * 100.0) + "%"],
		["stat_crit_power", "Potencia crítica", "x" + _number(StatsManager.get_final_critical_multiplier())],
		["stat_hardness", "Dureza de cubos", "x" + _number(StatsManager.get_block_hardness_multiplier())],
	])
	# Economía: lo que se gana y cuánto paga cada cubo.
	_add_section("ECONOMÍA", ACCENT_ECONOMY, [
		["money", "Dinero generado", "$" + UiTheme.format_money(GameManager.total_money_generated_run)],
		["bag", "Ganancias", "x" + _number(StatsManager.get_final_money_multiplier())],
		["stat_reward_min", "Recompensa mínima", "x" + _number(StatsManager.get_recipe_min_reward_multiplier())],
		["stat_reward_max", "Recompensa máxima", "x" + _number(StatsManager.get_recipe_max_reward_multiplier())],
	])
	# Suerte: jackpots, gomitas doradas y caramelos que se rompen solos.
	_add_section("SUERTE", ACCENT_LUCK, [
		["stat_jackpot", "Prob. de Jackpot", _number(jackpot_bonus) + "%"],
		["stat_jackpot_prize", "Premio Jackpot", "x" + _number(StatsManager.get_final_jackpot_multiplier())],
		["stat_golden", "Prob. gomita dorada", _number(golden_gummy_chance) + "%"],
		["stat_candy_break", "Romper terrón", _number(candy_break * 100.0) + "%"],
	])
	_add_cards_tile()

# Franja de resumen del negocio en curso (datos de GameManager).
func _add_summary() -> void:
	var strip := PanelContainer.new()
	strip.name = "Summary"
	strip.theme_type_variation = &"SummaryPanel"
	stats_container.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	strip.add_child(row)
	var items: Array = [
		[ICONS.texture("time"), "Día", str(GameManager.current_order)],
		[ICONS.texture("recipe"), "Gomitas producidas", UiTheme.format_count(float(GameManager.total_gummies_produced_run))],
		[ICONS.texture("streak_flame"), "Racha actual", str(GameManager.current_streak)],
	]
	for index in items.size():
		if index > 0:
			var divider := VSeparator.new()
			row.add_child(divider)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 2)
		row.add_child(column)
		var picture := TextureRect.new()
		picture.texture = items[index][0]
		picture.custom_minimum_size = Vector2(0, 46)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		column.add_child(picture)
		var value := Label.new()
		value.text = items[index][2]
		value.theme_type_variation = &"ValueLabel"
		value.add_theme_color_override("font_color", ACCENT_BUSINESS.lightened(0.4))
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(value)
		var caption := Label.new()
		caption.text = items[index][1]
		caption.theme_type_variation = &"CaptionLabel"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(caption)

# Cabecera de sección (marca de color + título) y su rejilla de tarjetas.
func _add_section(title: String, accent: Color, entries: Array) -> void:
	var header := HBoxContainer.new()
	header.name = "Header" + title
	header.add_theme_constant_override("separation", 10)
	stats_container.add_child(header)
	var mark := Panel.new()
	mark.custom_minimum_size = Vector2(8, 26)
	var mark_style := StyleBoxFlat.new()
	mark_style.bg_color = accent
	mark_style.set_corner_radius_all(4)
	mark.add_theme_stylebox_override("panel", mark_style)
	header.add_child(mark)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"CardTitle"
	label.add_theme_color_override("font_color", accent.lightened(0.25))
	header.add_child(label)
	_create_stats_grid()
	for entry: Array in entries:
		_stats_grid.add_child(StatTile.create(ICONS.texture(str(entry[0])), str(entry[1]), str(entry[2]), accent))

# La última casilla es el acceso a la galería de comodines.
func _add_cards_tile() -> void:
	var tile := StatTile.create(ICONS.texture("card"), "Ver comodines", "→", ACCENT_ECONOMY)
	tile.name = "CardsTile"
	var button := Button.new()
	button.name = "CardsButton"
	button.tooltip_text = "Ver comodines"
	for style in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.pressed.connect(_on_cards_pressed)
	tile.add_child(button)
	stats_container.add_child(tile)

# Una rejilla por sección: dos columnas iguales.
func _create_stats_grid() -> void:
	var grid := ResponsiveGrid.new()
	grid.name = "Grid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.h_separation = grid_separation
	grid.v_separation = grid_separation
	grid.min_card_width = card_min_width
	grid.max_columns = max_columns
	grid.uniform_card_size = true
	grid.stretch_rows = false
	stats_container.add_child(grid)
	_stats_grid = grid

# Presentación uniforme a un decimal; no modifica el valor interno.
func _number(value: float) -> String:
	return UiTheme.format_stat(value)

func _on_close_pressed() -> void:
	SoundManager.play_back()
	visible = false
	emit_signal("modal_closed")

func _on_cards_pressed() -> void:
	SoundManager.play_click()
	emit_signal("open_cards_requested")
