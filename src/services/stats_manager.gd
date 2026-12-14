extends Node
# ============================================================================
# StatsManager (Autoload / Singleton)
# ----------------------------------------------------------------------------
# Aquí viven las FÓRMULAS y el estado efímero de balance del juego. Los NÚMEROS
# editables (herramientas, mejoras del mercado, prestigio y constantes globales) se
# cargan desde res://data/ (ver data/catalogs/game_catalog.tres, que indexa data/tools/,
# data/run_upgrades/ y data/prestige/, y data/config/game_balance.tres), así que se pueden
# ajustar desde el inspector sin tocar código. Este archivo combina todo con las
# fórmulas "get_final_...()" para dar el valor final que usa el resto del juego.
# ============================================================================

signal stats_updated

# ----------------------------------------------------------------------------
# CONSTANTES DE BALANCE GLOBAL
# ----------------------------------------------------------------------------
# Todas estas cifras (gasto de resistencia, gomita dorada, rebalance de
# recompensas, potencia crítica, ritmo de cubos, obstáculos y
# crecimiento de precios) se editan VISUALMENTE en res://data/config/game_balance.tres
# (recurso BalanceData). Aquí solo se carga con respaldo por defecto.
const BALANCE_PATH: String = "res://data/config/game_balance.tres"
var balance: BalanceData = BalanceData.new()

# Se preservan niveles históricos; solo se acota su interpretación numérica.
const MAX_SAFE_LEVEL: int = 1000000

func _finite_value(value: float, fallback: float = 0.0, minimum: float = 0.0, maximum: float = -1.0) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, minimum, balance.numeric_limit if maximum < 0.0 else maximum)

func _bounded_exp(log_value: float, maximum: float) -> float:
	return exp(clampf(log_value, -30.0, log(maxf(1.0, maximum))))

func _level_growth(bonus: float, level: int) -> float:
	return _bounded_exp(float(maxi(level, 0)) * log(1.0 + bonus), balance.factor_limit)

## Base única de metas para GameManager y herramientas de simulación.
func get_base_order_target(day: int) -> float:
	if day <= 1:
		return 0.0
	# B1: tramos 1,14 (3–10), 1,16 (11–30), 1,15 (31–60), 1,16 (61–100); después la
	# misma pendiente logarítmica se suaviza sin techo: G(100) × (1 + k/40)^(40 ln 1,16).
	var main_day: int = mini(day, balance.win_day)
	var logarithm: float = log(maxf(0.01, balance.base_order_target))
	for step in range(3, main_day + 1):
		var rate: float = 1.14 if step <= 10 else (1.16 if step <= 30 else (1.15 if step <= 60 else 1.16))
		logarithm += log(rate)
	if day > balance.win_day:
		logarithm += 40.0 * log(1.16) * log(1.0 + float(day - balance.win_day) / 40.0)
	return _bounded_exp(logarithm, balance.numeric_limit)

# ----------------------------------------------------------------------------
# TABLA DE HERRAMIENTAS (ToolData es un nombre histórico)
# ----------------------------------------------------------------------------
# Cada herramienta vive en res://data/tools/<id>.tres (recurso
# ToolData, editable en el inspector). Campo damage: potencia por golpe.
# El coste de resistencia es global (ver BalanceData.base_energy_cost)
# y price (costo para desbloquear durante la partida, ver RunUpgradeModal.gd).
var tools_db: Dictionary = {}

# ----------------------------------------------------------------------------
# MEJORAS DEL MERCADO ("Mejoras" tab del RunUpgradeModal)
# ----------------------------------------------------------------------------
# Se compran con el dinero de la partida (run_money) y se PIERDEN al quebrar
# el negocio (ver StatsManager.reset_run_stats() y GameManager.start_new_run()).
# run_upgrade_levels guarda cuántas veces se compró cada mejora en esta partida.
var run_upgrade_levels: Dictionary = {
	"damage": 0,       # +1 daño bajo 10; +5% desde 10
	"energy_max": 0,   # +5% resistencia máxima
	"luck": 0,         # +0.1 p.p. de probabilidad de Jackpot
	"money": 0,        # +5% ganancias
	"launch_rate": 0   # +5% frecuencia de lanzamiento
}

# Definición de cada mejora: nombre, descripción, costo inicial (base_cost) y
# cuánto sube el precio cada vez que se compra (cost_growth, ej. 1.2x = +20%).
# Viven en res://data/run_upgrades/*.tres (recurso RunUpgradeData, editable en
# el inspector; el id coincide con la clave de run_upgrade_levels).
# Son ACUMULATIVAS e infinitas: cada compra sube el nivel y el precio crece con
# la fórmula (base_cost × cost_growth^nivel), sin tabla de valores fija.
# Los base_cost están a la escala de lo que se gana por pedido: permiten
# algunas compras los primeros días pero no llenar la tienda de golpe.
# Bonos por nivel (B1): potencia +6% con mínimo +1 bajo 10; resistencia,
# ganancias y ritmo +4%; Jackpot con rendimientos decrecientes. El prestigio
# también usa rendimientos decrecientes (ver get_prestige_multiplier).
var run_upgrade_definitions: Dictionary = {}

# Factor real acumulado al comprar daño. El mínimo se decide con el daño
# actual de esa compra, no con la base del herramienta ni con un valor redondeado.
var run_damage_multiplier: float = 1.0

# Opciones elegidas de cada mejora por nivel de elección: {"damage": {"3": "damage_3a", "6": "damage_6b"}}.
# Un nivel sin entrada todavía no se ha elegido (o no se ha alcanzado).
var run_upgrade_choices: Dictionary = {}
# Contadores de los hitos (por ronda, por día y de racha entre días). Se guardan con la run.
var milestone_state: Dictionary = {}
var _milestone_index: Dictionary = {}          # id de hito -> RunUpgradeMilestone
var _milestone_ids_cache: Array[String] = []
var _milestone_cache_dirty: bool = true

# Efectos que solo duran el día en curso (compras de Ofertas + regla del
# pedido especial). Claves: energy_max, money, hardness, launch, golden, time,
# candy_free, obstacle_interval, insurance, target. Los fija GameManager.
var day_effects: Dictionary = {}

func set_day_effects(effects: Dictionary) -> void:
	day_effects = {}
	for key: Variant in effects:
		var value: Variant = effects[key]
		if (value is float or value is int) and is_finite(float(value)):
			day_effects[key] = clampf(float(value), -balance.factor_limit, balance.factor_limit)
	invalidate_stat_cache()
	emit_signal("stats_updated")

func day_effect(key: String) -> float:
	return _finite_value(float(day_effects.get(key, 0.0)), 0.0, -balance.factor_limit, balance.factor_limit)

func _day_mult(key: String) -> float:
	return maxf(0.3, 1.0 + day_effect(key))

# ----------------------------------------------------------------------------
# BONOS DE COMODINES (CARTAS) - también se resetean cada partida
# ----------------------------------------------------------------------------
# Cada vez que el jugador elige un comodín (CardSelectionModal), se llama a
# apply_card_upgrade() que suma su efecto a una de estas variables. Los
# multiplicadores empiezan en 1.0 (sin efecto) y los bonos aditivos en 0.0.
var card_damage_multiplier: float = 1.0
var card_energy_multiplier: float = 1.0
var card_money_multiplier: float = 1.0
var card_jackpot_bonus: float = 0.0
var card_jackpot_multiplier_bonus: float = 0.0
var card_crit_chance: float = 0.0
var card_launch_rate_multiplier: float = 1.0
var card_reward_min_multiplier: float = 1.0
var card_reward_max_multiplier: float = 1.0
var card_block_hardness_multiplier: float = 1.0
var card_energy_cost_multiplier: float = 1.0
var card_tool_price_multiplier: float = 1.0
var card_recipe_price_multiplier: float = 1.0
var card_upgrade_price_multiplier: float = 1.0
var card_order_target_multiplier: float = 1.0
var card_golden_gummy_chance: float = 0.0
# Bonus ADITIVO al multiplicador de racha (se suma al que dé la racha actual).
# Cada comodín de racha suma su valor (Común +0.1, Rara +0.2, Épica +0.5, Legendaria +1.0).
var card_streak_bonus: float = 0.0
# Probabilidad adicional (sumada, 0.0 a 1.0) de ROMPER una caramelo endurecido al golpearla
# (desaparece, no penaliza). Épica +0.01 / Legendaria +0.03.
var card_candy_break_chance: float = 0.0
# Contador de comodines "primera caramelo endurecido del día no quita resistencia" (Rara).
var card_first_candy_free: int = 0
# Contador de comodines míticos "mantener la racha entre días".
var card_streak_keep: int = 0
# Bonus ADITIVO de puntos de prestigio por día completado (se suma al punto
# base de 1 ⭐). Es la ÚNICA forma de aumentar la reputación diaria: solo los
# comodines ACTIVOS pueden aportar aquí (0.0 si ninguno tiene este efecto).
var card_prestige_bonus: float = 0.0
var active_cards: Array = []

# --- Caché de stats FINALES (hot paths) --------------------------------------
# Se recalculan SOLO cuando cambian sus entradas, para que los getters que se
# llaman todos los frames (lanzamiento de cubos) o ante cada golpe (daño,
# energía, dinero, jackpot) sean O(1). Un valor guardado como -1 marca "sucio":
# se recalcula a petición la próxima vez que se lea. Cualquier operación que
# cambie mejoras del mercado, comodines, prestigio O el herramienta equipada debe
# llamar a invalidar_stat_cache() antes de emitir stats_updated (ver
# buy_run_upgrade, apply_card_upgrade, buy_prestige_upgrade, reset_run_stats,
# SaveManager.reset_save y GameManager.set_equipped_tool_this_run).
var _final_damage: float = -1.0
var _final_max_energy: float = -1.0
var _final_energy_cost: float = -1.0
var _final_money_multiplier: float = -1.0
var _final_jackpot_bonus: float = -1.0
var _final_launch_rate: float = -1.0

# Marca TODOS los valores finales como "sucios": se recalcularán en el próximo
# acceso a cada getter. Llamar SIEMPRE tras cualquier cambio de sus entradas.
func invalidate_stat_cache() -> void:
	_milestone_cache_dirty = true
	_final_damage = -1.0
	_final_max_energy = -1.0
	_final_energy_cost = -1.0
	_final_money_multiplier = -1.0
	_final_jackpot_bonus = -1.0
	_final_launch_rate = -1.0

func _ready() -> void:
	_load_balance()
	_build_catalogs()
	reset_run_stats()

# Carga las constantes globales de balance desde data/config/game_balance.tres. Si el .tres
# no existe o falla, se usan los valores por defecto de BalanceData.new().
func _load_balance() -> void:
	var loaded := load(BALANCE_PATH) as BalanceData
	if loaded:
		balance = loaded
	else:
		push_warning("StatsManager: no se encontró %s, usando valores por defecto" % BALANCE_PATH)

# Carga el índice único de datos: res://data/catalogs/game_catalog.tres (recurso GameCatalog).
# Ese Resource referencia explícitamente cada .tres de data/ y por eso el
# exportador los mete sí o sí en el APK.
# OJO: no se listan carpetas con DirAccess porque al exportar los .tres se
# empaquetan convertidos a binario bajo una ruta interna distinta y
# "res://data/<carpeta>/" deja de existir: el listado salía vacío y el juego se
# quedaba con los datos de respaldo (solo Puños y ninguna mejora).
func _load_game_catalog() -> GameCatalog:
	var catalog := load(GameCatalog.CATALOG_PATH) as GameCatalog
	if catalog == null:
		push_error("StatsManager: no se pudo cargar %s (armas, mejoras y prestigio quedarían vacíos)" % GameCatalog.CATALOG_PATH)
	return catalog

# Indexa una lista de recursos de data/ por su campo "id".
# Devuelve un Dictionary id -> Resource (ToolData/RunUpgradeData/...).
func _index_by_id(items: Array) -> Dictionary:
	var index: Dictionary = {}
	for item in items:
		if item == null:
			continue
		var item_id: Variant = item.get("id")
		if item_id == null or str(item_id) == "":
			push_warning("StatsManager: ignorado un ítem de catalog.tres sin id válido")
			continue
		index[str(item_id)] = item
	return index

func _build_catalogs() -> void:
	var catalog := _load_game_catalog()
	tools_db = {}
	run_upgrade_definitions = {}
	prestige_definitions = {}
	if catalog:
		tools_db = _index_by_id(catalog.tools)
		run_upgrade_definitions = _index_by_id(catalog.run_upgrades)
		_index_milestones()
		prestige_definitions = _index_by_id(catalog.prestige_upgrades)
	# Blindaje: si el catálogo no llegó se usan los Puños por defecto para que el
	# daño nunca sea 0.0 ni get_equipped_tool_data() dé null.
	if tools_db.is_empty():
		push_warning("StatsManager: tools_db vacía (revisar res://data/catalogs/game_catalog.tres), usando los Puños por defecto")
		var fist := ToolData.new()
		fist.id = "tool_fists"
		fist.name = "Puños"
		fist.description = "La herramienta más básica para empezar."
		fist.damage = 5.0
		fist.unlock_order = 1
		fist.price = 0
		fist.icon = "👊"
		tools_db["tool_fists"] = fist

# Se llama al empezar cada negocio nuevo (ver GameManager.start_new_run()).
# Vuelve las mejoras y los bonos de comodines a su estado inicial, tal como
# se espera en un roguelite: solo lo permanente (prestigio) sobrevive.
func reset_run_stats() -> void:
	invalidate_stat_cache()
	for key in run_upgrade_levels.keys():
		run_upgrade_levels[key] = 0
	run_upgrade_choices = {}
	milestone_state = _fresh_milestone_state()
	run_damage_multiplier = 1.0
	card_damage_multiplier = 1.0
	card_energy_multiplier = 1.0
	card_money_multiplier = 1.0
	card_jackpot_bonus = 0.0
	card_jackpot_multiplier_bonus = 0.0
	card_crit_chance = 0.0
	card_launch_rate_multiplier = 1.0
	card_reward_min_multiplier = 1.0
	card_reward_max_multiplier = 1.0
	card_block_hardness_multiplier = 1.0
	card_energy_cost_multiplier = 1.0
	card_tool_price_multiplier = 1.0
	day_effects = {}
	card_recipe_price_multiplier = 1.0
	card_upgrade_price_multiplier = 1.0
	card_order_target_multiplier = 1.0
	card_golden_gummy_chance = 0.0
	card_streak_bonus = 0.0
	card_candy_break_chance = 0.0
	card_first_candy_free = 0
	card_streak_keep = 0
	card_prestige_bonus = 0.0
	active_cards.clear()
	emit_signal("stats_updated")

# --- Instantánea de stats de la run (Guardar y salir) -------------------------
# Captura/restaura ÚNICAMENTE lo comprado/ganado durante el negocio en curso
# (mejoras del mercado, multiplicadores y comodines activos). El prestigio
# permanente se lee siempre de SaveManager y no se toca aquí.

const RUN_STAT_SCALARS: Array[String] = [
	"run_damage_multiplier", "card_damage_multiplier", "card_energy_multiplier",
	"card_money_multiplier", "card_jackpot_bonus", "card_jackpot_multiplier_bonus",
	"card_crit_chance", "card_launch_rate_multiplier", "card_reward_min_multiplier",
	"card_reward_max_multiplier", "card_block_hardness_multiplier", "card_energy_cost_multiplier",
	"card_tool_price_multiplier", "card_recipe_price_multiplier", "card_upgrade_price_multiplier",
	"card_order_target_multiplier", "card_golden_gummy_chance", "card_streak_bonus",
	"card_candy_break_chance", "card_first_candy_free", "card_streak_keep", "card_prestige_bonus",
]

func capture_run_stats() -> Dictionary:
	var snapshot: Dictionary = {"run_upgrade_levels": run_upgrade_levels.duplicate(), "run_upgrade_choices": run_upgrade_choices.duplicate(true),
		"milestone_state": milestone_state.duplicate(), "active_cards": active_cards.duplicate(true), "day_effects": day_effects.duplicate()}
	for key: String in RUN_STAT_SCALARS:
		snapshot[key] = get(key)
	return snapshot

func restore_run_stats(snapshot: Dictionary) -> bool:
	if not snapshot.has("run_upgrade_levels") or not snapshot.has("active_cards"):
		push_error("restore_run_stats: instantánea sin stats de la run")
		return false
	# Rechaza tipos/no finitos ANTES de tocar el estado vivo.
	for key: String in RUN_STAT_SCALARS:
		if snapshot.has(key):
			var value: Variant = snapshot[key]
			if not (value is int or value is float) or not is_finite(float(value)):
				return false
	var restored_upgrades: Variant = snapshot.get("run_upgrade_levels")
	if not restored_upgrades is Dictionary:
		return false
	for value: Variant in restored_upgrades.values():
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0.0 or float(value) > float(MAX_SAFE_LEVEL):
			return false
	if not snapshot.get("active_cards") is Array:
		return false
	for entry: Variant in snapshot["active_cards"]:
		if not entry is Dictionary:
			return false
	for dictionary_key: String in ["day_effects", "milestone_state"]:
		var dictionary: Variant = snapshot.get(dictionary_key, {})
		if not dictionary is Dictionary:
			return false
		for value: Variant in dictionary.values():
			if not (value is bool or value is int or value is float) or not is_finite(float(value)):
				return false
	for key: String in RUN_STAT_SCALARS:
		if not snapshot.has(key):
			# Un escalar ausente (partida de otra versión) toma su valor neutro: no invalida la partida.
			push_warning("restore_run_stats: falta %s; se usa su valor neutro" % key)
			set(key, _neutral_scalar(key))
			continue
		# Las únicas dos estadísticas de recuento (chances de comodín) son ints;
		# el resto son multiplicadores float.
		if key in ["card_first_candy_free", "card_streak_keep"]:
			set(key, int(clampf(float(snapshot.get(key)), 0.0, float(MAX_SAFE_LEVEL))))
		else:
			set(key, clampf(float(snapshot.get(key)), -balance.factor_limit, balance.factor_limit))
	# Complementa las mejoras desconocidas del futuro con nivel 0 para que la
	# run continúe con la economía establecida.
	var upgrades: Variant = snapshot.get("run_upgrade_levels")
	if upgrades is Dictionary:
		for upgrade_id in run_upgrade_definitions:
			var restored_level: int = maxi(0, int(float(upgrades.get(upgrade_id, 0))))
			var level_cap: int = (run_upgrade_definitions[upgrade_id] as RunUpgradeData).max_level
			if not (run_upgrade_definitions[upgrade_id] as RunUpgradeData).endless_mastery and level_cap > 0 and restored_level > level_cap:
				# Migración: el tope es nuevo. No se devuelve dinero.
				push_warning("restore_run_stats: %s estaba en nivel %d; se recorta a %d (sin reembolso)" % [upgrade_id, restored_level, level_cap])
				restored_level = level_cap
			run_upgrade_levels[str(upgrade_id)] = restored_level
	else:
		push_error("restore_run_stats: run_upgrade_levels no es dict")
		return false
	var cards: Variant = snapshot.get("active_cards")
	if cards is Array:
		active_cards = cards.duplicate(true)
	else:
		push_error("restore_run_stats: active_cards no es array")
		return false
	var effects: Variant = snapshot.get("day_effects", {})
	day_effects = effects.duplicate() if effects is Dictionary else {}
	# Campos nuevos: opcionales con valor neutro (partidas anteriores a los hitos).
	run_upgrade_choices = {}
	var saved_choices: Variant = snapshot.get("run_upgrade_choices", {})
	if saved_choices is Dictionary:
		for upgrade_id: Variant in saved_choices:
			if not run_upgrade_definitions.has(str(upgrade_id)) or not saved_choices[upgrade_id] is Dictionary:
				continue
			for tier_key: Variant in saved_choices[upgrade_id]:
				var tier: int = int(str(tier_key))
				var milestone_id: String = str(saved_choices[upgrade_id][tier_key])
				# Solo se aceptan especializaciones reales de esa mejora en niveles de elección ya alcanzados.
				if UpgradeSpecializations.is_choice_level(tier) and UpgradeSpecializations.has_spec(str(upgrade_id), milestone_id) \
						and int(run_upgrade_levels.get(str(upgrade_id), 0)) >= tier:
					_set_choice(str(upgrade_id), tier, milestone_id)
	milestone_state = _fresh_milestone_state()
	var saved_state: Variant = snapshot.get("milestone_state", {})
	if saved_state is Dictionary:
		for state_key: String in milestone_state:
			if saved_state.has(state_key):
				milestone_state[state_key] = type_convert(saved_state[state_key], typeof(milestone_state[state_key]))
	invalidate_stat_cache()
	emit_signal("stats_updated")
	return true

# Valor neutro de una stat de la run: 1.0 los multiplicadores, 0 el resto.
func _neutral_scalar(key: String) -> Variant:
	if key in ["card_first_candy_free", "card_streak_keep"]:
		return 0
	return 1.0 if key.ends_with("_multiplier") else 0.0

func get_equipped_tool_data() -> ToolData:
	var equipped_id: String = GameManager.run_equipped_tool
	if tools_db.has(equipped_id):
		return tools_db[equipped_id] as ToolData
	return tools_db["tool_fists"] as ToolData

# Ids de TODAS las herramientas en orden de progresión (campo unlock_order de
# ToolData, ascendente; editable en res://data/tools/*.tres). Orden
# DETERMINISTA, igual que RecipeDatabase.get_sorted_recipe_ids(): NO usar
# tools_db.keys(), cuyo orden de iteración no está garantizado.
func get_sorted_tool_ids() -> Array[String]:
	var ids: Array[String] = []
	for tool_id in tools_db.keys():
		ids.append(str(tool_id))
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ka: ToolData = tools_db[a] as ToolData
		var kb: ToolData = tools_db[b] as ToolData
		return ka.unlock_order < kb.unlock_order
	)
	return ids

# Daño final sin redondear: herramienta x mercado x comodines x prestigio.
# El mínimo del mercado se aplica exclusivamente al comprar (ver abajo).
func get_final_damage() -> float:
	if _final_damage < 0.0:
		_final_damage = _compute_final_damage()
	return _final_damage

# Ver get_final_damage: el cálculo real del daño final (solo se ejecuta cuando
# el valor está marcado como sucio).
func _compute_final_damage() -> float:
	var tool: ToolData = get_equipped_tool_data()
	return _finite_value(tool.damage * run_damage_multiplier * card_damage_multiplier * get_prestige_multiplier("experience", balance.prestige_damage_bonus_per_level) \
		* maxf(0.1, 1.0 + milestone_sum("damage")), 1.0, 0.1)

# Prestigio consulta solo la base de una nueva partida y sus niveles guardados.
# No depende del herramienta de la run, comodines, mejoras temporales ni cachés finales.
func get_prestige_multiplier(upgrade_id: String, bonus: float, level_override: int = -1) -> float:
	var level: float = maxf(0.0, float(SaveManager.get_prestige_level(upgrade_id) if level_override < 0 else level_override))
	# B1: rendimientos decrecientes sin techo (potencia, resistencia, ganancias); Ritmo con máximo de 12 niveles.
	var value: float = 1.0 + bonus * level
	match upgrade_id:
		"experience": value = 1.0 + 0.08 * pow(level, 0.8)
		"expert_hand": value = 1.0 + 0.05 * pow(level, 0.75)
		"good_provider": value = 1.0 + 0.06 * pow(level, 0.75)
		"launch_speed": value = 1.0 + 0.03 * minf(level, 12.0)
	return _finite_value(value, 1.0, 1.0, balance.factor_limit)

func get_permanent_stat(upgrade_id: String, level_override: int = -1) -> float:
	match upgrade_id:
		"experience":
			var tool: ToolData = tools_db["tool_fists"] as ToolData
			return tool.damage * get_prestige_multiplier(upgrade_id, balance.prestige_damage_bonus_per_level, level_override)
		"expert_hand":
			return balance.base_max_energy * get_prestige_multiplier(upgrade_id, balance.prestige_energy_bonus_per_level, level_override)
		"good_provider":
			return get_prestige_multiplier(upgrade_id, balance.prestige_money_bonus_per_level, level_override)
		"good_fortune":
			return minf(0.35, balance.base_jackpot_chance + minf(20.0, maxf(0.0, float(SaveManager.get_prestige_level(upgrade_id) if level_override < 0 else level_override))) * balance.prestige_jackpot_bonus_per_level)
		"launch_speed":
			return balance.base_launch_rate * get_prestige_multiplier(upgrade_id, balance.prestige_launch_bonus_per_level, level_override)
	return 0.0

func get_run_damage_upgrade_next_value() -> float:
	var current: float = get_final_damage()
	var bonus: float = balance.run_damage_bonus_per_level
	var next_value: float = current * (1.0 + bonus)
	if current < balance.damage_pity_floor:
		next_value = maxf(next_value, current + balance.damage_pity_flat_per_level)
	return minf(balance.numeric_limit, next_value)

# Resistencia máxima final = 100 base x mejoras del mercado x comodines x prestigio
func get_final_max_energy() -> float:
	if _final_max_energy < 0.0:
		_final_max_energy = _compute_final_max_energy()
	return _final_max_energy

func _compute_final_max_energy() -> float:
	var base_energy: float = balance.base_max_energy
	var run_bonus: float = _level_growth(balance.run_energy_bonus_per_level, int(run_upgrade_levels["energy_max"]))
	var prestige_bonus: float = get_prestige_multiplier("expert_hand", balance.prestige_energy_bonus_per_level)
	return _finite_value(base_energy * run_bonus * maxf(0.02, card_energy_multiplier) * prestige_bonus * _day_mult("energy_max") * maxf(0.1, 1.0 + milestone_sum("energy_max")), 100.0, 1.0, balance.max_energy)

# Resistencia por golpe: estadística global, independiente de la herramienta.
func get_final_energy_cost() -> float:
	if _final_energy_cost < 0.0:
		_final_energy_cost = _compute_final_energy_cost()
	return _final_energy_cost

func _compute_final_energy_cost() -> float:
	return _finite_value(balance.base_energy_cost * balance.resistance_cost_multiplier * _capped(card_energy_cost_multiplier, "energy_cost") * get_equipped_tool_data().energy_mult \
		* maxf(0.2, 1.0 + milestone_sum("energy_cost")), 1.0, 0.1)

# Multiplicador final aplicado al dinero ganado por cada gomita producida.
func get_final_money_multiplier() -> float:
	if _final_money_multiplier < 0.0:
		_final_money_multiplier = _compute_final_money_multiplier()
	return _final_money_multiplier

func _compute_final_money_multiplier() -> float:
	var run_bonus: float = _level_growth(balance.run_money_bonus_per_level, int(run_upgrade_levels["money"]))
	var prestige_bonus: float = get_prestige_multiplier("good_provider", balance.prestige_money_bonus_per_level)
	# El nivel de Ritmo aporta además ganancias: así rinde también cuando la
	# resistencia, y no la cantidad de cubos, es el límite.
	var rhythm_bonus: float = _level_growth(balance.run_launch_money_per_level, int(run_upgrade_levels["launch_rate"]))
	var milestone_bonus: float = maxf(0.1, 1.0 + milestone_sum("money") + get_loyal_bonus()) * maxf(0.1, 1.0 + milestone_sum("reward"))
	return _finite_value(run_bonus * rhythm_bonus * card_money_multiplier * prestige_bonus * _day_mult("money") * milestone_bonus, 1.0, 0.01)

# Probabilidad total de "Gran Venta"/Jackpot: base más bonos aditivos.
func get_final_jackpot_bonus() -> float:
	if _final_jackpot_bonus < 0.0:
		_final_jackpot_bonus = _compute_final_jackpot_bonus()
	return _final_jackpot_bonus

func _compute_final_jackpot_bonus() -> float:
	var level: int = int(run_upgrade_levels["luck"])
	var run_bonus: float = 0.15 * (1.0 - exp(-float(level) / 30.0))
	var prestige_bonus: float = get_permanent_stat("good_fortune") - balance.base_jackpot_chance
	return _finite_value(balance.base_jackpot_chance + run_bonus + card_jackpot_bonus + prestige_bonus + milestone_sum("jackpot"), 0.01, 0.0, 0.35)

func get_final_jackpot_multiplier() -> float:
	return _finite_value(balance.base_jackpot_multiplier + card_jackpot_multiplier_bonus + milestone_sum("jackpot_mult"), 2.0, 1.0, 4.0)

func get_golden_gummy_chance() -> float:
	var chance: float = balance.golden_gummy_chance + card_golden_gummy_chance + day_effect("golden") + 0.03 * (1.0 - exp(-float(run_upgrade_levels["luck"]) / 40.0))
	chance += milestone_sum("golden") + get_golden_fever_bonus()
	return _finite_value(chance, 0.0, 0.0, 0.10)

# Bonus ADITIVO acumulado por comodines de racha (p.ej. +0.5 con un Épico).
func get_streak_bonus() -> float:
	return _finite_value(card_streak_bonus + milestone_sum("streak_bonus"), 0.0, 0.0, 10.0)

# Probabilidad total (0.0 a 1.0) de romper una caramelo endurecido al golpearla.
func get_candy_break_chance() -> float:
	return _finite_value(card_candy_break_chance + get_equipped_tool_data().candy_break + milestone_sum("candy_break"), 0.0, 0.0, 0.9)

# Bonus de puntos de prestigio (reputación) por día completado: se suma al
# punto base de 1 ⭐. Solo los comodines ACTIVOS pueden aumentarlo (ver
# card_prestige_bonus / effect_type "prestige" en _apply_card_effect).
func get_prestige_per_day_bonus() -> float:
	return _finite_value(card_prestige_bonus, 0.0, 0.0, 5.0)

# True si el jugador tiene al menos un comodín "primera caramelo endurecido del día gratis".
func has_first_candy_free() -> bool:
	return card_first_candy_free > 0

# True si el jugador tiene al menos un comodín mítico que mantiene la racha
# entre días.
func has_streak_keep() -> bool:
	return card_streak_keep > 0

func get_block_hardness_multiplier() -> float:
	return _finite_value(_capped(card_block_hardness_multiplier, "block_hardness") * _day_mult("hardness") * maxf(0.3, 1.0 + milestone_sum("hardness")), 1.0, 0.05, balance.factor_limit)

func get_recipe_min_reward_multiplier() -> float:
	return _finite_value(card_reward_min_multiplier * balance.reward_rebalance_multiplier, 1.0, 0.01, balance.factor_limit)

func get_recipe_max_reward_multiplier() -> float:
	return _finite_value(card_reward_max_multiplier * balance.reward_rebalance_multiplier, 1.0, 0.01, balance.factor_limit)

func get_tool_price(price: int) -> int:
	return int(purchase_cost(price * _capped(card_tool_price_multiplier + milestone_sum("build_price"), "tool_price"), 1.0))

func get_recipe_price(price: int) -> int:
	return int(purchase_cost(price * _capped(card_recipe_price_multiplier + milestone_sum("build_price"), "recipe_price"), 1.0))

## Única frontera del experimento económico; recibe siempre costes SIN escalar.
func purchase_cost(base_cost: float, step: float = 0.01) -> float:
	var factor := _finite_value(balance.purchase_cost_multiplier, 1.30, 0.01, 10.0)
	return snappedf(_finite_value(base_cost * factor, balance.numeric_limit, 0.0, balance.numeric_limit), step)

# ----------------------------------------------------------------------------
# TOPES: los comodines que restan se acumulan sumando; sin suelo llegaban a
# coste, precio o meta NEGATIVOS (golpear daba resistencia, comprar daba dinero).
# ----------------------------------------------------------------------------
const MULTIPLIER_FLOORS: Dictionary = {
	"energy_cost": 0.6, "tool_price": 0.7, "recipe_price": 0.7, "upgrade_price": 0.7,
	"order_target": 0.7, "block_hardness": 0.55,
}

func _capped(value: float, effect_type: String) -> float:
	return _finite_value(value, 1.0, float(MULTIPLIER_FLOORS[effect_type]), balance.factor_limit)

# Efectos que ya no pueden mejorar: no deben volver a ofrecerse.
func get_exhausted_card_effects() -> Array[String]:
	var exhausted: Array[String] = []
	for effect: String in MULTIPLIER_FLOORS:
		if float(get("card_" + effect + "_multiplier")) <= float(MULTIPLIER_FLOORS[effect]) + 0.0001:
			exhausted.append(effect)
	if "tool_price" in exhausted and "recipe_price" in exhausted and "upgrade_price" in exhausted:
		exhausted.append("all_prices")
	if has_first_candy_free():
		exhausted.append("first_candy_free")
	if has_streak_keep():
		exhausted.append("streak_keep")
	if get_final_jackpot_bonus() >= 0.35:
		exhausted.append("jackpot")
	if get_golden_gummy_chance() >= 0.10:
		exhausted.append("golden_gummy_chance")
	if get_final_critical_chance() >= 0.6:
		exhausted.append("crit_chance")
	if get_candy_break_chance() >= 0.9:
		exhausted.append("candy_break_chance")
	if get_final_jackpot_multiplier() >= 4.0:
		exhausted.append("jackpot_multiplier")
	if get_final_launch_rate() >= balance.max_launch_rate:
		exhausted.append("launch_rate")
	if get_final_max_energy() >= balance.max_energy:
		exhausted.append("energy_max")
	return exhausted

func get_final_critical_chance() -> float:
	return _finite_value(card_crit_chance + get_equipped_tool_data().crit_bonus + (0.03 if has_perk("perk_crit") else 0.0) + milestone_sum("crit_chance"), 0.0, 0.0, 0.6)

func has_perk(perk_id: String) -> bool:
	return SaveManager.get_prestige_level(perk_id) > 0

# El multiplicador crítico es FIJO (x1.5, editable en data/config/game_balance.tres). Los
# comodines solo pueden aumentar la probabilidad de crítico (card_crit_chance).
func get_final_critical_multiplier() -> float:
	return _finite_value(balance.critical_damage_multiplier + milestone_sum("crit_mult"), 1.5, 1.0, 2.5)

# Cubos lanzados por segundo; las caramelos endurecidos tienen su temporizador independiente.
func get_final_launch_rate() -> float:
	if _final_launch_rate < 0.0:
		_final_launch_rate = _compute_final_launch_rate()
	return minf(balance.max_launch_rate, _final_launch_rate * get_rush_multiplier())

func _compute_final_launch_rate() -> float:
	var run_bonus: float = _level_growth(balance.run_launch_bonus_per_level, int(run_upgrade_levels["launch_rate"]))
	var prestige_bonus: float = get_prestige_multiplier("launch_speed", balance.prestige_launch_bonus_per_level)
	return _finite_value(balance.base_launch_rate * run_bonus * maxf(0.3, card_launch_rate_multiplier) * prestige_bonus * _day_mult("launch") \
		* maxf(0.3, 1.0 + milestone_sum("launch_rate")), 1.0, 0.1, balance.max_launch_rate)

# Intervalo ALEATORIO (en segundos) entre obstáculos: 1 a 2 s. Independiente
# de la frecuencia de cubos y de todas las mejoras/comodines/prestigio.
func get_obstacle_interval() -> float:
	return randf_range(balance.obstacle_interval_min, balance.obstacle_interval_max) * _day_mult("obstacle_interval")

# Penalización de resistencia por golpear un obstáculo (fracción de la máxima).
func get_obstacle_resistance_penalty() -> float:
	return maxf(1.0, get_final_max_energy() * balance.obstacle_resistance_penalty_fraction)

# Precio de la próxima compra de una mejora del mercado:
#   max(cost_floor, ceil(base_cost × cost_growth^nivel)) × descuento de cartas
# redondeado a entero. No depende de la meta del día.
# Devuelve -1.0 si la mejora ya está en Maestría (no tiene precio).
func get_run_upgrade_cost(upgrade_id: String) -> float:
	if not run_upgrade_definitions.has(upgrade_id):
		return 999999.0
	var def: RunUpgradeData = run_upgrade_definitions[upgrade_id]
	var level: int = int(run_upgrade_levels[upgrade_id])
	if is_run_upgrade_maxed(upgrade_id):
		return -1.0
	var logarithm: float = log(maxf(0.01, def.base_cost)) + float(level) * log(maxf(1.0, def.cost_growth))
	var raw: float = maxf(def.cost_floor, ceilf(_bounded_exp(logarithm, balance.numeric_limit)))
	return purchase_cost(raw * _capped(card_upgrade_price_multiplier + milestone_sum("upgrade_price"), "upgrade_price"), 1.0)

func get_order_target_multiplier() -> float:
	return _capped(card_order_target_multiplier, "order_target")

func is_run_upgrade_maxed(upgrade_id: String) -> bool:
	if not run_upgrade_definitions.has(upgrade_id):
		return true
	var def: RunUpgradeData = run_upgrade_definitions[upgrade_id]
	return not def.endless_mastery and def.max_level > 0 and int(run_upgrade_levels.get(upgrade_id, 0)) >= def.max_level

# Nivel de elección (múltiplo de 5) al que llevaría la PRÓXIMA compra sin tener aún elegida su opción; 0 si no hay.
func run_upgrade_requires_choice(upgrade_id: String) -> int:
	if not run_upgrade_definitions.has(upgrade_id) or is_run_upgrade_maxed(upgrade_id):
		return 0
	var next_level: int = int(run_upgrade_levels[upgrade_id]) + 1
	if UpgradeSpecializations.is_choice_level(next_level) and get_run_upgrade_choice(upgrade_id, next_level).is_empty() and not get_choice_offers(upgrade_id, next_level).is_empty():
		return next_level
	return 0

# Compra un nivel. NO cobra: el cobro lo hace GameManager.try_buy_run_upgrade (o la prueba).
# Devuelve false, sin cambiar nada, si ya está en el tope o si falta elegir una opción
# (choice_id, una de las ofrecidas) al llegar a un nivel de elección. `leave_choice_pending`
# (solo para herramientas de depuración) sube el nivel sin elegir: queda pendiente.
func buy_run_upgrade(upgrade_id: String, choice_id: String = "", leave_choice_pending: bool = false) -> bool:
	if not run_upgrade_levels.has(upgrade_id) or is_run_upgrade_maxed(upgrade_id):
		return false
	var tier: int = run_upgrade_requires_choice(upgrade_id)
	var picked: RunUpgradeMilestone = null
	if tier > 0 and not leave_choice_pending:
		for offer: RunUpgradeMilestone in get_choice_offers(upgrade_id, tier):
			if offer.id == choice_id:
				picked = offer
		if picked == null:
			return false
	if upgrade_id == "damage":
		var current_damage: float = get_final_damage()
		run_damage_multiplier = minf(balance.factor_limit, run_damage_multiplier * get_run_damage_upgrade_next_value() / maxf(0.1, current_damage))
	run_upgrade_levels[upgrade_id] += 1
	if picked != null:
		_set_choice(upgrade_id, tier, picked.id)
	GameManager._upgrades_bought_this_run += 1
	AchievementManager.record_metric("upgrades_bought_run", 1)
	if upgrade_id == "launch_rate" and run_upgrade_levels["launch_rate"] >= 3:
		AchievementManager.set_metric("launch_upgrades_run", 3)
	if run_upgrade_levels["damage"] >= 1 and run_upgrade_levels["energy_max"] >= 1 and run_upgrade_levels["luck"] >= 1 and run_upgrade_levels["money"] >= 1:
		AchievementManager.set_flag("bought_all_upgrade_types")
	invalidate_stat_cache()
	emit_signal("stats_updated")
	return true

# ----------------------------------------------------------------------------
# ESPECIALIZACIONES DE LAS MEJORAS (cada 5 niveles de cada mejora)
# ----------------------------------------------------------------------------
# El catálogo vive en UpgradeSpecializations. La lógica de juego pregunta has_milestone(id) o suma
# un parámetro con milestone_sum(clave); una especialización elegida varias veces cuenta una vez por rango.

func _index_milestones() -> void:
	_milestone_index = {}
	for spec: Dictionary in UpgradeSpecializations.SPECS:
		_milestone_index[str(spec["id"])] = UpgradeSpecializations.make_option(spec, 1)

# Opción elegida en un nivel de elección ("" si aún no).
func get_run_upgrade_choice(upgrade_id: String, tier: int) -> String:
	var chosen: Variant = run_upgrade_choices.get(upgrade_id, {})
	return str(chosen.get(str(tier), "")) if chosen is Dictionary else ""

func _set_choice(upgrade_id: String, tier: int, milestone_id: String) -> void:
	var chosen: Dictionary = run_upgrade_choices.get(upgrade_id, {})
	chosen[str(tier)] = milestone_id
	run_upgrade_choices[upgrade_id] = chosen

# Rango actual de una especialización contando solo las elecciones de niveles inferiores a `before_tier`
# (0 = todas).
func get_specialization_rank(upgrade_id: String, spec_id: String, before_tier: int = 0) -> int:
	var rank: int = 0
	var chosen: Variant = run_upgrade_choices.get(upgrade_id, {})
	if chosen is Dictionary:
		for tier_key: Variant in chosen:
			if (before_tier <= 0 or int(str(tier_key)) < before_tier) and str(chosen[tier_key]) == spec_id:
				rank += 1
	return rank

# Especializaciones aún disponibles (sin alcanzar el rango máximo) para el nivel de elección `tier`.
func get_choice_pool(upgrade_id: String, tier: int) -> Array[RunUpgradeMilestone]:
	var pool: Array[RunUpgradeMilestone] = []
	if not run_upgrade_definitions.has(upgrade_id) or not UpgradeSpecializations.is_choice_level(tier):
		return pool
	for spec: Dictionary in UpgradeSpecializations.specs_for(upgrade_id):
		var rank: int = get_specialization_rank(upgrade_id, str(spec["id"]), tier)
		if rank < UpgradeSpecializations.MAX_RANK:
			pool.append(UpgradeSpecializations.make_option(spec, rank + 1))
	return pool

# Las dos opciones que se OFRECEN en este nivel: decididas por la semilla de la partida, la mejora
# y el nivel (siempre las mismas en una partida, distintas entre partidas).
func get_choice_offers(upgrade_id: String, tier: int) -> Array[RunUpgradeMilestone]:
	var pool: Array[RunUpgradeMilestone] = get_choice_pool(upgrade_id, tier)
	var offers: Array[RunUpgradeMilestone] = []
	if pool.is_empty():
		return offers
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s|%d" % [GameManager.run_seed, upgrade_id, tier])
	for index in range(pool.size() - 1, 0, -1):   # Fisher-Yates determinista
		var swap: int = rng.randi_range(0, index)
		var held: RunUpgradeMilestone = pool[index]
		pool[index] = pool[swap]
		pool[swap] = held
	for index in mini(UpgradeSpecializations.OFFER_COUNT, pool.size()):
		offers.append(pool[index])
	return offers

# IDs de las especializaciones activas (repetidos una vez por rango). Con una elección pendiente
# (nivel alcanzado sin elegir) ninguna especialización de esa mejora está activa.
func get_run_upgrade_milestone_ids() -> Array[String]:
	if _milestone_cache_dirty:
		_milestone_ids_cache = _compute_milestone_ids()
		_milestone_cache_dirty = false
	return _milestone_ids_cache

func _compute_milestone_ids() -> Array[String]:
	var ids: Array[String] = []
	for upgrade_id: Variant in run_upgrade_definitions:
		if _has_pending_choice(str(upgrade_id)):
			continue
		var chosen: Variant = run_upgrade_choices.get(str(upgrade_id), {})
		if not chosen is Dictionary:
			continue
		var level: int = int(run_upgrade_levels.get(str(upgrade_id), 0))
		for tier_key: Variant in chosen:
			if int(str(tier_key)) <= level and _milestone_index.has(str(chosen[tier_key])):
				ids.append(str(chosen[tier_key]))
	return ids

func _has_pending_choice(upgrade_id: String) -> bool:
	return _first_pending_tier(upgrade_id) > 0

# Primer nivel de elección alcanzado sin elegir (y con opciones disponibles); 0 si no hay.
func _first_pending_tier(upgrade_id: String) -> int:
	var level: int = int(run_upgrade_levels.get(upgrade_id, 0))
	var tier: int = UpgradeSpecializations.CHOICE_EVERY
	while tier <= level:
		if get_run_upgrade_choice(upgrade_id, tier).is_empty() and not get_choice_pool(upgrade_id, tier).is_empty():
			return tier
		tier += UpgradeSpecializations.CHOICE_EVERY
	return 0

func has_milestone(milestone_id: String) -> bool:
	return milestone_id in get_run_upgrade_milestone_ids()

# Suma el parámetro `key` de todos los hitos activos (0.0 si ninguno lo define).
func milestone_sum(key: String) -> float:
	var total: float = 0.0
	for milestone_id: String in get_run_upgrade_milestone_ids():
		var milestone: RunUpgradeMilestone = _milestone_index.get(milestone_id) as RunUpgradeMilestone
		if milestone != null and milestone.effects.has(key):
			total += float(milestone.effects[key])
	return total

# Mayor valor del parámetro entre los hitos activos (para umbrales que no deben sumarse).
func milestone_max(key: String) -> float:
	var best: float = 0.0
	for milestone_id: String in get_run_upgrade_milestone_ids():
		var milestone: RunUpgradeMilestone = _milestone_index.get(milestone_id) as RunUpgradeMilestone
		if milestone != null and milestone.effects.has(key):
			best = maxf(best, float(milestone.effects[key]))
	return best

# Elecciones pendientes: niveles de elección ya alcanzados sin opción elegida
# (partidas guardadas antes de este sistema o subidas por depuración).
func get_pending_choices() -> Array[Dictionary]:
	var pending: Array[Dictionary] = []
	for upgrade_id: Variant in run_upgrade_definitions:
		var tier: int = _first_pending_tier(str(upgrade_id))
		if tier > 0:
			pending.append({"id": str(upgrade_id), "tier": tier})
	return pending

# Fija una de las opciones OFRECIDAS en un nivel ya alcanzado sin elegir (migración, gratis).
func choose_run_upgrade_milestone(upgrade_id: String, tier: int, milestone_id: String) -> bool:
	if not run_upgrade_definitions.has(upgrade_id) or int(run_upgrade_levels[upgrade_id]) < tier or not get_run_upgrade_choice(upgrade_id, tier).is_empty():
		return false
	for offer: RunUpgradeMilestone in get_choice_offers(upgrade_id, tier):
		if offer.id == milestone_id:
			_set_choice(upgrade_id, tier, milestone_id)
			invalidate_stat_cache()
			emit_signal("stats_updated")
			return true
	return false

# --- Estado y contadores de los hitos -----------------------------------------
func _fresh_milestone_state() -> Dictionary:
	return {"hits": 0, "second_wind_used": 0, "free_hits_used": 0, "golden_fever": 0, "launched": 0, "broken": 0,
		"impulse": false, "clover_pending": false, "golden_pending": false, "loyal_stacks": 0}

# Al empezar cada ronda (día): reinicia los contadores por ronda. Cliente fiel sobrevive entre días.
func reset_round_milestones() -> void:
	var loyal: int = int(milestone_state.get("loyal_stacks", 0))
	milestone_state = _fresh_milestone_state()
	milestone_state["loyal_stacks"] = loyal

# Golpe que acierta. True si este golpe debe ser crítico garantizado (Ráfaga).
func milestone_register_hit() -> bool:
	milestone_state["hits"] = int(milestone_state["hits"]) + 1
	var every: int = int(milestone_sum("burst_every"))
	return every > 0 and int(milestone_state["hits"]) % every == 0

# Incansable: los primeros N golpes de la ronda no cuestan resistencia.
func milestone_take_free_hit() -> bool:
	var allowed: int = mini(10, int(milestone_sum("free_hits")))
	if int(milestone_state["free_hits_used"]) < allowed:
		milestone_state["free_hits_used"] = int(milestone_state["free_hits_used"]) + 1
		return true
	return false

# Impulso: bonus de daño del golpe siguiente a romper un cubo. Devuelve la fracción extra (0.0 si no hay).
func milestone_take_impulse() -> float:
	if bool(milestone_state["impulse"]):
		milestone_state["impulse"] = false
		return milestone_sum("impulse")
	return 0.0

# Se rompe un cubo: prepara Impulso, Fiebre dorada y Línea dorada.
func milestone_on_gummy_produced(was_golden: bool) -> void:
	if milestone_sum("impulse") > 0.0:
		milestone_state["impulse"] = true
	milestone_state["broken"] = int(milestone_state["broken"]) + 1
	var line: int = int(milestone_sum("golden_line_every"))
	if line > 0 and int(milestone_state["broken"]) % line == 0:
		milestone_state["golden_pending"] = true
	var step: float = milestone_sum("golden_fever_step")
	if was_golden and step > 0.0:
		var cap_steps: int = int(round(milestone_sum("golden_fever_cap") / step))
		milestone_state["golden_fever"] = mini(int(milestone_state["golden_fever"]) + 1, cap_steps)

# Fiebre dorada: bonus de probabilidad de doradas acumulado en la ronda.
func get_golden_fever_bonus() -> float:
	return float(int(milestone_state.get("golden_fever", 0))) * milestone_sum("golden_fever_step")

# Trébol y Línea dorada: ¿el próximo cubo debe salir dorado? Consume el aviso.
func milestone_take_forced_golden() -> bool:
	if bool(milestone_state.get("clover_pending", false)):
		milestone_state["clover_pending"] = false
		return true
	if bool(milestone_state.get("golden_pending", false)):
		milestone_state["golden_pending"] = false
		return true
	return false

# Lote premium: True cuando el cubo que se lanza ahora debe ser de la receta más cara.
func milestone_register_launch() -> bool:
	milestone_state["launched"] = int(milestone_state["launched"]) + 1
	var every: int = int(milestone_sum("premium_every"))
	return every > 0 and int(milestone_state["launched"]) % every == 0

# Doble o nada: ¿se repite este Jackpot?
func milestone_jackpot_repeat() -> bool:
	var chance: float = clampf(milestone_sum("jackpot_repeat"), 0.0, 0.25)
	return chance > 0.0 and randf() < chance

# Segundo/Tercer aire: resistencia que se recupera ahora (0.0 si no toca).
func milestone_take_second_wind(current_energy: float, max_energy: float) -> float:
	var threshold: float = milestone_max("second_wind_threshold")
	var uses: int = int(milestone_sum("second_wind_uses"))
	if threshold <= 0.0 or int(milestone_state["second_wind_used"]) >= uses or current_energy >= max_energy * threshold:
		return 0.0
	milestone_state["second_wind_used"] = int(milestone_state["second_wind_used"]) + 1
	return max_energy * milestone_max("second_wind_heal")

# Hora punta: multiplicador extra de ritmo en los últimos segundos de la ronda.
func get_rush_multiplier() -> float:
	var seconds: float = milestone_sum("rush_seconds")
	if seconds > 0.0 and GameManager.is_round_active and GameManager.round_time_left <= seconds:
		return 1.0 + milestone_sum("rush_mult")
	return 1.0

# Cliente fiel: bonus de ganancias acumulado por días con excedente.
func get_loyal_bonus() -> float:
	var step: float = milestone_sum("loyal_step")
	if step <= 0.0:
		return 0.0
	return minf(milestone_sum("loyal_cap"), float(int(milestone_state.get("loyal_stacks", 0))) * step)

# Al cerrar un día completado: actualiza Cliente fiel.
func milestone_on_day_closed(progress: float, target: float) -> void:
	var step: float = milestone_sum("loyal_step")
	if step <= 0.0:
		return
	var max_stacks: int = int(round(milestone_sum("loyal_cap") / step))
	if target > 0.0 and progress >= target * (1.0 + milestone_sum("loyal_surplus")):
		milestone_state["loyal_stacks"] = mini(int(milestone_state.get("loyal_stacks", 0)) + 1, max_stacks)
	else:
		milestone_state["loyal_stacks"] = 0
	invalidate_stat_cache()

# Ahorrador: interés al cerrar el día (0.0 si no aplica), con tope sobre la meta siguiente.
func milestone_interest(money: float, next_target: float) -> float:
	var rate: float = milestone_sum("interest")
	if rate <= 0.0:
		return 0.0
	return minf(maxf(0.0, money) * rate, next_target * milestone_sum("interest_cap"))

# ----------------------------------------------------------------------------
# VISTA PREVIA de la próxima compra (en números del juego). Sin efectos secundarios:
# se simula el nivel y se restaura exactamente el estado anterior.
# ----------------------------------------------------------------------------
func preview_run_upgrade(upgrade_id: String, extra_levels: int = 1) -> Dictionary:
	var result: Dictionary = {"id": upgrade_id, "maxed": is_run_upgrade_maxed(upgrade_id), "text": "", "unlock": "", "before": "", "after": ""}
	if not run_upgrade_definitions.has(upgrade_id):
		return result
	if result["maxed"]:
		return result
	var level_before: int = int(run_upgrade_levels[upgrade_id])
	var damage_before: float = run_damage_multiplier
	var before_lines: Array = _impact_readout(upgrade_id)
	extra_levels = clampi(extra_levels, 1, 100)
	var target_level: int = level_before + extra_levels
	if UpgradeSpecializations.is_choice_level(target_level) and get_run_upgrade_choice(upgrade_id, target_level).is_empty() and not get_choice_offers(upgrade_id, target_level).is_empty():
		result["choice_tier"] = target_level
	# Simula el nivel y lee los mismos datos.
	if upgrade_id == "damage":
		for step in extra_levels:
			run_upgrade_levels[upgrade_id] = level_before + step
			run_damage_multiplier = minf(balance.factor_limit, run_damage_multiplier * get_run_damage_upgrade_next_value() / maxf(0.1, get_final_damage()))
			invalidate_stat_cache()
	run_upgrade_levels[upgrade_id] = level_before + extra_levels
	invalidate_stat_cache()
	var after_lines: Array = _impact_readout(upgrade_id)
	# Restaura el estado exacto.
	run_upgrade_levels[upgrade_id] = level_before
	run_damage_multiplier = damage_before
	invalidate_stat_cache()
	result["before"] = str(before_lines[0])
	result["after"] = str(after_lines[0])
	result["text"] = _format_impact(upgrade_id, before_lines, after_lines)
	result["chips"] = _impact_chips(upgrade_id, before_lines, after_lines)
	return result

# Cambios numéricos de la próxima compra como fichas visuales: [{"icon": clave de icono, "text": "antes → después"}].
func _impact_chips(upgrade_id: String, before: Array, after: Array) -> Array[Dictionary]:
	var chips: Array[Dictionary] = []
	match upgrade_id:
		"damage":
			chips.append({"icon": "stat_hardness", "text": "%s → %s" % [before[0], after[0]]})
			chips.append({"icon": "power", "text": "%s → %s" % [before[2], after[2]]})
		"energy_max":
			chips.append({"icon": "stat_energy_cost", "text": "%s → %s" % [before[0], after[0]]})
		"luck":
			chips.append({"icon": "stat_jackpot", "text": "%s%% → %s%%" % [before[0], after[0]]})
			chips.append({"icon": "stat_golden", "text": "%s%% → %s%%" % [before[1], after[1]]})
		"money":
			chips.append({"icon": "money", "text": "%s → %s" % [before[0], after[0]]})
		"launch_rate":
			chips.append({"icon": "rate", "text": "%s → %s" % [before[0], after[0]]})
	return chips

# Datos que muestra la línea de impacto: [clave de ordenación/texto base, ...valores].
func _impact_readout(upgrade_id: String) -> Array:
	match upgrade_id:
		"damage":
			var hardest_id: String = ""
			var hardest_hp: float = 0.0
			for recipe_id: String in GameManager.get_available_recipe_ids():
				var hp: float = floorf(RecipeDatabase.get_recipe_data(recipe_id).max_hp * get_block_hardness_multiplier())
				if hp >= hardest_hp:
					hardest_hp = hp
					hardest_id = recipe_id
			var recipe_name: String = RecipeDatabase.get_recipe_data(hardest_id).display_name if hardest_id != "" else "Cubo"
			return [str(ceili(hardest_hp / maxf(0.01, get_final_damage()))), recipe_name, UiTheme.format_stat(get_final_damage())]
		"energy_max":
			return [str(int(floorf(get_final_max_energy() / maxf(0.01, get_final_energy_cost()))))]
		"luck":
			return [UiTheme.format_stat(get_final_jackpot_bonus() * 100.0), UiTheme.format_stat(get_golden_gummy_chance() * 100.0)]
		"money":
			var best_id: String = ""
			var best_price: int = -1
			for recipe_id: String in GameManager.get_available_recipe_ids():
				var price: int = RecipeDatabase.get_recipe_data(recipe_id).price
				if price > best_price:
					best_price = price
					best_id = recipe_id
			var reward: float = 0.0
			if best_id != "":
				var block: RecipeData = RecipeDatabase.create_block_recipe(best_id)
				reward = (block.min_reward + block.max_reward) * 0.5 * get_final_money_multiplier()
			# Con premios pequeños se muestran dos decimales para que el cambio se vea.
			return ["$" + (("%.2f" % reward) if reward < 10.0 else UiTheme.format_money(reward))]
		"launch_rate":
			return [str(int(floorf(get_final_launch_rate() * GameManager.get_round_time())))]
	return ["", ""]

func _format_impact(upgrade_id: String, before: Array, after: Array) -> String:
	match upgrade_id:
		"damage":
			# Si los golpes no cambian todavía, se muestra igualmente la potencia que sube.
			if str(before[0]) == str(after[0]):
				return "%s: %s golpes · Potencia %s → %s" % [before[1], before[0], before[2], after[2]]
			return "%s: %s → %s golpes" % [before[1], before[0], after[0]]
		"energy_max":
			return "%s → %s golpes por ronda" % [before[0], after[0]]
		"luck":
			return "Jackpot %s%% → %s%% · Doradas %s%% → %s%%" % [before[0], after[0], before[1], after[1]]
		"money":
			return "Premio por cubo: %s → %s" % [before[0], after[0]]
		"launch_rate":
			return "%s → %s cubos por ronda" % [before[0], after[0]]
	return ""

# Efecto de negocio con las mismas reglas que un comodín (especialidades).
func apply_run_effect(effect_type: String, effect_value: float) -> void:
	_apply_card_effect(effect_type, effect_value)
	invalidate_stat_cache()
	emit_signal("stats_updated")

# Comodines de una familia activos en este negocio.
func get_family_count(family: String) -> int:
	var count: int = 0
	for entry: Dictionary in active_cards:
		var card: Dictionary = CardDatabase.get_card(str(entry.get("id", "")))
		if not card.is_empty() and CardDatabase.family_of(card["effect_type"]) == family:
			count += 1
	return count

# Texto "antes → después" del dato que cambia un comodín, calculado con las
# fórmulas reales (aplica y revierte el mismo efecto).
func preview_card(effect_type: String, effect_value: float) -> String:
	var before: Array = _stat_readout(effect_type)
	_apply_card_effect(effect_type, effect_value)
	invalidate_stat_cache()
	var after: Array = _stat_readout(effect_type)
	_apply_card_effect(effect_type, -effect_value)
	invalidate_stat_cache()
	if before[1] == after[1]:
		return str(before[0]) + ": " + str(after[1])
	return "%s:  %s  →  %s" % [before[0], before[1], after[1]]

func _stat_readout(effect_type: String) -> Array:
	var percent := func(value: float) -> String: return UiTheme.format_stat(value * 100.0) + "%"
	var times := func(value: float) -> String: return "x%.2f" % value
	match effect_type:
		"damage": return ["Potencia", UiTheme.format_stat(get_final_damage())]
		"energy_max": return ["Resistencia", UiTheme.format_stat(get_final_max_energy())]
		"energy_cost": return ["Coste por golpe", "%.2f" % get_final_energy_cost()]
		"money": return ["Ganancias", times.call(get_final_money_multiplier())]
		"reward_min": return ["Premio mínimo", times.call(card_reward_min_multiplier)]
		"reward_max": return ["Premio máximo", times.call(card_reward_max_multiplier)]
		"jackpot": return ["Jackpot", percent.call(get_final_jackpot_bonus())]
		"jackpot_multiplier": return ["Premio Jackpot", times.call(get_final_jackpot_multiplier())]
		"crit_chance": return ["Crítico", percent.call(get_final_critical_chance())]
		"golden_gummy_chance": return ["Doradas", "%.2f%%" % (get_golden_gummy_chance() * 100.0)]
		"launch_rate": return ["Cubos por segundo", "%.2f" % get_final_launch_rate()]
		"block_hardness": return ["Dureza", times.call(get_block_hardness_multiplier())]
		"order_target": return ["Meta", times.call(get_order_target_multiplier())]
		"tool_price": return ["Precio herramientas", times.call(_capped(card_tool_price_multiplier, "tool_price"))]
		"recipe_price": return ["Precio recetas", times.call(_capped(card_recipe_price_multiplier, "recipe_price"))]
		"upgrade_price", "all_prices": return ["Precio mejoras", times.call(_capped(card_upgrade_price_multiplier, "upgrade_price"))]
		"streak_bonus": return ["Bonus de racha", "+%.1f" % card_streak_bonus]
		"candy_break_chance": return ["Romper terrón", percent.call(card_candy_break_chance)]
		"first_candy_free": return ["Terrón gratis", "sí" if has_first_candy_free() else "no"]
		"streak_keep": return ["Racha entre días", "sí" if has_streak_keep() else "no"]
	return ["Reputación diaria", UiTheme.format_stat(1.0 + card_prestige_bonus)]

func apply_card_upgrade(card_id: String, effect_type: String, effect_value: Variant, card_title: String = "") -> void:
	active_cards.append({"id": card_id, "title": card_title})
	SaveManager.discover_card(card_id)
	# Logros de comodines descubiertos.
	var rarity: String = "Común"
	for card in CardDatabase.ALL_CARDS:
		if str(card["id"]) == str(card_id):
			rarity = str(card["rarity"])
			break
	var discovered_count: int = SaveManager.get_discovered_cards().size()
	AchievementManager.set_metric("cards_discovered", discovered_count)
	match rarity:
		"Rara":
			AchievementManager.record_metric("cards_rare", 1)
		"Épica":
			AchievementManager.record_metric("cards_epic", 1)
		"Legendaria":
			AchievementManager.record_metric("cards_legendary", 1)
		"Mítico":
			AchievementManager.set_flag("discover_mythic")
	if effect_type == "multi":
		for effect in effect_value:
			_apply_card_effect(str(effect["type"]), float(effect["value"]))
	else:
		_apply_card_effect(effect_type, float(effect_value))
	invalidate_stat_cache()
	emit_signal("stats_updated")
	_grant_family_bonus(effect_type)

# Cada tercer comodín de una familia concede su bonus (acumulable).
func _grant_family_bonus(effect_type: String) -> void:
	var family: String = CardDatabase.family_of(effect_type)
	var count: int = get_family_count(family)
	if count > 0 and count % CardDatabase.SET_SIZE == 0:
		var bonus: Array = CardDatabase.FAMILIES[family]["bonus"]
		_apply_card_effect(str(bonus[0]), float(bonus[1]))
		invalidate_stat_cache()
		emit_signal("stats_updated")

func _apply_card_effect(effect_type: String, effect_value: float) -> void:
	if not is_finite(effect_value):
		return
	match effect_type:
		"damage":
			card_damage_multiplier += effect_value
		"energy_max":
			card_energy_multiplier += effect_value
		"money":
			card_money_multiplier += effect_value
		"jackpot":
			card_jackpot_bonus += effect_value
		"jackpot_multiplier":
			card_jackpot_multiplier_bonus += effect_value
		"crit_chance":
			card_crit_chance += effect_value
		"launch_rate":
			card_launch_rate_multiplier += effect_value
		"reward_min":
			card_reward_min_multiplier += effect_value
		"reward_max":
			card_reward_max_multiplier += effect_value
		"block_hardness":
			card_block_hardness_multiplier += effect_value
		"energy_cost":
			card_energy_cost_multiplier += effect_value
		"tool_price":
			card_tool_price_multiplier += effect_value
		"recipe_price":
			card_recipe_price_multiplier += effect_value
		"upgrade_price":
			card_upgrade_price_multiplier += effect_value
		"order_target":
			card_order_target_multiplier += effect_value
		"golden_gummy_chance":
			card_golden_gummy_chance += effect_value
		"all_prices":
			card_tool_price_multiplier += effect_value
			card_recipe_price_multiplier += effect_value
			card_upgrade_price_multiplier += effect_value
		"streak_bonus":
			card_streak_bonus += effect_value
		"candy_break_chance":
			card_candy_break_chance += effect_value
		"prestige":
			card_prestige_bonus += effect_value
		"first_candy_free":
			card_first_candy_free += int(effect_value)
		"streak_keep":
			card_streak_keep += int(effect_value)

# ----------------------------------------------------------------------------
# MEJORAS DE PRESTIGIO (permanentes, compradas con reputación/estrellas)
# ----------------------------------------------------------------------------
# Se guardan en SaveManager (prestige_levels) y NO se resetean nunca. Son
# ACUMULATIVAS e infinitas (no tienen max_level): cada compra sube el nivel y
# el efecto crece con él. Se generan puntos de reputación por cada día
# completado (ver GameManager): 1 ⭐ base por día + bonus de comodines ACTIVOS.
# Cada mejora vive en res://data/prestige/<id>.tres (recurso PrestigeUpgradeData,
# editable en el inspector). Los precios por nivel usan el coste base del .tres
# y crecen ×1.5 por nivel (ver data/config/game_balance.tres).
var prestige_definitions: Dictionary = {}

# Factor de crecimiento del precio de prestigio por nivel (ver data/config/game_balance.tres).
func get_prestige_upgrade_cost(upgrade_id: String) -> float:
	if not prestige_definitions.has(upgrade_id):
		return 999999.0
	var def: PrestigeUpgradeData = prestige_definitions[upgrade_id]
	var current_lvl: int = SaveManager.get_prestige_level(upgrade_id)
	# Los valores no se hardcodean por nivel: el precio crece con la fórmula.
	var n: float = float(maxi(current_lvl, 0))
	var logarithm: float = log(maxf(0.01, def.cost)) + 2.0 * log(1.0 + n / 10.0) + minf(n, 20.0) * log(1.12)
	return purchase_cost(_bounded_exp(logarithm, balance.numeric_limit))

func is_prestige_upgrade_maxed(upgrade_id: String) -> bool:
	if not prestige_definitions.has(upgrade_id):
		return true
	var def: PrestigeUpgradeData = prestige_definitions[upgrade_id]
	if def.max_level == 0:
		var current: float = get_permanent_stat(upgrade_id)
		var next: float = get_permanent_stat(upgrade_id, SaveManager.get_prestige_level(upgrade_id) + 1)
		return is_equal_approx(current, next)
	return def.max_level > 0 and SaveManager.get_prestige_level(upgrade_id) >= def.max_level

# Niveles de mejora (no de ventajas) comprados en una rama del árbol.
func get_branch_levels(branch: String) -> int:
	var total: int = 0
	for key: String in prestige_definitions:
		var def: PrestigeUpgradeData = prestige_definitions[key]
		if def.branch == branch and def.max_level == 0:
			total += SaveManager.get_prestige_level(key)
	return total

func is_prestige_upgrade_unlocked(upgrade_id: String) -> bool:
	if not prestige_definitions.has(upgrade_id):
		return false
	var def: PrestigeUpgradeData = prestige_definitions[upgrade_id]
	return get_branch_levels(def.branch) >= def.required_branch_levels

func buy_prestige_upgrade(upgrade_id: String) -> bool:
	if is_prestige_upgrade_maxed(upgrade_id) or not is_prestige_upgrade_unlocked(upgrade_id):
		return false
	var cost: float = get_prestige_upgrade_cost(upgrade_id)
	if SaveManager.purchase_prestige_level(upgrade_id, cost):
		AchievementManager.record_metric("prestige_spent", cost)
		AchievementManager.record_metric("prestige_bought", 1)
		invalidate_stat_cache()
		emit_signal("stats_updated")
		return true
	return false
