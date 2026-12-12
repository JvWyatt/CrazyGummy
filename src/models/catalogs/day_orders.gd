class_name DayOrders
extends RefCounted
## Pedidos especiales: cada EVERY días la jornada tiene una regla propia, que se
## anuncia en el mercado del día anterior para poder prepararse.
## "effects" usa las claves de StatsManager.day_effects.

const EVERY: int = 5
const ORDERS: Array[Dictionary] = [
	{"id": "lluvia", "name": "Lluvia de caramelo", "rule": "El doble de caramelo duro · ganancias +50%",
		"effects": {"obstacle_interval": -0.5, "money": 0.5}},
	{"id": "hora_punta", "name": "Hora punta", "rule": "15 s menos · muchos más cubos · ganancias +30%",
		"effects": {"launch": 0.8, "time": -15.0, "money": 0.3}},
	{"id": "gelatina_dura", "name": "Gelatina dura", "rule": "Cubos 40% más duros · ganancias +70%",
		"effects": {"hardness": 0.4, "money": 0.7}},
	{"id": "fiebre_dorada", "name": "Fiebre dorada", "rule": "Muchas más doradas · meta +35%",
		"effects": {"golden": 0.08, "target": 0.35}},
	{"id": "turno_largo", "name": "Turno agotador", "rule": "25% menos resistencia · ganancias +55%",
		"effects": {"energy_max": -0.25, "money": 0.55}},
]

static func is_special(day: int) -> bool:
	return day > 0 and day % EVERY == 0

## Determinista por negocio y día: lo anunciado es lo que se juega.
static func for_day(day: int, run_seed: int) -> Dictionary:
	if not is_special(day):
		return {}
	return ORDERS[posmod(run_seed + day / EVERY, ORDERS.size())]

## Reputación extra por superar el pedido especial de ese día.
static func reputation_reward(day: int) -> float:
	return 2.0 + float(day / 10)
