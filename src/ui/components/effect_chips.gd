class_name EffectChips
extends RefCounted
## Fichas visuales (icono + cifra en verde o rojo) para explicar un efecto sin frases.
## Traduce el diccionario `effects` de un RunUpgradeMilestone, o un cambio «antes → después»,
## a pequeñas píldoras. Solo presenta datos: no calcula nada del juego.

const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const GOOD := Color("#7cf0a2")
const BAD := Color("#ff8a8a")
const NEUTRAL := Color("#ffe08a")

# clave de efecto -> [icono, formato, ¿es bueno que suba?]
# formatos: pct (±20%), pp (puntos porcentuales: ±3%), abs (±0.5), secs (+8 s), times (×1.5), ratio (1/5), count (×2)
const KEYS: Dictionary = {
	"damage": ["power", "pct", true], "energy_cost": ["stat_energy_cost", "pct", false], "energy_max": ["energy", "pct", true],
	"launch_rate": ["rate", "pct", true], "money": ["money", "pct", true], "reward": ["stat_reward_max", "pct", true],
	"golden": ["stat_golden", "pp", true], "jackpot": ["stat_jackpot", "pp", true], "jackpot_mult": ["stat_jackpot_prize", "abs", true],
	"crit_chance": ["stat_crit_chance", "pp", true], "crit_mult": ["stat_crit_power", "abs", true],
	"hardness": ["stat_hardness", "pct", false], "candy_break": ["stat_candy_break", "pp", true], "streak_bonus": ["streak_flame", "abs", true],
	"upgrade_price": ["tab_upgrade", "pct", false], "build_price": ["tab_workshop", "pct", false], "round_time": ["time", "secs", true],
	"interest": ["bag", "pp", true], "loyal_step": ["medal_gold", "pp", true], "crit_splash": ["stat_crit_power", "pct", true],
	"burst_every": ["stat_crit_chance", "ratio", true], "second_wind_heal": ["energy", "pct", true], "energy_on_break": ["energy", "abs", true],
	"free_hits": ["stat_energy_cost", "count", true], "golden_fever_step": ["stat_golden", "pp", true], "jackpot_repeat": ["stat_jackpot", "pct", true],
	"clover_first": ["stat_golden", "count", true], "bonus_mult": ["bag", "times1", true], "rush_mult": ["time", "times1", true],
	"skip_days": ["time", "days", true], "time": ["time", "secs", true], "candy_free": ["stat_candy_break", "count", true], "insurance": ["medal_gold", "plain", true],
	"block_hardness": ["stat_hardness", "pct", false], "jackpot_multiplier": ["stat_jackpot_prize", "abs", true], "order_target": ["medal_gold", "pct", false],
	"premium_every": ["stat_reward_max", "ratio", true], "golden_line_every": ["stat_golden", "ratio", true], "impulse": ["power", "pct", true],
}
## Parámetros de apoyo que no se muestran como ficha propia.
const HIDDEN: Array[String] = ["second_wind_threshold", "second_wind_uses", "interest_cap", "loyal_cap", "loyal_surplus", "golden_fever_cap", "rush_seconds"]

static func _signed(value: float, decimals: int = 0) -> String:
	var body: String = ("%." + str(decimals) + "f") % absf(value)
	return ("+" if value >= 0.0 else "−") + body

## Fichas de un diccionario de efectos: [{"icon": String, "text": String, "tone": Color}].
static func from_effects(effects: Dictionary) -> Array[Dictionary]:
	var chips: Array[Dictionary] = []
	for key: String in effects:
		if key in HIDDEN or not KEYS.has(key):
			continue
		var info: Array = KEYS[key]
		var value: float = float(effects[key])
		var text: String = ""
		match str(info[1]):
			"pct": text = _signed(value * 100.0) + "%"
			"pp": text = _signed_percent(value)
			"abs": text = _signed(value, 1 if absf(value) < 1.0 and absf(value * 10.0 - roundf(value * 10.0)) < 0.001 else 2)
			"secs": text = _signed(value) + " s"
			"times1": text = "×%s" % UiTheme.format_stat(1.0 + value)
			"ratio": text = "1/%d" % int(value)
			"count": text = "×%d" % int(value)
			"days": text = "+%d d" % int(value)
			"plain": text = "%d%%" % int(round(value * 100.0))
		var good: bool = (value >= 0.0) == bool(info[2]) or str(info[1]) in ["ratio", "count", "times1"]
		chips.append({"icon": str(info[0]), "text": text, "tone": GOOD if good else BAD, "help": ShopHelpText.describe(key, text)})
	return chips

## Fichas de una oferta del mercado: `effects` es un diccionario (ayudas) o una lista de pares [clave, valor] (especialidades).
static func from_offer_effects(effects: Variant) -> Array[Dictionary]:
	var merged: Dictionary = {}
	if effects is Dictionary:
		merged = effects
	elif effects is Array:
		for pair: Array in effects:
			merged[str(pair[0])] = float(pair[1])
	return from_effects(merged)

## Fichas de los rasgos de una receta (RecipeTraits.of).
static func from_recipe_traits(trait_data: Dictionary) -> Array[Dictionary]:
	var chips: Array[Dictionary] = []
	for key: String in trait_data:
		var amount: float = float(trait_data[key])
		var previous_count: int = chips.size()
		match key:
			"streak": chips.append({"icon": "streak_flame", "text": "+%d" % int(amount), "tone": GOOD})
			"time": chips.append({"icon": "time", "text": "+%s s" % UiTheme.format_stat(amount), "tone": GOOD})
			"splash": chips.append({"icon": "stat_crit_power", "text": "Área", "tone": GOOD})
			"energy": chips.append({"icon": "energy", "text": "+%s" % UiTheme.format_stat(amount), "tone": GOOD})
			"jackpot": chips.append({"icon": "stat_jackpot", "text": _signed_percent(amount), "tone": GOOD})
			"reward": chips.append({"icon": "stat_reward_max", "text": _signed(amount * 100.0) + "%", "tone": GOOD})
			"hardness": chips.append({"icon": "stat_hardness", "text": _signed(amount * 100.0) + "%", "tone": GOOD if amount < 0.0 else BAD})
			"golden": chips.append({"icon": "stat_golden", "text": _signed_percent(amount), "tone": GOOD})
		if chips.size() > previous_count:
			var trait_entry: Array = ShopHelpText.RECIPE.get(key, ["", ""])
			var trait_value: String = str(chips[-1]["text"])
			chips[-1]["help"] = "%s%s: %s." % [trait_entry[0], "" if trait_value == "Área" else " " + trait_value, trait_entry[1]]
	return chips

## No redondear +0,5 puntos de probabilidad a +1% o +0% en la ayuda.
static func _signed_percent(value: float) -> String:
	var percent: float = value * 100.0
	return _signed(percent, 0 if is_equal_approx(percent, roundf(percent)) else 1) + "%"

## Una ficha: píldora oscura con el icono a la izquierda y la cifra coloreada.
static func make_chip(icon_key: String, text: String, tone: Color = NEUTRAL, icon_size: float = 26.0, font_variation: StringName = &"HudSmall", help_text: String = "") -> Control:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.04, 0.18, 0.85)
	style.border_color = Color(tone, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 4.0
	style.content_margin_right = 10.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	chip.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var picture := TextureRect.new()
	picture.texture = ICONS.texture(icon_key)
	picture.custom_minimum_size = Vector2(icon_size, icon_size)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var label := Label.new()
	label.text = text
	label.theme_type_variation = font_variation
	label.add_theme_color_override("font_color", tone)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	ShopIconHelp.bind(chip, help_text if not help_text.is_empty() else ShopHelpText.icon_with_value(icon_key, text))
	return chip

## Vacía `container` y la llena con las fichas dadas ({"icon", "text", "tone"}).
static func fill(container: Container, chips: Array, icon_size: float = 26.0) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	for entry: Dictionary in chips:
		container.add_child(make_chip(str(entry["icon"]), str(entry["text"]), entry.get("tone", NEUTRAL), icon_size, &"HudSmall", str(entry.get("help", ""))))
