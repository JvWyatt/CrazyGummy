class_name DayOrders
extends RefCounted
## Pedidos especiales: cada EVERY días la jornada tiene una regla propia, que se
## anuncia en el mercado del día anterior para poder prepararse.
## "effects" usa las claves de StatsManager.day_effects.

const EVERY: int = 5
const ORDERS: Array[Dictionary] = [
	{"id": "lluvia", "name": "Lluvia de azúcar", "rule": "El doble de terrones de azúcar · ganancias +50%",
		"effects": {"obstacle_interval": -0.5, "money": 0.3}},
	{"id": "hora_punta", "name": "Hora punta", "rule": "15 s menos · muchos más cubos · ganancias +30%",
		"effects": {"launch": 0.8, "time": -10.0, "money": 0.18}},
	{"id": "gelatina_dura", "name": "Gelatina dura", "rule": "Cubos 40% más duros · ganancias +70%",
		"effects": {"hardness": 0.4, "money": 0.42}},
	{"id": "fiebre_dorada", "name": "Fiebre dorada", "rule": "Muchas más doradas · meta +35%",
		"effects": {"golden": 0.04, "target": 0.35}},
	{"id": "turno_largo", "name": "Turno agotador", "rule": "25% menos resistencia · ganancias +55%",
		"effects": {"energy_max": -0.25, "money": 0.33}},
	{"id": "cierre_temprano", "name": "Cierre temprano", "rule": "10 s menos · meta -15%", "effects": {"time": -10.0, "target": -0.15}},
	{"id": "amasado", "name": "Amasado lento", "rule": "Dureza -20% · ritmo -20% · meta -5%", "effects": {"hardness": -0.2, "launch": -0.2, "target": -0.05}},
	{"id": "feria", "name": "Feria de barrio", "rule": "Ritmo +30% · resistencia -10% · ganancias +9%", "effects": {"launch": 0.3, "energy_max": -0.1, "money": 0.09}},
	{"id": "inventario", "name": "Inventario delicado", "rule": "Dureza -15% · intervalo de terrones -25% · ganancias +6%", "effects": {"hardness": -0.15, "obstacle_interval": -0.25, "money": 0.06}},
	{"id": "visita_oro", "name": "Visita dorada", "rule": "Doradas +1,5 p.p. · 8 s menos · meta +10%", "effects": {"golden": 0.015, "time": -8.0, "target": 0.1}},
	{"id": "limpieza", "name": "Limpieza general", "rule": "Intervalo de terrones +50% · ritmo -15% · meta -10%", "effects": {"obstacle_interval": 0.5, "launch": -0.15, "target": -0.1}},
	{"id": "encargo_firme", "name": "Encargo firme", "rule": "Dureza +20% · resistencia +15% · meta -5%", "effects": {"hardness": 0.2, "energy_max": 0.15, "target": -0.05}},
	{"id": "maraton", "name": "Maratón dulce", "rule": "10 s más · resistencia -15% · meta +10%", "effects": {"time": 10.0, "energy_max": -0.15, "target": 0.1}},
	{"id": "hora_silencio", "name": "Hora de silencio", "rule": "Ritmo -25% · ganancias +12% · 5 s más", "effects": {"launch": -0.25, "money": 0.12, "time": 5.0}},
	{"id": "cristal_oro", "name": "Cristal de oro", "rule": "Doradas +1,5 p.p. · dureza +20%", "effects": {"golden": 0.015, "hardness": 0.2}},
	{"id": "relevo", "name": "Relevo de cocina", "rule": "Resistencia +20% · ganancias -10% · ritmo +10%", "effects": {"energy_max": 0.2, "money": -0.1, "launch": 0.1}},
	{"id": "contrarreloj", "name": "Contrarreloj blando", "rule": "10 s menos · dureza -25% · ganancias +6%", "effects": {"time": -10.0, "hardness": -0.25, "money": 0.06}},
	{"id": "turno_vigilado", "name": "Turno vigilado", "rule": "Intervalo de terrones -30% · resistencia +20% · meta -5%", "effects": {"obstacle_interval": -0.3, "energy_max": 0.2, "target": -0.05}},
	{"id": "promocion", "name": "Promoción del barrio", "rule": "Ganancias -10% · ritmo +30% · meta -10%", "effects": {"money": -0.1, "launch": 0.3, "target": -0.1}},
	{"id": "reserva_fina", "name": "Reserva fina", "rule": "Dureza +15% · ritmo -15% · ganancias +15%", "effects": {"hardness": 0.15, "launch": -0.15, "money": 0.15}},
	{"id": "patio_oro", "name": "Patio dorado", "rule": "Doradas +1 p.p. · intervalo de terrones -20% · resistencia +10%", "effects": {"golden": 0.01, "obstacle_interval": -0.2, "energy_max": 0.1}},
	{"id": "pedido_fragil", "name": "Pedido frágil", "rule": "Dureza -20% · resistencia -20% · ganancias +9%", "effects": {"hardness": -0.2, "energy_max": -0.2, "money": 0.09}},
	{"id": "turno_despejado", "name": "Turno despejado", "rule": "Intervalo de terrones +35% · 8 s menos · ganancias +6%", "effects": {"obstacle_interval": 0.35, "time": -8.0, "money": 0.06}},
	{"id": "cuota_artesana", "name": "Cuota artesana", "rule": "Meta +15% · dureza -10% · ganancias +9%", "effects": {"target": 0.15, "hardness": -0.1, "money": 0.09}},
	{"id": "oro_escaso", "name": "Oro entre pausas", "rule": "Doradas +1,5 p.p. · ritmo -20% · 5 s más", "effects": {"golden": 0.015, "launch": -0.2, "time": 5.0}},
]

static func is_special(day: int) -> bool:
	return day > 0 and day % EVERY == 0

## Determinista por negocio y día: lo anunciado es lo que se juega.
static func for_day(day: int, run_seed: int) -> Dictionary:
	if not is_special(day):
		return {}
	var slot: int = day / EVERY - 1
	var cycle: int = slot / ORDERS.size()
	var bag: Array[int] = _shuffle_bag(run_seed, cycle)
	# El intercambio inicial no cambia el último elemento: basta consultar la bolsa
	# cruda anterior para evitar repetición también en la frontera entre ciclos.
	if cycle > 0:
		var previous: Array[int] = _shuffle_bag(run_seed, cycle - 1)
		if bag[0] == previous[-1]:
			var first: int = bag[0]
			bag[0] = bag[1]
			bag[1] = first
	return ORDERS[bag[slot % ORDERS.size()]].duplicate(true)

## RNG local: la previsión no consume azar del mercado ni modifica el catálogo.
static func _shuffle_bag(run_seed: int, cycle: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("day_orders:%d:%d" % [run_seed, cycle]).hash()
	var bag: Array[int] = []
	for index: int in ORDERS.size():
		bag.append(index)
	for index: int in range(bag.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var saved: int = bag[index]
		bag[index] = bag[other]
		bag[other] = saved
	return bag

## Reputación extra por superar el pedido especial de ese día.
static func reputation_reward(day: int) -> float:
	return 1.0 if is_special(day) else 0.0
