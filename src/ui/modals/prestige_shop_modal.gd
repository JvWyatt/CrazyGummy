extends Control
# ============================================================================
# PrestigeShopModal: árbol permanente de tres ramas, pagado con reputación.
# Cada rama tiene mejoras repetibles y ventajas de una sola compra que se abren
# al acumular niveles en ella: no solo suben cifras, añaden opciones.
# Datos en res://data/prestige/; reglas en StatsManager.
# ============================================================================

const BRANCHES: Array[Dictionary] = [
	{"id": "fuerza", "name": "Fuerza", "color": Color("#ff8f66"), "icon": "power"},
	{"id": "negocio", "name": "Negocio", "color": Color("#ffd54a"), "icon": "bag"},
	{"id": "suerte", "name": "Suerte", "color": Color("#6fe3a0"), "icon": "luck"},
]
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
## Icono propio de cada ventaja de una sola compra.
const PERK_ICONS: Dictionary = {
	"perk_kit": "perk_case", "perk_crit": "perk_crit", "perk_regateo": "tag", "perk_carreta": "tab_cart",
	"perk_recetario": "tab_recipe", "perk_calendario": "time", "perk_baraja": "card", "perk_mano": "card",
}

@onready var prestige_label: Label = $Panel/VBox/HeaderHBox/PrestigeLabel
@onready var close_button: Button = $Panel/VBox/HeaderHBox/CloseButton
@onready var branches_box: VBoxContainer = $Panel/VBox/ScrollContainer/Branches

var _upgrade_cards: Dictionary = {} # mejoras repetibles: id -> ShopCard
var _perk_rows: Dictionary = {} # ventajas: id -> ShopRow
var _branch_headers: Dictionary = {}

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	SaveManager.prestige_changed.connect(func(_p): _refresh_ui())
	StatsManager.stats_updated.connect(_refresh_ui)

func open_modal() -> void:
	visible = true
	UiTheme.pop_in($Panel)
	_refresh_ui()

func _sorted_ids(branch: String, perks: bool) -> Array:
	var ids: Array = StatsManager.prestige_definitions.keys().filter(func(key: String) -> bool:
		var def: PrestigeUpgradeData = StatsManager.prestige_definitions[key]
		return def.branch == branch and (def.max_level > 0) == perks)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return StatsManager.prestige_definitions[a].order < StatsManager.prestige_definitions[b].order)
	return ids

func _build() -> void:
	for branch: Dictionary in BRANCHES:
		var header := Label.new()
		header.theme_type_variation = &"Title"
		header.self_modulate = branch["color"]
		branches_box.add_child(header)
		_branch_headers[branch["id"]] = header
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", 12)
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		branches_box.add_child(cards)
		for key: String in _sorted_ids(branch["id"], false):
			var card := ShopCard.create()
			card.theme_type_variation = &"PremiumPanel"
			card.action_button.theme_type_variation = &"PremiumButton"
			card.action_button.pressed.connect(_on_buy.bind(key))
			cards.add_child(card)
			_upgrade_cards[key] = card
		for key: String in _sorted_ids(branch["id"], true):
			var row := ShopRow.new()
			row.set_art(ICONS.texture(PERK_ICONS.get(key, branch["icon"])))
			row.action_button.theme_type_variation = &"PremiumButton"
			row.action_button.pressed.connect(_on_buy.bind(key))
			branches_box.add_child(row)
			_perk_rows[key] = row

func _refresh_ui() -> void:
	if _upgrade_cards.is_empty():
		_build()
	ICONS.set_text_with_icon(prestige_label, UiTheme.format_money(SaveManager.get_prestige_points()), "prestige", 28.0)
	for branch: Dictionary in BRANCHES:
		_branch_headers[branch["id"]].text = "%s · nivel %d" % [branch["name"], StatsManager.get_branch_levels(branch["id"])]
	for key: String in _upgrade_cards:
		var def: PrestigeUpgradeData = StatsManager.prestige_definitions[key]
		var cost: float = StatsManager.get_prestige_upgrade_cost(key)
		var card: ShopCard = _upgrade_cards[key]
		var level: int = SaveManager.get_prestige_level(key)
		var current: float = StatsManager.get_permanent_stat(key)
		var next: float = StatsManager.get_permanent_stat(key, level + 1)
		var exhausted: bool = StatsManager.is_prestige_upgrade_maxed(key)
		var impact: String = "%s → %s" % [UiTheme.format_stat(current), UiTheme.format_stat(next)]
		if key == "good_fortune":
			impact = "%s%% → %s%%" % [UiTheme.format_stat(current * 100.0), UiTheme.format_stat(next * 100.0)]
		card.setup(def.icon, def.name, "Nivel " + str(level), impact,
			"COMPLETO" if exhausted else UiTheme.format_money(cost), not exhausted and SaveManager.get_prestige_points() >= cost)
		ICONS.set_button_icon(card.action_button, "" if exhausted else "prestige")
		card.update_current_stat(key)
		ShopIconHelp.bind(card.get_node("Content/IconHolder"), def.name + "\n" + ShopHelpText.effect(str(ShopHelpText.PERMANENT_EFFECTS[key])) + "\n" + def.desc + "\nMejora permanente: se conserva al empezar otro negocio.")
	for key: String in _perk_rows:
		var def: PrestigeUpgradeData = StatsManager.prestige_definitions[key]
		var row: ShopRow = _perk_rows[key]
		var owned: bool = StatsManager.is_prestige_upgrade_maxed(key)
		var unlocked: bool = StatsManager.is_prestige_upgrade_unlocked(key)
		var tag: String = "VENTAJA" if unlocked or owned else "REQUIERE NIVEL %d DE LA RAMA" % def.required_branch_levels
		row.setup(def.name, def.desc, "", tag)
		row.art_rect.self_modulate = Color.WHITE if owned or unlocked else Color(0.35, 0.3, 0.45)
		var cost: float = StatsManager.get_prestige_upgrade_cost(key)
		row.action_button.text = "TUYA" if owned else UiTheme.format_money(cost)
		ICONS.set_button_icon(row.action_button, "" if owned else "prestige")
		row.action_button.disabled = owned or not unlocked or SaveManager.get_prestige_points() < cost

func _on_buy(key: String) -> void:
	if StatsManager.buy_prestige_upgrade(key):
		SoundManager.play_event("prestige_purchase")
		var node: Control = _upgrade_cards[key].current_stat_label if _upgrade_cards.has(key) else _perk_rows[key].art_rect
		UiTheme.pulse_label(node)

func _on_close_pressed() -> void:
	SoundManager.play_back()
	visible = false
