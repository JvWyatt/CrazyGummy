class_name UpgradeSpecializations
extends RefCounted
## Catálogo de especializaciones de las mejoras del mercado.
## Cada vez que una mejora alcanza un nivel múltiplo de CHOICE_EVERY (5, 10, 15…) la compra
## ofrece dos especializaciones sorteadas de SU categoría; se elige una y dura todo el negocio.
## Una misma especialización puede repetirse hasta `max_rank` rangos: cada rango suma sus
## `effects` (RunUpgradeMilestone.effects), de modo que la progresión es infinita pero acotada.
##
## Claves de `effects`: las que entiende StatsManager.milestone_sum().
## `parts`: cifras que se muestran ([nombre, signo, cifra por rango, unidad]).
## `text` (opcional): frase del primer rango; {v} = cifra de la primera parte.

const CHOICE_EVERY: int = 5
const OFFER_COUNT: int = 2
const MAX_RANK: int = 5

const SPECS: Array[Dictionary] = [
	# --- Potencia: golpes fuertes, críticos y cadena ---------------------------------
	{"id": "damage_precise", "up": "damage", "title": "Golpe preciso", "icon": "stat_crit_chance", "effects": {"crit_chance": 0.01},
		"parts": [["Crítico", "+", 1, "%"]], "text": "Probabilidad de crítico +{v}%"},
	{"id": "damage_lethal", "up": "damage", "title": "Golpe letal", "icon": "stat_crit_power", "effects": {"crit_mult": 0.1},
		"parts": [["Potencia crítica", "+", 0.1, "×"]], "text": "Potencia crítica +{v}×"},
	{"id": "damage_firm", "up": "damage", "title": "Golpe firme", "icon": "power", "effects": {"damage": 0.03},
		"parts": [["Potencia", "+", 3, "%"]], "text": "Potencia +{v}%"},
	{"id": "damage_splash", "up": "damage", "title": "Rompehuesos", "icon": "stat_crit_power", "effects": {"crit_splash": 0.05},
		"parts": [["Salpicadura", "", 5, "%"]], "text": "Los críticos salpican el {v}% del daño al cubo más cercano"},
	{"id": "damage_impulse", "up": "damage", "title": "Impulso", "icon": "power", "effects": {"impulse": 0.05},
		"parts": [["Impulso", "+", 5, "%"]], "text": "Tras romper un cubo, el siguiente golpe hace +{v}% de daño"},
	{"id": "damage_candy", "up": "damage", "title": "Demoledor", "icon": "stat_candy_break", "effects": {"candy_break": 0.01},
		"parts": [["Romper terrones", "+", 1, "%"]], "text": "Probabilidad de romper terrones +{v}%"},
	# --- Resistencia: aguante, ahorro y recuperación -----------------------------------
	{"id": "energy_reserve", "up": "energy_max", "title": "Reserva", "icon": "energy", "effects": {"energy_max": 0.03},
		"parts": [["Resistencia máxima", "+", 3, "%"]], "text": "Resistencia máxima +{v}%"},
	{"id": "energy_endurance", "up": "energy_max", "title": "Aguante", "icon": "stat_energy_cost", "effects": {"energy_cost": -0.02},
		"parts": [["Coste por golpe", "−", 2, "%"]], "text": "Coste por golpe −{v}%"},
	{"id": "energy_recharge", "up": "energy_max", "title": "Recarga", "icon": "energy", "effects": {"energy_on_break": 0.1},
		"parts": [["Por cubo roto", "+", 0.1, ""]], "text": "+{v} de resistencia por cada cubo roto"},
	{"id": "energy_free", "up": "energy_max", "title": "Sin gasto", "icon": "stat_energy_cost", "effects": {"free_hits": 2},
		"parts": [["Golpes gratis", "", 2, ""]], "text": "Los {v} primeros golpes de cada ronda no cuestan"},
	{"id": "energy_wind", "up": "energy_max", "title": "Segundo aire", "icon": "energy",
		"effects": {"second_wind_threshold": 0.2, "second_wind_heal": 0.15, "second_wind_uses": 1},
		"parts": [["Usos por ronda", "", 1, ""]], "text": "Al bajar del 20% de resistencia recuperas el 15% (1 vez por ronda)"},
	{"id": "energy_soft", "up": "energy_max", "title": "Cubos blandos", "icon": "stat_hardness", "effects": {"hardness": -0.02},
		"parts": [["Dureza de cubos", "−", 2, "%"]], "text": "Dureza de los cubos −{v}%"},
	# --- Suerte: Jackpot y gomitas doradas -------------------------------------------
	{"id": "luck_jackpot", "up": "luck", "title": "Buena estrella", "icon": "stat_jackpot", "effects": {"jackpot": 0.003},
		"parts": [["Jackpot", "+", 0.3, "%"]], "text": "Probabilidad de Jackpot +{v}%"},
	{"id": "luck_prize", "up": "luck", "title": "Gran premio", "icon": "stat_jackpot_prize", "effects": {"jackpot_mult": 0.1},
		"parts": [["Premio Jackpot", "+", 0.1, "×"]], "text": "Premio de Jackpot +{v}×"},
	{"id": "luck_golden", "up": "luck", "title": "Cazador de oro", "icon": "stat_golden", "effects": {"golden": 0.003},
		"parts": [["Doradas", "+", 0.3, "%"]], "text": "Probabilidad de gomita dorada +{v}%"},
	{"id": "luck_fever", "up": "luck", "title": "Fiebre dorada", "icon": "stat_golden", "effects": {"golden_fever_step": 0.002, "golden_fever_cap": 0.01},
		"parts": [["Por dorada", "+", 0.2, "%"]], "text": "Cada dorada rota suma +{v}% de doradas en la ronda (hasta +1%)"},
	{"id": "luck_double", "up": "luck", "title": "Doble o nada", "icon": "stat_jackpot", "effects": {"jackpot_repeat": 0.05},
		"parts": [["Repetir Jackpot", "", 5, "%"]], "text": "Un Jackpot se repite con un {v}% de probabilidad"},
	{"id": "luck_streak", "up": "luck", "title": "Racha feliz", "icon": "streak_flame", "effects": {"streak_bonus": 0.03},
		"parts": [["Racha", "+", 0.03, "×"]], "text": "Multiplicador de racha +{v}×"},
	# --- Ganancias: premios, ahorro y precios ------------------------------------------
	{"id": "money_margin", "up": "money", "title": "Margen", "icon": "money", "effects": {"money": 0.03},
		"parts": [["Ganancias", "+", 3, "%"]], "text": "Ganancias +{v}%"},
	{"id": "money_tip", "up": "money", "title": "Propina", "icon": "stat_reward_max", "effects": {"reward": 0.03},
		"parts": [["Premio por cubo", "+", 3, "%"]], "text": "Premio por cubo +{v}%"},
	{"id": "money_interest", "up": "money", "title": "Ahorrador", "icon": "bag", "effects": {"interest": 0.005, "interest_cap": 0.02},
		"parts": [["Interés diario", "", 0.5, "%"]], "text": "Al cerrar el día ganas un {v}% de interés (tope: 2% de la meta siguiente)"},
	{"id": "money_cheap_upgrades", "up": "money", "title": "Mejoras baratas", "icon": "tab_upgrade", "effects": {"upgrade_price": -0.02},
		"parts": [["Precio de mejoras", "−", 2, "%"]], "text": "Precio de las mejoras −{v}%"},
	{"id": "money_haggle", "up": "money", "title": "Regateador", "icon": "tab_workshop", "effects": {"build_price": -0.02},
		"parts": [["Recetas y armas", "−", 2, "%"]], "text": "Precio de recetas y armas −{v}%"},
	{"id": "money_bonus", "up": "money", "title": "Monopolio", "icon": "bag", "effects": {"bonus_mult": 0.05},
		"parts": [["Bonus", "+", 5, "%"]], "text": "El Bonus (lo que superas de la meta) +{v}%"},
	# --- Ritmo: cubos, tiempo y fluidez ---------------------------------------------------
	{"id": "rate_belt", "up": "launch_rate", "title": "Cinta rápida", "icon": "rate", "effects": {"launch_rate": 0.03},
		"parts": [["Ritmo", "+", 3, "%"]], "text": "Ritmo +{v}%"},
	{"id": "rate_time", "up": "launch_rate", "title": "Tiempo extra", "icon": "time", "effects": {"round_time": 1.0},
		"parts": [["Tiempo", "+", 1, " s"]], "text": "+{v} s por ronda"},
	{"id": "rate_flow", "up": "launch_rate", "title": "Flujo constante", "icon": "streak_flame", "effects": {"streak_bonus": 0.03},
		"parts": [["Racha", "+", 0.03, "×"]], "text": "Multiplicador de racha +{v}×"},
	{"id": "rate_gold", "up": "launch_rate", "title": "Veta dorada", "icon": "stat_golden", "effects": {"golden": 0.003},
		"parts": [["Doradas", "+", 0.3, "%"]], "text": "Probabilidad de gomita dorada +{v}%"},
	{"id": "rate_double", "up": "launch_rate", "title": "Doble turno", "icon": "rate", "effects": {"launch_rate": 0.05, "energy_max": -0.02},
		"parts": [["Ritmo", "+", 5, "%"], ["Resistencia", "−", 2, "%"]], "text": ""},
	{"id": "rate_calm", "up": "launch_rate", "title": "Calma rica", "icon": "money", "effects": {"launch_rate": -0.02, "money": 0.03},
		"parts": [["Ritmo", "−", 2, "%"], ["Ganancias", "+", 3, "%"]], "text": ""},
]

static func is_choice_level(level: int) -> bool:
	return level > 0 and level % CHOICE_EVERY == 0

## Primer nivel de elección estrictamente mayor que `level`.
static func next_choice_level(level: int) -> int:
	return level - level % CHOICE_EVERY + CHOICE_EVERY

static func specs_for(upgrade_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spec: Dictionary in SPECS:
		if spec["up"] == upgrade_id:
			result.append(spec)
	return result

static func find(spec_id: String) -> Dictionary:
	for spec: Dictionary in SPECS:
		if spec["id"] == spec_id:
			return spec
	return {}

static func has_spec(upgrade_id: String, spec_id: String) -> bool:
	var spec: Dictionary = find(spec_id)
	return not spec.is_empty() and spec["up"] == upgrade_id

static func _num(value: float) -> String:
	var text: String = ("%.2f" % value).rstrip("0").rstrip(".")
	return text.replace(".", ",")

static func _part_text(part: Array, rank: int) -> String:
	return "%s%s%s" % [part[1], _num(float(part[2]) * rank), part[3]]

## Texto exacto de la opción para el rango `rank` (1 = primera vez; >1 = «antes → después»).
static func describe(spec: Dictionary, rank: int) -> String:
	var parts: Array = spec["parts"]
	if rank <= 1:
		var text: String = str(spec.get("text", ""))
		if not text.is_empty():
			return text.replace("{v}", _num(float(parts[0][2])))
		var lines: Array[String] = []
		for part: Array in parts:
			lines.append("%s %s" % [part[0], _part_text(part, 1)])
		return ", ".join(lines)
	var changes: Array[String] = []
	for part: Array in parts:
		changes.append("%s: %s → %s" % [part[0], _part_text(part, rank - 1), _part_text(part, rank)])
	return "\n".join(changes)

## Opción lista para mostrar: RunUpgradeMilestone con `level` = rango que se obtendría.
static func make_option(spec: Dictionary, rank: int) -> RunUpgradeMilestone:
	var option := RunUpgradeMilestone.new()
	option.id = str(spec["id"])
	option.level = rank
	option.title = str(spec["title"]) if rank <= 1 else "%s · %s" % [spec["title"], roman(rank)]
	option.desc = describe(spec, rank)
	option.effects = (spec["effects"] as Dictionary).duplicate()
	option.set_meta("icon_key", str(spec["icon"]))
	return option

static func roman(rank: int) -> String:
	return ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"][clampi(rank, 0, 8)]
