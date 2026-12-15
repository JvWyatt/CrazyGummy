extends SceneTree
## Contratos de contenido, filtros y aleatoriedad pura; sin tocar guardados reales.

const Offers = preload("res://src/models/catalogs/shop_offers.gd")
const Days = preload("res://src/models/catalogs/day_orders.gd")
const Icons = preload("res://src/ui/theme/gummy_icons.gd")
const DAILY_KEYS: Array[String] = ["energy_max", "money", "hardness", "time", "candy_free", "golden", "insurance", "target", "launch", "obstacle_interval"]
const BUSINESS_KEYS: Array[String] = ["damage", "energy_max", "money", "jackpot", "jackpot_multiplier", "crit_chance", "launch_rate", "reward_min", "reward_max", "block_hardness", "energy_cost", "tool_price", "recipe_price", "upgrade_price", "order_target", "golden_gummy_chance", "all_prices", "streak_bonus", "candy_break_chance"]
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _signature(effects: Dictionary, include_values: bool = true) -> String:
	var keys: Array = effects.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for key: String in keys:
		parts.append(key + (":" + str(effects[key]) if include_values else ""))
	return "|".join(parts)

func _catalog() -> void:
	var ids: Dictionary = {}
	var signatures: Dictionary = {}
	var axes: Dictionary = {}
	_check(Offers.BOOSTS.size() + Offers.SPECIALTIES.size() >= 60, "Pool de al menos 60 ofertas")
	for pool: Array in [Offers.BOOSTS, Offers.SPECIALTIES]:
		for raw: Dictionary in pool:
			var id: String = raw["id"]
			var offer: Dictionary = Offers.find(id)
			var kind: String = Offers.kind_of(id)
			_check(not ids.has(id), "ID único: " + id)
			ids[id] = true
			_check(offer["price"] > 0.0 and not str(offer["name"]).is_empty() and not str(offer["desc"]).is_empty(), "Oferta completa: " + id)
			_check(Icons.LIBRARY_ICONS.has(Offers.icon_key(id)), "Icono existente explícito: " + id)
			_check(offer["icon_key"] == Offers.icon_key(id), "Icono estable: " + id)
			_check(offer["max_stacks"] == 1 and offer["min_day"] >= 1, "Metadatos seguros: " + id)
			_check(Offers.tags_for(id).has("daily" if kind == "boost" else "business"), "Duración en etiquetas: " + id)
			var effects: Dictionary = {}
			if kind == "boost":
				_check(offer["effects"] is Dictionary, "Contrato boost: " + id)
				effects = offer["effects"]
			else:
				_check(offer["effects"] is Array, "Contrato specialty: " + id)
				for pair: Array in offer["effects"]:
					_check(pair.size() == 2 and not effects.has(pair[0]), "Pareja única: " + id)
					effects[pair[0]] = pair[1]
			for key: String in effects:
				_check(key in (DAILY_KEYS if kind == "boost" else BUSINESS_KEYS), "Efecto consumido: " + id + "/" + key)
				_check(is_finite(float(effects[key])) and float(effects[key]) != 0.0, "Efecto finito no inerte: " + id)
			# Coherencia: toda desventaja va con una ventaja y ninguna característica se contradice.
			var lower_is_better := ["energy_cost", "hardness", "block_hardness", "order_target", "target", "upgrade_price", "recipe_price", "tool_price", "all_prices"]
			var good_count := 0
			var bad_count := 0
			for key: String in effects:
				var improves: bool = (float(effects[key]) < 0.0) == (key in lower_is_better)
				if key == "insurance" or key == "candy_free" or key == "skip_days":
					improves = true
				good_count += 1 if improves else 0
				bad_count += 0 if improves else 1
			_check(good_count >= 1, "Toda oferta tiene alguna ventaja: " + id)
			_check(bad_count == 0 or good_count >= bad_count, "La ventaja compensa la desventaja: " + id)
			_check(not (effects.has("energy_max") and effects.has("energy_cost") and (float(effects["energy_max"]) > 0.0) == (float(effects["energy_cost"]) > 0.0)), "Resistencia y coste por golpe no se contradicen: " + id)
			var signature: String = kind + ":" + _signature(effects)
			_check(not signatures.has(signature), "Combinación no duplicada: " + id)
			signatures[signature] = true
			axes[kind + ":" + _signature(effects, false)] = true
	_check(axes.size() >= 45, "Diversidad: al menos 45 combinaciones de ejes, no magnitudes clonadas")
	for id: String in ["cafe", "propinas", "azucar", "reloj", "guante", "iman", "seguro", "receta_secreta", "turno_doble", "guantes_pesados", "cocina_lenta", "amuleto", "socio"]:
		_check(ids.has(id), "ID anterior conservado: " + id)
	var detached: Dictionary = Offers.find("cafe")
	detached["effects"]["energy_max"] = 100.0
	_check(Offers.find("cafe")["effects"]["energy_max"] == 0.25, "find no expone datos mutables")
	_check(Offers.find("desconocida").is_empty(), "ID inválido no se resuelve")

func _offers() -> void:
	var rng := RandomNumberGenerator.new()
	var mirror := RandomNumberGenerator.new()
	rng.seed = 9821
	mirror.seed = 9821
	for trial: int in 50:
		var result: Array[String] = Offers.roll(4, rng, [])
		_check(result == Offers.roll(4, mirror, []), "Tirada determinista %d" % trial)
		_check(result.size() == 4 and Offers.kind_of(result[0]) == "boost" and Offers.kind_of(result[1]) == "specialty", "Tirada mixta %d" % trial)
		var unique: Dictionary = {}
		for id: String in result:
			unique[id] = true
		_check(unique.size() == result.size(), "Sin duplicados")
	_check(not Offers.is_available("maza_certera", 1) and Offers.is_available("maza_certera", 10), "Filtro real de día")
	_check(not Offers.is_available("cafe", 10, {"cafe": 1}), "Tope de pila")
	_check(not Offers.is_available("nada"), "Desconocida no disponible")
	var all_owned: Dictionary = {}
	for pool: Array in [Offers.BOOSTS, Offers.SPECIALTIES]:
		for offer: Dictionary in pool:
			all_owned[offer["id"]] = 1
	_check(Offers.roll(4, rng, [], 10, all_owned).is_empty(), "Sin candidatos no salta el tope")
	var filtered: Array[String] = Offers.roll(100, rng, [], 1, {}, ["daily", "golden"])
	_check(not filtered.is_empty(), "Filtro de etiquetas encuentra ofertas")
	for id: String in filtered:
		_check(Offers.is_available(id, 1, {}, ["daily", "golden"]), "Fallback mantiene filtros: " + id)
	var previous: Array[String] = Offers.roll(4, rng, [])
	for id: String in Offers.roll(4, rng, previous):
		_check(not id in previous, "Reroll evita tanda anterior")
	_check(Offers.roll(0, rng, []).is_empty(), "Cantidad cero")

func _days() -> void:
	_check(Days.ORDERS.size() >= 24, "Al menos 24 jornadas")
	var ids: Dictionary = {}
	var signatures: Dictionary = {}
	for order: Dictionary in Days.ORDERS:
		var id: String = order["id"]
		_check(not ids.has(id), "Día con ID único: " + id)
		ids[id] = true
		var effects: Dictionary = order["effects"]
		_check(effects.size() >= 2 and effects.size() <= 3, "Dos o tres ejes: " + id)
		var signature: String = _signature(effects)
		_check(not signatures.has(signature), "Día no duplicado: " + id)
		signatures[signature] = true
		for key: String in effects:
			_check(key in DAILY_KEYS and key != "insurance", "Día con efecto consumido: " + id)
	for seed_value: int in [0, 1, -37, 123456, 9223372036854775807]:
		var last: String = ""
		for cycle: int in 4:
			var seen: Dictionary = {}
			for slot: int in Days.ORDERS.size():
				var day: int = (cycle * Days.ORDERS.size() + slot + 1) * Days.EVERY
				var order: Dictionary = Days.for_day(day, seed_value)
				var id: String = order["id"]
				_check(order == Days.for_day(day, seed_value), "Previsión determinista")
				_check(not seen.has(id), "Bolsa sin repetir")
				_check(id != last, "Sin repetición en frontera")
				seen[id] = true
				last = id
				_check(Days.reputation_reward(day) == 1.0, "Recompensa acotada también tarde")
	_check(Days.for_day(0, 3).is_empty() and Days.for_day(1, 3).is_empty() and Days.for_day(-5, 3).is_empty(), "Días ordinarios y negativos sin regla")
	_check(Days.reputation_reward(1) == 0.0, "Sin reputación especial en día ordinario")
	_check(Days.for_day(5, 1) != Days.for_day(5, 2) or Days.for_day(10, 1) != Days.for_day(10, 2), "La semilla cambia el orden")
	var detached: Dictionary = Days.for_day(5, 1)
	detached["effects"].clear()
	_check(not Days.for_day(5, 1)["effects"].is_empty(), "Previsión no expone catálogo mutable")

func _run() -> void:
	_catalog()
	_offers()
	_days()
	print("CONTENT POOLS: %d checks, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)
