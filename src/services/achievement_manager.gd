extends Node
# ============================================================================
# AchievementManager (Autoload / Singleton)
# ----------------------------------------------------------------------------
# Sistema de LOGROS del juego. Gestiona:
#   - La TABLA de todos los logros (DEFINITIONS), >100 desde la primera versión.
#   - El PROGRESO de cada logro (métricas globales que suman durante toda la
#     partida y entre partidas).
#   - El ESTADO de desbloqueo (persistente, guardado en SaveManager.save_data).
#   - El evento seamless quando un logro se desbloquea (signal achievement_unlocked)
#     para que el HUD muestre la notificación durante la partida.
#
# Design:
#   - kind == "counter" : logros de cantidad/progreso gradual. Progreso =
#     metrics[metric]. Se desbloquea cuando progress >= target. Solo estos
#     usan barra de progreso en la UI.
#   - kind == "flag"    : logros binarios/seguidos/graciosos/easter-egg. Se
#     desbloquean cuando el flag correspondiente se marca con set_flag().
# Las métricas y flags se persisten para que el progreso no se pierda nunca.
# ============================================================================

signal achievement_unlocked(id: String, def: Dictionary)

const SAVE_KEY := "achievements"

# Cuando es true, los desbloqueos se registran PERO no emiten la señal. Se
# gestiona de forma pareada en evaluate_all(suppress_notifications) para
# cubrir el desbloqueo retroactivo silencioso al arrancar.
var _suppress_notifications: bool = false

# Guardado deferred: en lugar de escribir a disco en cada metric/flag update
# (que puede ocurrir 60+ veces por segundo durante rachas largas), se acumulan
# los cambios y se persisten con un debounce de 0.5s.
const SAVE_DEBOUNCE: float = 0.5
var _save_pending: bool = false
var _save_timer: float = 0.0

# ---------------------------------------------------------------------------
# TABLA DE LOGROS
# ---------------------------------------------------------------------------
# Campos:
#   id, name, desc, icon.
#   cat: categoría visual (cantidad | objetivo | estilo | gracioso | secreto).
#   kind: "counter" (progreso gradual) o "flag" (binario).
#   metric: para kind=="counter", clave de la métrica que mide el progreso.
#   target: para kind=="counter", valor objetivo.
#   flag: para kind=="flag", nombre del flag que lo desbloquea.
# Los logros forman cadenas por tema; "tier" (1 bronce, 2 plata, 3 oro,
# 4 platino) fija la reputación que se entrega al desbloquearlos. Los IDs
# anteriores se conservan: lo que ya estaba desbloqueado sigue contando.
# "secret" oculta nombre y condición hasta conseguirlo; "cosmetic" añade un
# color de trazo (ver src/models/catalogs/cosmetics.gd).
const TIER_NAMES: Array[String] = ["", "Bronce", "Plata", "Oro", "Platino"]
const TIER_COLORS: Array[Color] = [Color.WHITE, Color("#e0955a"), Color("#cfd8ea"), Color("#ffd54a"), Color("#8ff5e2")]
const DEFINITIONS: Array[Dictionary] = [
	{"id":"primer_dia","name":"Persiana arriba","desc":"Llega al día 5.","chain":"Días","tier":1,"reward":1,"kind":"counter","metric":"best_day","target":5},
	{"id":"quincena","name":"Media quincena","desc":"Llega al día 15.","chain":"Días","tier":2,"reward":3,"kind":"counter","metric":"best_day","target":15},
	{"id":"mes_entero","name":"Mes entero","desc":"Llega al día 30.","chain":"Días","tier":2,"reward":3,"kind":"counter","metric":"best_day","target":30,"cosmetic":"menta"},
	{"id":"mes_y_medio","name":"Cincuenta días dulces","desc":"Llega al día 50.","chain":"Días","tier":3,"reward":8,"kind":"counter","metric":"best_day","target":50},
	{"id":"centenario","name":"Centenario","desc":"Llega al día 100, la gran meta.","chain":"Días","tier":4,"reward":20,"kind":"counter","metric":"best_day","target":100,"cosmetic":"dorado"},
	{"id":"centenario_cincuenta","name":"Siglo y medio","desc":"Llega al día 150.","chain":"Días","tier":4,"reward":20,"kind":"counter","metric":"best_day","target":150},
	{"id":"aprendiz_de_gelatina","name":"Aprendiz de gelatina","desc":"Produce 300 gomitas en total.","chain":"Producción","tier":1,"reward":1,"kind":"counter","metric":"gummies_produced","target":300},
	{"id":"recolector","name":"Coleccionista de gomitas","desc":"Produce 2.000 gomitas en total.","chain":"Producción","tier":2,"reward":3,"kind":"counter","metric":"gummies_produced","target":2000},
	{"id":"experto_en_gelatina","name":"Experto en gelatina","desc":"Produce 10.000 gomitas en total.","chain":"Producción","tier":3,"reward":8,"kind":"counter","metric":"gummies_produced","target":10000},
	{"id":"leyenda_gummy","name":"Leyenda gummy","desc":"Produce 50.000 gomitas en total.","chain":"Producción","tier":4,"reward":20,"kind":"counter","metric":"gummies_produced","target":50000},
	{"id":"alcanzando_metas","name":"Primeros beneficios","desc":"Genera $2.000 en total.","chain":"Fortuna","tier":1,"reward":1,"kind":"counter","metric":"money_total","target":2000},
	{"id":"millonario_gummy","name":"Millonario gummy","desc":"Genera $100.000 en total.","chain":"Fortuna","tier":2,"reward":3,"kind":"counter","metric":"money_total","target":100000},
	{"id":"gran_inversor","name":"Gran inversor","desc":"Genera $10 millones en total.","chain":"Fortuna","tier":3,"reward":8,"kind":"counter","metric":"money_total","target":10000000},
	{"id":"magnate_gummy","name":"Magnate gummy","desc":"Genera $1.000 millones en total.","chain":"Fortuna","tier":4,"reward":20,"kind":"counter","metric":"money_total","target":1000000000},
	{"id":"racha_de_10","name":"Mano firme","desc":"Encadena 40 gomitas.","chain":"Racha","tier":1,"reward":1,"kind":"counter","metric":"max_streak","target":40},
	{"id":"racha_de_30","name":"Cien seguidas","desc":"Encadena 100 gomitas.","chain":"Racha","tier":2,"reward":3,"kind":"counter","metric":"max_streak","target":100,"cosmetic":"miel"},
	{"id":"imparable","name":"Imparable","desc":"Encadena 250 gomitas.","chain":"Racha","tier":3,"reward":8,"kind":"counter","metric":"max_streak","target":250},
	{"id":"cinco_en_uno","name":"Cinco en uno","desc":"Rompe 5 cubos con un solo trazo.","chain":"Trazos","tier":2,"reward":3,"kind":"counter","metric":"multi_break_5","target":1},
	{"id":"trazo_maestro","name":"Trazo maestro","desc":"Rompe 3 o más cubos de un trazo, 25 veces.","chain":"Trazos","tier":2,"reward":3,"kind":"counter","metric":"big_combos","target":25,"cosmetic":"uva"},
	{"id":"torbellino","name":"Torbellino","desc":"Rompe 3 o más cubos de un trazo, 200 veces.","chain":"Trazos","tier":3,"reward":8,"kind":"counter","metric":"big_combos","target":200},
	{"id":"gran_venta_inicial","name":"Gran venta","desc":"Consigue 15 Jackpots.","chain":"Jackpot","tier":1,"reward":1,"kind":"counter","metric":"jackpots","target":15},
	{"id":"favorito_de_fortuna","name":"Favorito de la fortuna","desc":"Consigue 150 Jackpots.","chain":"Jackpot","tier":2,"reward":3,"kind":"counter","metric":"jackpots","target":150},
	{"id":"rey_de_la_fortuna","name":"Rey de la fortuna","desc":"Consigue 1.000 Jackpots.","chain":"Jackpot","tier":3,"reward":8,"kind":"counter","metric":"jackpots","target":1000},
	{"id":"brillo_dorado","name":"Brillo dorado","desc":"Produce 10 gomitas doradas.","chain":"Doradas","tier":1,"reward":1,"kind":"counter","metric":"golden_gummies","target":10},
	{"id":"dorado_total","name":"Dorado total","desc":"Produce 100 gomitas doradas.","chain":"Doradas","tier":3,"reward":8,"kind":"counter","metric":"golden_gummies","target":100},
	{"id":"impacto_preciso","name":"Impacto preciso","desc":"Asesta 100 golpes críticos.","chain":"Puntería","tier":1,"reward":1,"kind":"counter","metric":"crits","target":100},
	{"id":"impacto_critico","name":"Impacto crítico","desc":"Asesta 1.000 golpes críticos.","chain":"Puntería","tier":2,"reward":3,"kind":"counter","metric":"crits","target":1000},
	{"id":"dia_perfecto","name":"Sin tropiezos","desc":"Completa 5 días sin tocar un terrón de azúcar.","chain":"Limpieza","tier":1,"reward":1,"kind":"counter","metric":"clean_days","target":5},
	{"id":"semana_perfecta","name":"Pulso impecable","desc":"Completa 25 días sin tocar un terrón de azúcar.","chain":"Limpieza","tier":2,"reward":3,"kind":"counter","metric":"clean_days","target":25},
	{"id":"pedido_estrella","name":"Pedido estrella","desc":"Supera tu primer pedido especial.","chain":"Pedidos especiales","tier":1,"reward":1,"kind":"counter","metric":"special_orders","target":1},
	{"id":"chef_de_pedidos","name":"Chef de pedidos","desc":"Supera 10 pedidos especiales.","chain":"Pedidos especiales","tier":2,"reward":3,"kind":"counter","metric":"special_orders","target":10},
	{"id":"maestro_pedidos","name":"Maestro de encargos","desc":"Supera 40 pedidos especiales.","chain":"Pedidos especiales","tier":3,"reward":8,"kind":"counter","metric":"special_orders","target":40},
	{"id":"utensilios","name":"Utensilios varios","desc":"Desbloquea 3 herramientas.","chain":"Taller","tier":1,"reward":1,"kind":"counter","metric":"tools_owned","target":3},
	{"id":"utillaje_gummy","name":"Utillaje gummy","desc":"Desbloquea 6 herramientas.","chain":"Taller","tier":2,"reward":3,"kind":"counter","metric":"tools_owned","target":6},
	{"id":"coleccionista_armas","name":"Utillaje completo","desc":"Desbloquea las 10 herramientas.","chain":"Taller","tier":3,"reward":8,"kind":"counter","metric":"tools_owned","target":10},
	{"id":"recetario_inicial","name":"Recetario inicial","desc":"Desbloquea 5 recetas.","chain":"Recetario","tier":1,"reward":1,"kind":"counter","metric":"recipes_unlocked","target":5},
	{"id":"recetario_experto","name":"Recetario experto","desc":"Desbloquea 12 recetas.","chain":"Recetario","tier":2,"reward":3,"kind":"counter","metric":"recipes_unlocked","target":12},
	{"id":"recetario_completo","name":"Recetario completo","desc":"Desbloquea las 20 recetas.","chain":"Recetario","tier":3,"reward":8,"kind":"counter","metric":"recipes_unlocked","target":20},
	{"id":"baraja_inicial","name":"Manos amigas","desc":"Descubre 20 comodines.","chain":"Baraja","tier":1,"reward":1,"kind":"counter","metric":"cards_discovered","target":20},
	{"id":"baraja_surtida","name":"Baraja surtida","desc":"Descubre 50 comodines.","chain":"Baraja","tier":2,"reward":3,"kind":"counter","metric":"cards_discovered","target":50},
	{"id":"coleccionista_cartas","name":"Coleccionista de cartas","desc":"Descubre 100 comodines.","chain":"Baraja","tier":3,"reward":8,"kind":"counter","metric":"cards_discovered","target":100},
	{"id":"comprador","name":"Buen cliente","desc":"Compra 10 ofertas.","chain":"Ofertas","tier":1,"reward":1,"kind":"counter","metric":"offers_bought","target":10},
	{"id":"megacomprador","name":"Cliente de la casa","desc":"Compra 100 ofertas.","chain":"Ofertas","tier":2,"reward":3,"kind":"counter","metric":"offers_bought","target":100},
	{"id":"maestria","name":"Maestría","desc":"Compra 5 mejoras de prestigio.","chain":"Prestigio","tier":1,"reward":1,"kind":"counter","metric":"prestige_bought","target":5},
	{"id":"polimata","name":"Polímata","desc":"Compra 30 mejoras de prestigio.","chain":"Prestigio","tier":2,"reward":3,"kind":"counter","metric":"prestige_bought","target":30},
	{"id":"erudito","name":"Erudito prestigioso","desc":"Compra 100 mejoras de prestigio.","chain":"Prestigio","tier":3,"reward":8,"kind":"counter","metric":"prestige_bought","target":100},
	{"id":"primera_quiebra","name":"Primera quiebra","desc":"Tu negocio quiebra por primera vez.","chain":"Tropiezos","tier":1,"reward":1,"kind":"counter","metric":"runs_bankrupt","target":1},
	{"id":"empresario_riesgoso","name":"Empresario riesgoso","desc":"Quiebra 15 negocios.","chain":"Tropiezos","tier":2,"reward":3,"kind":"counter","metric":"runs_bankrupt","target":15},
	{"id":"dulce_tropiezo","name":"Dulce tropiezo","desc":"Golpea 100 terrones de azúcar... ¿en serio?","chain":"Tropiezos","tier":1,"reward":1,"kind":"counter","metric":"candies_hit","target":100},
	{"id":"bingo","name":"Bingo dorado","desc":"Consigue un Jackpot con una gomita dorada.","chain":"Secretos","tier":2,"reward":3,"kind":"flag","flag":"golden_jackpot","secret":true},
	{"id":"meta_ultimo_instante","name":"Sobre la campana","desc":"Alcanza la meta con 5 segundos o menos.","chain":"Secretos","tier":2,"reward":3,"kind":"flag","flag":"beat_day_rushed","secret":true},
	{"id":"combinador_dorado","name":"Combinador dorado","desc":"Ten 2 cubos dorados en pantalla a la vez.","chain":"Secretos","tier":2,"reward":3,"kind":"counter","metric":"golden_on_screen_2","target":1,"secret":true},
	{"id":"mito_gummy","name":"Mito gummy","desc":"Elige un comodín Mítico.","chain":"Secretos","tier":3,"reward":8,"kind":"flag","flag":"discover_mythic","secret":true},
	{"id":"rey_gummy","name":"Rey gummy","desc":"Produce 3 Ositos Corona.","chain":"Secretos","tier":3,"reward":8,"kind":"counter","metric":"produced_bear_crown","target":3,"secret":true},
]

# Desbloqueados desde que empezó el día (los resume la pantalla de comodines).
var _recent_unlocks: Array[String] = []

func _ready() -> void:
	_load_from_save()
	# Desbloqueo retroactivo: si el jugador tenía progreso guardado de ANTES de
	# añadirse un logro, se desbloquea al arrancar SIN notificación (el HUD aún
	# no está listo y no tendría sentido spamear toasts en el menú).
	evaluate_all(true)

func _process(delta: float) -> void:
	if not _save_pending:
		return
	_save_timer -= delta
	if _save_timer <= 0.0:
		_save_pending = false
		SaveManager.save_to_disk()

# Forza el guardado inmediato al cerrar/poner en segundo plano el juego.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _save_pending:
			_save_pending = false
			SaveManager.save_to_disk()

# ---------------------------------------------------------------------------
# Persistencia
# ---------------------------------------------------------------------------
func _load_from_save() -> void:
	if not SaveManager.save_data.has(SAVE_KEY):
		SaveManager.save_data[SAVE_KEY] = {"unlocked": [], "metrics": {}, "flags": {}}

func get_unlocked_ids() -> Array:
	return SaveManager.save_data[SAVE_KEY]["unlocked"]

func get_metrics() -> Dictionary:
	return SaveManager.save_data[SAVE_KEY]["metrics"]

func get_flags() -> Dictionary:
	return SaveManager.save_data[SAVE_KEY]["flags"]

func _persist() -> void:
	_save_pending = true
	_save_timer = SAVE_DEBOUNCE

func reset_all() -> void:
	SaveManager.save_data[SAVE_KEY] = {"unlocked": [], "metrics": {}, "flags": {}}
	_save_pending = false
	_save_timer = 0.0
	SaveManager.save_to_disk()

# ---------------------------------------------------------------------------
# Métricas (progreso) 
# ---------------------------------------------------------------------------
func get_metric(key: String) -> float:
	return float(get_metrics().get(key, 0.0))

func record_metric(key: String, amount: float = 1.0) -> void:
	var metrics := get_metrics()
	metrics[key] = get_metric(key) + amount
	_persist()
	_evaluate_affected(key)

func set_metric(key: String, value: float) -> void:
	var metrics := get_metrics()
	metrics[key] = float(value)
	_persist()
	_evaluate_affected(key)

func get_flag(key: String) -> bool:
	return bool(get_flags().get(key, false))

func set_flag(key: String) -> void:
	if get_flag(key):
		return
	var flags := get_flags()
	flags[key] = true
	_persist()
	_evaluate_flag(key)

# Re-evalúa los logros counter que dependen de la métrica {name}.
func _evaluate_affected(metric_name: String) -> void:
	for def in DEFINITIONS:
		if def.get("kind", "counter") == "counter" and def.get("metric", "") == metric_name:
			_check(def)

# Re-evalúa los logros flag que dependen del flag {name}.
func _evaluate_flag(flag_name: String) -> void:
	for def in DEFINITIONS:
		if def.get("kind", "") == "flag" and def.get("flag", "") == flag_name:
			_check(def)

# Re-evalúa TODOS los logros (se llama al cargar y al marcar un flag global).
func evaluate_all(suppress_notifications: bool = false) -> void:
	var previous: bool = _suppress_notifications
	_suppress_notifications = suppress_notifications
	for def in DEFINITIONS:
		_check(def)
	_suppress_notifications = previous

func is_unlocked(id: String) -> bool:
	return id in get_unlocked_ids()

# Comprueba un logro y lo desbloquea si procede. No hace nada si ya está.
func _check(def: Dictionary) -> void:
	var id: String = str(def.get("id", ""))
	if is_unlocked(id):
		return
	var done: bool = false
	if def.get("kind", "counter") == "counter":
		done = get_metric(str(def.get("metric", ""))) >= float(def.get("target", 1))
	else:
		done = get_flag(str(def.get("flag", "")))
	if done:
		var unlocked := get_unlocked_ids()
		unlocked.append(id)
		_persist()
		SaveManager.add_prestige_points(float(def.get("reward", 0)))
		if not _suppress_notifications:
			_recent_unlocks.append(str(def.get("name", "")))
			achievement_unlocked.emit(id, def)

func get_definition(id: String) -> Dictionary:
	for def: Dictionary in DEFINITIONS:
		if def["id"] == id:
			return def
	return {}

# Cuántos de los logros vigentes están desbloqueados (los retirados no cuentan).
func get_unlocked_count() -> int:
	var count: int = 0
	for def: Dictionary in DEFINITIONS:
		if is_unlocked(def["id"]):
			count += 1
	return count

# Entrega y vacía la lista de nombres desbloqueados recientemente.
func take_recent_unlocks() -> Array[String]:
	var recent: Array[String] = _recent_unlocks.duplicate()
	_recent_unlocks.clear()
	return recent

# Progreso de un logro para la UI: devuelve (progreso, target, desbloqueado).
# Para los "flag" devuelve (1, 1, desbloqueado) (no tienen barra).
func get_progress(id: String) -> Dictionary:
	var unlocked: bool = is_unlocked(id)
	for def in DEFINITIONS:
		if str(def.get("id", "")) != id:
			continue
		if def.get("kind", "counter") == "counter":
			return {"progress": get_metric(str(def.get("metric", ""))), "target": float(def.get("target", 1)), "unlocked": unlocked}
		return {"progress": 1.0, "target": 1.0, "unlocked": unlocked}
	return {"progress": 0.0, "target": 1.0, "unlocked": unlocked}

# Muestra el progreso como texto ("fraction" o "value").
func get_progress_text(id: String) -> String:
	var p := get_progress(id)
	if p["unlocked"]:
		return "COMPLETADO"
	if p["target"] <= 1.0:
		return "PENDIENTE"
	var cur: float = p["progress"]
	var tgt: float = p["target"]
	return UiTheme.format_count(cur) + " / " + UiTheme.format_count(tgt)
