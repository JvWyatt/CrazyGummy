class_name ShopHelpText
extends RefCounted
## Ayudas de una sola frase: «Característica +cantidad: consecuencia». La consecuencia depende del
## signo (más o menos), para que nunca contradiga la cifra mostrada.

const MAX_LENGTH := 100

## clave -> [característica, consecuencia si sube, consecuencia si baja]
const STATS: Dictionary = {
	"damage": ["Potencia", "más daño por golpe", "menos daño por golpe"],
	"energy_max": ["Resistencia", "más golpes por día", "menos golpes por día"],
	"energy_cost": ["Coste por golpe", "gastas más resistencia por golpe", "gastas menos resistencia por golpe"],
	"launch_rate": ["Ritmo", "aparecen más cubos", "aparecen menos cubos"],
	"money": ["Ganancias", "ganas más por cada gomita", "ganas menos por cada gomita"],
	"reward": ["Recompensa", "los cubos pagan más", "los cubos pagan menos"],
	"golden": ["Doradas", "más gomitas doradas", "menos gomitas doradas"],
	"jackpot": ["Jackpot", "más Jackpots", "menos Jackpots"],
	"jackpot_mult": ["Premio Jackpot", "cada Jackpot paga más", "cada Jackpot paga menos"],
	"crit_chance": ["Crítico", "más golpes críticos", "menos golpes críticos"],
	"crit_mult": ["Potencia crítica", "críticos más fuertes", "críticos más débiles"],
	"hardness": ["Dureza", "cubos más duros", "cubos más blandos"],
	"candy_break": ["Romper terrones", "rompes más terrones sin penalización", "rompes menos terrones"],
	"streak_bonus": ["Racha", "la racha multiplica más", "la racha multiplica menos"],
	"upgrade_price": ["Precio de mejoras", "mejoras más caras", "mejoras más baratas"],
	"build_price": ["Precio de recetas y armas", "más caras", "más baratas"],
	"round_time": ["Tiempo", "más segundos por día", "menos segundos por día"],
	"interest": ["Interés", "más dinero al cerrar el día", "menos dinero al cerrar el día"],
	"loyal_step": ["Fidelidad", "las ganancias crecen más", "las ganancias crecen menos"],
	"crit_splash": ["Salpicadura crítica", "los críticos dañan al cubo cercano", "los críticos dañan menos al cubo cercano"],
	"burst_every": ["Golpe especial", "se activa cada cierto número de golpes", "se activa cada cierto número de golpes"],
	"second_wind_heal": ["Segundo aire", "recuperas resistencia al quedarte baja", "recuperas menos resistencia"],
	"energy_on_break": ["Recarga", "recuperas resistencia al romper un cubo", "recuperas menos resistencia al romper"],
	"free_hits": ["Golpes gratis", "los primeros golpes del día no gastan", "los primeros golpes del día no gastan"],
	"golden_fever_step": ["Fiebre dorada", "cada dorada aumenta la siguiente", "cada dorada aumenta menos la siguiente"],
	"jackpot_repeat": ["Doble Jackpot", "opción de repetir el premio", "menos opción de repetir el premio"],
	"clover_first": ["Suerte inicial", "beneficio en los primeros cubos del día", "beneficio en los primeros cubos del día"],
	"bonus_mult": ["Bonus", "más dinero por superar la meta", "menos dinero por superar la meta"],
	"rush_mult": ["Impulso", "multiplica el beneficio unos segundos", "multiplica el beneficio unos segundos"],
	"skip_days": ["Días libres", "saltas días sin jugarlos ni ganar reputación", "saltas días sin jugarlos ni ganar reputación"],
	"candy_free": ["Terrones protegidos", "los primeros terrones no restan resistencia", "los primeros terrones no restan resistencia"],
	"insurance": ["Seguro de meta", "basta esa parte de la meta para completar el día", "basta esa parte de la meta para completar el día"],
	"order_target": ["Meta diaria", "necesitas más dinero para superar el día", "necesitas menos dinero para superar el día"],
	"premium_every": ["Producción especial", "se activa cada cierto número de cubos", "se activa cada cierto número de cubos"],
	"golden_line_every": ["Serie dorada", "aparece una dorada cada cierto número de cubos", "aparece una dorada cada cierto número de cubos"],
	"impulse": ["Impulso", "el golpe tras romper un cubo hace más daño", "el golpe tras romper un cubo hace menos daño"],
	"recipe_price": ["Precio de recetas", "recetas más caras", "recetas más baratas"],
	"tool_price": ["Precio de herramientas", "herramientas más caras", "herramientas más baratas"],
	"all_prices": ["Precios del mercado", "todo cuesta más", "todo cuesta menos"],
	"reward_min": ["Recompensa mínima", "suben los premios pequeños", "bajan los premios pequeños"],
	"reward_max": ["Recompensa máxima", "suben los premios grandes", "bajan los premios grandes"],
	"obstacle_interval": ["Intervalo de terrones", "terrones más espaciados", "terrones más seguidos"],
}
const ALIASES: Dictionary = {"block_hardness": "hardness", "jackpot_multiplier": "jackpot_mult", "time": "round_time", "launch": "launch_rate", "target": "order_target", "candy_break_chance": "candy_break", "golden_gummy_chance": "golden"}
## Icono -> característica que representa.
const ICON_EFFECTS: Dictionary = {"power": "damage", "energy": "energy_max", "rate": "launch_rate", "luck": "jackpot", "money": "money", "stat_hardness": "hardness", "stat_energy_cost": "energy_cost", "stat_jackpot": "jackpot", "stat_golden": "golden", "stat_crit_chance": "crit_chance", "stat_crit_power": "crit_mult", "stat_reward_max": "reward", "stat_jackpot_prize": "jackpot_mult", "stat_candy_break": "candy_break", "streak_flame": "streak_bonus", "time": "round_time", "tab_upgrade": "upgrade_price", "tab_workshop": "build_price"}
const RECIPE: Dictionary = {
	"streak": ["Racha extra", "al romperlo suma más a tu racha"],
	"time": ["Tiempo extra", "al romperlo ganas segundos"],
	"splash": ["Salpicadura", "al romperlo daña a los cubos vecinos"],
	"energy": ["Recarga", "al romperlo recuperas resistencia"],
	"jackpot": ["Jackpot", "más opciones de premio multiplicado"],
	"reward": ["Premio", "este cubo paga más al romperse"],
	"hardness": ["Dureza", "este cubo se rompe con menos golpes"],
	"golden": ["Doradas", "más opciones de gomita dorada"],
}
const PERMANENT_EFFECTS: Dictionary = {"experience": "damage", "expert_hand": "energy_max", "good_provider": "money", "good_fortune": "jackpot", "launch_speed": "launch_rate"}

static func is_negative(value_text: String) -> bool:
	return value_text.begins_with("−") or value_text.begins_with("-")

## «Resistencia +15%: más golpes por día.» La consecuencia sigue el signo de la cifra.
static func describe(key: String, value_text: String) -> String:
	var entry: Array = STATS.get(ALIASES.get(key, key), [])
	if entry.is_empty():
		return ""
	var phrase: String = entry[2] if is_negative(value_text) else entry[1]
	return "%s %s: %s." % [entry[0], value_text, phrase]

## Característica de un icono, sin cifra («Potencia: más daño por golpe.»).
static func icon(key: String) -> String:
	if key == "luck":
		return "Suerte: más opciones de Jackpot y de doradas."
	var stat: String = str(ICON_EFFECTS.get(key, key.trim_prefix("stat_")))
	var entry: Array = STATS.get(ALIASES.get(stat, stat), [])
	return "" if entry.is_empty() else "%s: %s." % [entry[0], entry[1]]

## Cifra por defecto de un icono + su cantidad.
static func icon_with_value(key: String, value_text: String) -> String:
	var stat: String = str(ICON_EFFECTS.get(key, key.trim_prefix("stat_")))
	var text := describe(stat, value_text)
	return text if not text.is_empty() else icon(key)

## «5.0 → 6.0» -> «+1.0»; conserva prefijo ($) y sufijo (%).
static func delta(change: String) -> String:
	var parts := change.split("→")
	if parts.size() != 2:
		return change
	var regex := RegEx.create_from_string("-?[0-9]+(\\.[0-9]+)?")
	var before := regex.search(parts[0])
	var after := regex.search(parts[1])
	if before == null or after == null:
		return change
	var decimals: int = maxi(_decimals(before.get_string()), _decimals(after.get_string()))
	var difference: float = float(after.get_string()) - float(before.get_string())
	var prefix: String = parts[1].substr(0, after.get_start()).strip_edges()
	var suffix: String = parts[1].substr(after.get_end()).strip_edges()
	var number: String = ("%." + str(decimals) + "f") % absf(difference)
	return ("−" if difference < 0.0 else "+") + prefix + number + suffix

static func _decimals(number: String) -> int:
	var dot := number.find(".")
	return 0 if dot < 0 else number.length() - dot - 1

## Garantiza una ayuda corta: una línea y un límite de caracteres.
static func brief(text: String) -> String:
	var line := text.strip_edges().get_slice("\n", 0)
	if line.length() > MAX_LENGTH:
		line = line.substr(0, MAX_LENGTH - 1).strip_edges() + "…"
	return line
