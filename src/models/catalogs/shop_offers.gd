class_name ShopOffers
extends RefCounted
## Ofertas rotativas de "Ofertas".
## boost: efecto para el próximo día. specialty: dura todo el negocio y siempre
## trae una contrapartida. upgrade: un nivel de mejora rebajado.
## price: múltiplo de la meta del próximo día (así siguen importando siempre).

const ART := "res://assets/ui/collection/"
const UPGRADE_DISCOUNT: float = 0.6

const BOOSTS: Array[Dictionary] = [
	{"id": "cafe", "name": "Café doble", "desc": "+35% de resistencia mañana", "price": 0.35, "effects": {"energy_max": 0.35}},
	{"id": "propinas", "name": "Frasco de propinas", "desc": "+40% de ganancias mañana", "price": 0.4, "effects": {"money": 0.4}},
	{"id": "azucar", "name": "Terrón de azúcar", "desc": "Cubos 25% más blandos mañana", "price": 0.35, "effects": {"hardness": -0.25}},
	{"id": "reloj", "name": "Reloj de arena", "desc": "+15 segundos mañana", "price": 0.25, "effects": {"time": 15.0}},
	{"id": "guante", "name": "Guante de cocina", "desc": "Mañana, 2 caramelos no restan", "price": 0.2, "effects": {"candy_free": 2.0}},
	{"id": "iman", "name": "Imán dorado", "desc": "+6% de gomitas doradas mañana", "price": 0.45, "effects": {"golden": 0.06}},
	{"id": "seguro", "name": "Seguro de pedido", "desc": "Mañana basta el 70% de la meta", "price": 0.3, "effects": {"insurance": 0.7}},
]

const SPECIALTIES: Array[Dictionary] = [
	{"id": "receta_secreta", "name": "Receta secreta", "desc": "+25% ganancias, cubos 10% más duros", "price": 1.2, "effects": [["money", 0.25], ["block_hardness", 0.1]]},
	{"id": "turno_doble", "name": "Turno doble", "desc": "+25% cubos, cada golpe cuesta 10% más", "price": 0.9, "effects": [["launch_rate", 0.25], ["energy_cost", 0.1]]},
	{"id": "guantes_pesados", "name": "Guantes pesados", "desc": "+25% potencia, -10% resistencia", "price": 1.1, "effects": [["damage", 0.25], ["energy_max", -0.1]]},
	{"id": "cocina_lenta", "name": "Cocina lenta", "desc": "+25% resistencia, -10% cubos", "price": 0.9, "effects": [["energy_max", 0.25], ["launch_rate", -0.1]]},
	{"id": "amuleto", "name": "Amuleto de la suerte", "desc": "+4% Jackpot y +0.5× de premio", "price": 1.1, "effects": [["jackpot", 0.04], ["jackpot_multiplier", 0.5]]},
	{"id": "socio", "name": "Socio exigente", "desc": "+35% ganancias, la meta sube 15%", "price": 0.7, "effects": [["money", 0.35], ["order_target", 0.15]]},
]

const UPGRADE_NAMES: Dictionary = {
	"damage": "Potencia", "energy_max": "Resistencia", "luck": "Golpe de Suerte",
	"money": "Negociación", "launch_rate": "Ritmo",
}
const ICONS: Dictionary = {
	"cafe": "offer_coffee", "propinas": "offer_tips", "azucar": "offer_sugar", "reloj": "time", "guante": "offer_mitt",
	"iman": "offer_magnet", "seguro": "offer_shield", "receta_secreta": "offer_scroll", "turno_doble": "time",
	"guantes_pesados": "power", "cocina_lenta": "offer_pot", "amuleto": "offer_amulet", "socio": "offer_handshake",
}

static func find(offer_id: String) -> Dictionary:
	for pool: Array in [BOOSTS, SPECIALTIES]:
		for offer: Dictionary in pool:
			if offer["id"] == offer_id:
				return offer
	if offer_id.begins_with("upgrade:"):
		var key: String = offer_id.trim_prefix("upgrade:")
		return {"id": offer_id, "name": UPGRADE_NAMES.get(key, key) + " en rebaja", "desc": "Un nivel con 40% de descuento", "upgrade": key}
	return {}

static func kind_of(offer_id: String) -> String:
	if offer_id.begins_with("upgrade:"):
		return "upgrade"
	for offer: Dictionary in BOOSTS:
		if offer["id"] == offer_id:
			return "boost"
	return "specialty"

static func icon_key(offer_id: String) -> String:
	if offer_id.begins_with("upgrade:"):
		return str({"damage": "power", "energy_max": "energy", "luck": "luck", "money": "money", "launch_rate": "time"}.get(offer_id.trim_prefix("upgrade:"), "power"))
	return str(ICONS.get(offer_id, "money"))

## Tanda de ofertas: siempre al menos una ayuda para mañana y una inversión.
static func roll(count: int, rng: RandomNumberGenerator, excluded: Array) -> Array[String]:
	var boosts: Array[String] = []
	var investments: Array[String] = []
	for offer: Dictionary in BOOSTS:
		boosts.append(offer["id"])
	for offer: Dictionary in SPECIALTIES:
		investments.append(offer["id"])
	for key: String in UPGRADE_NAMES:
		investments.append("upgrade:" + key)
	var result: Array[String] = []
	var pools: Array = [boosts, investments]
	for index in count:
		var pool: Array[String] = pools[index] if index < 2 else (boosts if rng.randf() < 0.5 else investments)
		var candidates: Array = pool.filter(func(id: String) -> bool: return not id in excluded and not id in result)
		if candidates.is_empty():
			candidates = pool.filter(func(id: String) -> bool: return not id in result)
		if not candidates.is_empty():
			result.append(candidates[rng.randi() % candidates.size()])
	return result
