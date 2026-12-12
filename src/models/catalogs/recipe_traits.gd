class_name RecipeTraits
extends RefCounted
## Rasgo de cada familia de recetas: por eso importa qué se pone en producción.
## [normal, premium]. Claves: streak, time, splash, energy, jackpot, reward,
## hardness, golden.

const FAMILIES: Dictionary = {
	"bear_classic": [{}, {}],
	"ring": [{"streak": 1.0}, {"streak": 2.0}],
	"worm": [{"time": 0.3}, {"time": 0.5}],
	"bottle": [{"splash": 0.25}, {"splash": 0.4}],
	"heart": [{"energy": 0.5}, {"energy": 0.8}],
	"fish": [{"jackpot": 0.05}, {"jackpot": 0.08}],
	"crocodile": [{"reward": 0.2}, {"reward": 0.35}],
	"shark": [{"hardness": -0.15}, {"hardness": -0.25}],
	"dragon": [{"splash": 0.5}, {"splash": 0.7}],
	"unicorn": [{"golden": 0.03}, {"golden": 0.05}],
	"bear_crown": [{"reward": 0.4, "jackpot": 0.05}, {}],
}

static func of(recipe_id: String) -> Dictionary:
	var premium: bool = recipe_id.ends_with("_premium")
	var family: String = recipe_id.trim_suffix("_premium")
	var variants: Array = FAMILIES.get(family, [{}, {}])
	return variants[1 if premium else 0]

static func value(recipe_id: String, key: String) -> float:
	return float(of(recipe_id).get(key, 0.0))

static func describe(recipe_id: String) -> String:
	var trait_data: Dictionary = of(recipe_id)
	var parts: PackedStringArray = []
	for key: String in trait_data:
		var amount: float = trait_data[key]
		match key:
			"streak": parts.append("Racha +%d extra" % int(amount))
			"time": parts.append("+%.1f s al romperla" % amount)
			"splash": parts.append("Salpica a vecinos")
			"energy": parts.append("Recupera %.1f resistencia" % amount)
			"jackpot": parts.append("+%d%% Jackpot" % int(round(amount * 100.0)))
			"reward": parts.append("Paga +%d%%" % int(round(amount * 100.0)))
			"hardness": parts.append("%d%% más blanda" % int(round(-amount * 100.0)))
			"golden": parts.append("+%d%% dorada" % int(round(amount * 100.0)))
	return "Clásica: sin rasgo" if parts.is_empty() else " · ".join(parts)
