class_name ShopOffers
extends RefCounted
## Ofertas rotativas de "Ofertas".
## boost: efecto para el próximo día. specialty: dura todo el negocio y siempre
## trae una contrapartida. (Las mejoras de nivel viven solo en la pestaña Mejoras.)
## price: múltiplo de la meta del próximo día (así siguen importando siempre).

const ART := "res://assets/ui/collection/"

const BOOSTS: Array[Dictionary] = [
	{"id": "cafe", "name": "Café doble", "desc": "Mañana: resistencia +25%", "price": 0.14, "effects": {"energy_max": 0.25}},
	{"id": "propinas", "name": "Frasco de propinas", "desc": "Mañana: ganancias +25%", "price": 0.2, "effects": {"money": 0.25}},
	{"id": "azucar", "name": "Almíbar", "desc": "Mañana: dureza −18%", "price": 0.16, "effects": {"hardness": -0.18}},
	{"id": "reloj", "name": "Reloj de arena", "desc": "Mañana: +8 s", "price": 0.16, "effects": {"time": 8.0}},
	{"id": "guante", "name": "Guante de cocina", "desc": "Mañana: 1 terrón no resta", "price": 0.1, "effects": {"candy_free": 1.0}},
	{"id": "iman", "name": "Imán dorado", "desc": "Mañana: doradas +2 p.p.", "price": 0.2, "effects": {"golden": 0.02}},
	{"id": "seguro", "name": "Seguro de pedido", "desc": "Mañana: basta el 85% de la meta", "price": 0.18, "effects": {"insurance": 0.85}},
	{"id": "merienda", "name": "Merienda de guardia", "desc": "Mañana: resistencia +15%, +4 s", "icon_key": "offer_coffee", "price": 0.16, "effects": {"energy_max": 0.15, "time": 4.0}},
	{"id": "reposo", "name": "Gelatina reposada", "desc": "Mañana: dureza −10%, resistencia +8%", "icon_key": "offer_sugar", "price": 0.15, "effects": {"hardness": -0.1, "energy_max": 0.08}},
	{"id": "vitrina", "name": "Vitrina iluminada", "desc": "Mañana: ganancias +15%, doradas +0,5 p.p.", "icon_key": "offer_tips", "price": 0.18, "effects": {"money": 0.15, "golden": 0.005}},
	{"id": "reparto", "name": "Reparto puntual", "desc": "Mañana: ritmo +15%, +4 s", "icon_key": "rate", "price": 0.16, "effects": {"launch": 0.15, "time": 4.0}},
	{"id": "pasillo", "name": "Pasillo despejado", "desc": "Mañana: intervalo de terrones +25%, +4 s", "icon_key": "offer_mitt", "price": 0.12, "effects": {"obstacle_interval": 0.25, "time": 4.0}},
	{"id": "mostrador", "name": "Mostrador limpio", "desc": "Mañana: intervalo de terrones +20%, ganancias +10%", "icon_key": "offer_pot", "price": 0.14, "effects": {"obstacle_interval": 0.2, "money": 0.1}},
	{"id": "lote_tierno", "name": "Lote tierno", "desc": "Mañana: dureza −10%, ritmo +10%", "icon_key": "offer_sugar", "price": 0.16, "effects": {"hardness": -0.1, "launch": 0.1}},
	{"id": "degustacion", "name": "Degustación", "desc": "Mañana: ganancias +12%, ritmo +10%", "icon_key": "offer_tips", "price": 0.18, "effects": {"money": 0.12, "launch": 0.1}},
	{"id": "faja", "name": "Faja de confitero", "desc": "Mañana: resistencia +12%, 1 terrón no resta", "icon_key": "offer_mitt", "price": 0.12, "effects": {"energy_max": 0.12, "candy_free": 1.0}},
	{"id": "reserva_dorada", "name": "Reserva dorada", "desc": "Mañana: doradas +1 p.p., +4 s", "icon_key": "offer_magnet", "price": 0.16, "effects": {"golden": 0.01, "time": 4.0}},
	{"id": "cuota_ligera", "name": "Cuota ligera", "desc": "Mañana: meta −6%, ganancias +8%", "icon_key": "offer_shield", "price": 0.14, "effects": {"target": -0.06, "money": 0.08}},
	{"id": "margen", "name": "Margen de seguridad", "desc": "Mañana: basta el 90% de la meta, +4 s", "icon_key": "offer_shield", "price": 0.14, "effects": {"insurance": 0.9, "time": 4.0}},
	{"id": "guante_suave", "name": "Guante acolchado", "desc": "Mañana: dureza −8%, 1 terrón no resta", "icon_key": "offer_mitt", "price": 0.14, "effects": {"hardness": -0.08, "candy_free": 1.0}},
	{"id": "ruta_segura", "name": "Ruta segura", "desc": "Mañana: ritmo +10%, intervalo de terrones +20%", "icon_key": "rate", "price": 0.14, "effects": {"launch": 0.1, "obstacle_interval": 0.2}},
	{"id": "almibar_oro", "name": "Almíbar de oro", "desc": "Mañana: dureza −8%, doradas +1 p.p.", "icon_key": "offer_magnet", "price": 0.16, "effects": {"hardness": -0.08, "golden": 0.01}},
	{"id": "turno_calmado", "name": "Turno calmado", "desc": "Mañana: +6 s, ritmo −8%, resistencia +12%", "icon_key": "time", "price": 0.14, "effects": {"time": 6.0, "launch": -0.08, "energy_max": 0.12}},
	{"id": "venta_relampago", "name": "Venta relámpago", "desc": "Mañana: ganancias +20%, ritmo +18%, −5 s", "icon_key": "offer_tips", "price": 0.2, "effects": {"money": 0.2, "launch": 0.18, "time": -5.0}},
	{"id": "lote_rustico", "name": "Lote rústico", "desc": "Mañana: dureza +12%, ganancias +20%, resistencia +8%", "icon_key": "offer_pot", "price": 0.16, "effects": {"hardness": 0.12, "money": 0.2, "energy_max": 0.08}},
	{"id": "festival", "name": "Kit de festival", "desc": "Mañana: ritmo +15%, resistencia +10%, 1 terrón no resta", "icon_key": "offer_coffee", "price": 0.2, "effects": {"launch": 0.15, "energy_max": 0.1, "candy_free": 1.0}},
	{"id": "limpieza_oro", "name": "Paño dorado", "desc": "Mañana: doradas +1 p.p., intervalo de terrones +25%", "icon_key": "offer_magnet", "price": 0.16, "effects": {"golden": 0.01, "obstacle_interval": 0.25}},
	{"id": "descanso_pagado", "name": "Descanso pagado", "desc": "Mañana: resistencia +15%, ganancias +10%", "icon_key": "offer_coffee", "price": 0.16, "effects": {"energy_max": 0.15, "money": 0.1}},
	{"id": "paciencia", "name": "Cocción paciente", "desc": "Mañana: +6 s, dureza −8%", "icon_key": "offer_pot", "price": 0.16, "effects": {"time": 6.0, "hardness": -0.08}},
	{"id": "pedido_cubierto", "name": "Pedido cubierto", "desc": "Mañana: basta el 90% de la meta, 1 terrón no resta", "icon_key": "offer_shield", "price": 0.14, "effects": {"insurance": 0.9, "candy_free": 1.0}},
	{"id": "cuota_oro", "name": "Cuota dorada", "desc": "Mañana: meta −5%, doradas +0,5 p.p.", "icon_key": "offer_magnet", "price": 0.14, "effects": {"target": -0.05, "golden": 0.005}},
	{"id": "bolsa_emergencia", "name": "Bolsa de emergencia", "desc": "Mañana: meta −5%, resistencia +8%, +4 s", "icon_key": "offer_shield", "price": 0.18, "effects": {"target": -0.05, "energy_max": 0.08, "time": 4.0}},
]

const SPECIALTIES: Array[Dictionary] = [
	{"id": "receta_secreta", "name": "Receta secreta", "desc": "Ganancias +18%, dureza +8%", "price": 0.85, "effects": [["money", 0.18], ["block_hardness", 0.08]]},
	{"id": "turno_doble", "name": "Turno doble", "desc": "Ritmo +20%, coste por golpe +8%", "price": 0.75, "effects": [["launch_rate", 0.2], ["energy_cost", 0.08]]},
	{"id": "guantes_pesados", "name": "Guantes pesados", "desc": "Potencia +18%, resistencia −8%", "price": 0.8, "effects": [["damage", 0.18], ["energy_max", -0.08]]},
	{"id": "cocina_lenta", "name": "Cocina lenta", "desc": "Resistencia +20%, ritmo −8%", "price": 0.75, "effects": [["energy_max", 0.2], ["launch_rate", -0.08]]},
	{"id": "amuleto", "name": "Amuleto de la suerte", "desc": "Jackpot +3 p.p., premio Jackpot +0,25×", "price": 0.4, "effects": [["jackpot", 0.03], ["jackpot_multiplier", 0.25]]},
	{"id": "socio", "name": "Socio exigente", "desc": "Ganancias +20%, meta +10%", "price": 0.8, "effects": [["money", 0.2], ["order_target", 0.1]]},
	{"id": "filo_fino", "name": "Filo fino", "desc": "Potencia +12%, crítico +4 p.p., coste por golpe +5%", "icon_key": "power", "price": 0.7, "effects": [["damage", 0.12], ["crit_chance", 0.04], ["energy_cost", 0.05]]},
	{"id": "mesa_firme", "name": "Mesa firme", "desc": "Dureza −12%, ritmo −6%", "icon_key": "offer_pot", "price": 0.65, "effects": [["block_hardness", -0.12], ["launch_rate", -0.06]]},
	{"id": "horno_rapido", "name": "Horno rápido", "desc": "Ritmo +12%, dureza +6%", "icon_key": "rate", "price": 0.6, "effects": [["launch_rate", 0.12], ["block_hardness", 0.06]]},
	{"id": "proveedor_local", "name": "Proveedor local", "desc": "Recetas −15%, ganancias −5%", "icon_key": "offer_handshake", "price": 0.45, "effects": [["recipe_price", -0.15], ["money", -0.05]]},
	{"id": "taller_vecino", "name": "Taller vecino", "desc": "Herramientas −15%, ritmo −5%", "icon_key": "power", "price": 0.45, "effects": [["tool_price", -0.15], ["launch_rate", -0.05]]},
	{"id": "curso_intensivo", "name": "Curso intensivo", "desc": "Mejoras −12%, resistencia −8%", "icon_key": "offer_scroll", "price": 0.6, "effects": [["upgrade_price", -0.12], ["energy_max", -0.08]]},
	{"id": "compras_conjuntas", "name": "Compras conjuntas", "desc": "Precios −10%, meta +10%", "icon_key": "offer_handshake", "price": 0.7, "effects": [["all_prices", -0.1], ["order_target", 0.1]]},
	{"id": "receta_regular", "name": "Receta regular", "desc": "Recompensa mínima +35%, recompensa máxima −5%", "icon_key": "offer_scroll", "price": 0.6, "effects": [["reward_min", 0.35], ["reward_max", -0.05]]},
	{"id": "lote_sorpresa", "name": "Lote sorpresa", "desc": "Recompensa máxima +15%, recompensa mínima −5%", "icon_key": "offer_amulet", "price": 0.65, "effects": [["reward_max", 0.15], ["reward_min", -0.05]]},
	{"id": "punteria_paciente", "name": "Puntería paciente", "desc": "Crítico +8 p.p., resistencia −5%", "icon_key": "perk_crit", "price": 0.45, "effects": [["crit_chance", 0.08], ["energy_max", -0.05]]},
	{"id": "suerte_sobria", "name": "Suerte sobria", "desc": "Jackpot +5 p.p., premio Jackpot −0,1×", "icon_key": "offer_amulet", "price": 0.45, "effects": [["jackpot", 0.05], ["jackpot_multiplier", -0.1]]},
	{"id": "premio_selecto", "name": "Premio selecto", "desc": "Premio Jackpot +0,4×, ganancias −3%", "icon_key": "offer_amulet", "price": 0.6, "effects": [["jackpot_multiplier", 0.4], ["money", -0.03]]},
	{"id": "cadena_lenta", "name": "Cadena lenta", "desc": "Racha +0,2×, ritmo −5%", "icon_key": "streak_flame", "price": 0.7, "effects": [["streak_bonus", 0.2], ["launch_rate", -0.05]]},
	{"id": "rompedor_cauto", "name": "Rompedor cauto", "desc": "Romper terrones +15 p.p., potencia −4%", "icon_key": "offer_mitt", "price": 0.45, "effects": [["candy_break_chance", 0.15], ["damage", -0.04]]},
	{"id": "oro_pesado", "name": "Oro pesado", "desc": "Doradas +2 p.p., dureza +8%", "icon_key": "offer_magnet", "price": 0.6, "effects": [["golden_gummy_chance", 0.02], ["block_hardness", 0.08]]},
	{"id": "guantes_ligeros", "name": "Guantes ligeros", "desc": "Coste por golpe −12%, potencia −5%", "icon_key": "offer_mitt", "price": 0.7, "effects": [["energy_cost", -0.12], ["damage", -0.05]]},
	{"id": "delantal_amplio", "name": "Delantal amplio", "desc": "Resistencia +18%, coste por golpe +6%", "icon_key": "energy", "price": 0.75, "effects": [["energy_max", 0.18], ["energy_cost", 0.06]]},
	{"id": "ventas_premium", "name": "Ventas selectas", "desc": "Ganancias +15%, ritmo −5%", "icon_key": "offer_tips", "price": 0.8, "effects": [["money", 0.15], ["launch_rate", -0.05]]},
	{"id": "cuota_estable", "name": "Cuota estable", "desc": "Meta −8%, ganancias −3%", "icon_key": "offer_shield", "price": 0.35, "effects": [["order_target", -0.08], ["money", -0.03]]},
	{"id": "molde_flexible", "name": "Molde flexible", "desc": "Dureza −10%, recompensa máxima −5%", "icon_key": "offer_sugar", "price": 0.65, "effects": [["block_hardness", -0.1], ["reward_max", -0.05]]},
	{"id": "maza_certera", "name": "Maza certera", "desc": "Potencia +12%, crítico +3 p.p., ritmo −6%", "icon_key": "power", "price": 0.85, "effects": [["damage", 0.12], ["crit_chance", 0.03], ["launch_rate", -0.06]]},
	{"id": "escaparate_oro", "name": "Escaparate de oro", "desc": "Doradas +1 p.p., ganancias +10%, meta +8%", "icon_key": "offer_magnet", "price": 0.7, "effects": [["golden_gummy_chance", 0.01], ["money", 0.1], ["order_target", 0.08]]},
	{"id": "ritmo_economico", "name": "Ritmo económico", "desc": "Ritmo +10%, coste por golpe −6%, recompensa máxima −5%", "icon_key": "rate", "price": 0.55, "effects": [["launch_rate", 0.1], ["energy_cost", -0.06], ["reward_max", -0.05]]},
	{"id": "cadena_segura", "name": "Cadena asegurada", "desc": "Racha +0,1×, romper terrones +8 p.p., meta +6%", "icon_key": "streak_flame", "price": 0.55, "effects": [["streak_bonus", 0.1], ["candy_break_chance", 0.08], ["order_target", 0.06]]},
	{"id": "contrato_taller", "name": "Contrato de taller", "desc": "Herramientas −12%, potencia +8%, meta +8%", "icon_key": "offer_handshake", "price": 0.7, "effects": [["tool_price", -0.12], ["damage", 0.08], ["order_target", 0.08]]},
	{"id": "cocina_artesana", "name": "Cocina artesana", "desc": "Recompensa mínima +25%, dureza −8%, ritmo −8%", "icon_key": "offer_pot", "price": 0.7, "effects": [["reward_min", 0.25], ["block_hardness", -0.08], ["launch_rate", -0.08]]},
]

## Ofertas raras de calendario: saltan días enteros (sin jugarlos, sin meta, sin reputación).
## Solo aparecen con la ventaja de prestigio «Calendario de feriados» (GameManager decide cuándo).
const HOLIDAYS: Array[Dictionary] = [
	{"id": "dia_libre", "name": "Día libre", "desc": "Salta 1 día", "icon_key": "time", "price": 1.5, "min_day": 8, "effects": {"skip_days": 1.0}},
	{"id": "feriado", "name": "Feriado", "desc": "Salta 2 días", "icon_key": "tab_cart", "price": 2.8, "min_day": 8, "effects": {"skip_days": 2.0}},
	{"id": "vacaciones", "name": "Vacaciones", "desc": "Salta 3 días", "icon_key": "prize", "price": 4.0, "min_day": 8, "effects": {"skip_days": 3.0}},
]

const ICONS: Dictionary = {
	"cafe": "offer_coffee", "propinas": "offer_tips", "azucar": "offer_sugar", "reloj": "time", "guante": "offer_mitt",
	"iman": "offer_magnet", "seguro": "offer_shield", "receta_secreta": "offer_scroll", "turno_doble": "time",
	"guantes_pesados": "power", "cocina_lenta": "offer_pot", "amuleto": "offer_amulet", "socio": "offer_handshake",
}

## Fases suaves, sin cerrar el pool inicial ni cambiar IDs ya guardados.
const MIN_DAYS: Dictionary = {
	"festival": 5, "venta_relampago": 5, "lote_rustico": 5,
	"limpieza_oro": 5, "cuota_oro": 5, "bolsa_emergencia": 5,
	"escaparate_oro": 10, "cadena_segura": 10, "maza_certera": 10,
	"contrato_taller": 5, "ritmo_economico": 5, "cocina_artesana": 5,
}

static func find(offer_id: String) -> Dictionary:
	for pool: Array in [BOOSTS, SPECIALTIES, HOLIDAYS]:
		for offer: Dictionary in pool:
			if offer["id"] == offer_id:
				var result: Dictionary = offer.duplicate(true)
				result["icon_key"] = icon_key(offer_id)
				result["min_day"] = int(offer.get("min_day", MIN_DAYS.get(offer_id, 1)))
				result["max_stacks"] = int(offer.get("max_stacks", 1))
				result["tags"] = tags_for(offer_id)
				return result
	return {}

static func kind_of(offer_id: String) -> String:
	for offer: Dictionary in BOOSTS:
		if offer["id"] == offer_id:
			return "boost"
	for offer: Dictionary in HOLIDAYS:
		if offer["id"] == offer_id:
			return "holiday"
	return "specialty"

static func icon_key(offer_id: String) -> String:
	for pool: Array in [BOOSTS, SPECIALTIES, HOLIDAYS]:
		for offer: Dictionary in pool:
			if offer["id"] == offer_id and offer.has("icon_key"):
				return str(offer["icon_key"])
	return str(ICONS.get(offer_id, "money"))

## Etiquetas mecánicas, no nombres de presentación. No dependen de find().
static func tags_for(offer_id: String) -> Array[String]:
	for pool: Array in [BOOSTS, SPECIALTIES, HOLIDAYS]:
		for offer: Dictionary in pool:
			if offer["id"] != offer_id:
				continue
			var tags: Array[String] = ["daily" if pool == BOOSTS else ("holiday" if pool == HOLIDAYS else "business")]
			if offer["effects"] is Dictionary:
				for key: String in offer["effects"]:
					tags.append(key)
			else:
				for effect: Array in offer["effects"]:
					tags.append(str(effect[0]))
			return tags
	return []

## owned cuenta compras por ID: diarias pendientes o especialidades del negocio.
## day=0 conserva el acceso al catálogo completo de las llamadas antiguas.
static func is_available(offer_id: String, day: int = 0, owned: Dictionary = {}, required_tags: Array = []) -> bool:
	var offer: Dictionary = find(offer_id)
	if offer.is_empty() or (day > 0 and day < int(offer["min_day"])):
		return false
	if int(owned.get(offer_id, 0)) >= int(offer["max_stacks"]):
		return false
	for tag: String in required_tags:
		if not tag in offer["tags"]:
			return false
	return true

## La exclusión de la tanda previa es blanda; día, etiquetas y topes son estrictos.
## Incluye ambas duraciones si hay candidatos. Nunca duplica IDs ni rellena con inválidos.
static func roll(count: int, rng: RandomNumberGenerator, excluded: Array, day: int = 0, owned: Dictionary = {}, required_tags: Array = []) -> Array[String]:
	var boosts: Array[String] = []
	var investments: Array[String] = []
	for offer: Dictionary in BOOSTS:
		if is_available(offer["id"], day, owned, required_tags):
			boosts.append(offer["id"])
	for offer: Dictionary in SPECIALTIES:
		if is_available(offer["id"], day, owned, required_tags):
			investments.append(offer["id"])
	var result: Array[String] = []
	var pools: Array = [boosts, investments]
	for index in count:
		var pool: Array[String] = pools[index] if index < 2 else (boosts if rng.randf() < 0.5 else investments)
		var candidates: Array = pool.filter(func(id: String) -> bool: return not id in excluded and not id in result)
		if candidates.is_empty():
			candidates = pool.filter(func(id: String) -> bool: return not id in result)
		if candidates.is_empty():
			candidates = (boosts + investments).filter(func(id: String) -> bool: return not id in excluded and not id in result)
		if candidates.is_empty():
			candidates = (boosts + investments).filter(func(id: String) -> bool: return not id in result)
		if not candidates.is_empty():
			result.append(candidates[rng.randi() % candidates.size()])
	return result
