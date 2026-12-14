class_name SessionAccess
extends Node
## Acceso al negocio, independiente de Resistencia, economía y proveedores reales.
## El propietario persiste capture_profile() dentro de su JSON habitual.

signal tickets_changed(tickets: int, unlimited: bool)
signal profile_changed
signal ad_requested(request_id: String, kind: String)
signal ad_resolved(request_id: String, outcome: String)

const MAX_TICKETS := 5
## Un ticket cada 30 minutos, de uno en uno y también sin conexión.
const RECOVERY_SECONDS := 30 * 60
const REWARDED := "rewarded"
const PRESTIGE_REWARDED := "prestige_rewarded"
const INTERSTITIAL := "interstitial"
const COMPLETED := "completed"
const CANCELLED := "cancelled"
const FAILED := "failed"

var infinite_tickets := false  # solo se activa explícitamente desde Debug
var premium := false
var simulated_purchase := false
var _simulated_receipt := false
var _premium_override := -1
var _reward_lookup: Callable
var _reward_claim: Callable
var _profile_writer: Callable
var ads_enabled := true
var ad_online := true
var ad_available := true

## Entorno LOCAL del simulador; no consulta red ni proveedor comercial.
func set_ad_environment(online: bool, available: bool) -> void:
	ad_online = online
	ad_available = available
	cancel_pending()
	tickets_changed.emit(tickets, is_unlimited())

func ad_unavailable_reason() -> String:
	if premium: return "Premium no muestra anuncios."
	if not ad_online: return "Sin conexión (simulada). No se concedió recompensa."
	if not ad_available or not ads_enabled: return "Anuncio no disponible (simulado). Inténtalo de nuevo."
	return ""
var tickets := MAX_TICKETS
var _clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var _high_water := 0
var _recovery_at := 0
var _closed_runs: Dictionary = {}
var _pending: Dictionary = {}
var _request_serial := 0

func set_clock(clock: Callable) -> void:
	assert(clock.is_valid(), "Se requiere un reloj válido")
	_clock = clock

func initialize(profile: Dictionary) -> void:
	simulated_purchase = bool(profile.get("simulated_premium", false))
	_simulated_receipt = bool(profile.get("simulated_receipt", simulated_purchase))
	_update_premium()
	tickets = clampi(int(profile.get("tickets", MAX_TICKETS)), 0, MAX_TICKETS)
	_high_water = maxi(0, int(profile.get("high_water", 0)))
	var now := _now()
	_recovery_at = maxi(0, int(profile.get("recovery_at", now)))
	# Un perfil anterior/incompleto no recibe tiempo anterior a su referencia.
	_recovery_at = mini(_recovery_at, now)
	var closed: Variant = profile.get("closed_runs", {})
	_closed_runs = closed.duplicate(true) if closed is Dictionary else {}
	cancel_pending()
	refresh()
	tickets_changed.emit(tickets, is_unlimited())

func capture_profile() -> Dictionary:
	refresh()
	return {"version": 2, "simulated_premium": simulated_purchase, "simulated_receipt": _simulated_receipt,
		"tickets": tickets, "high_water": _high_water,
		"recovery_at": _recovery_at, "closed_runs": _closed_runs.duplicate(true)}

func set_debug_overrides(unlimited: bool, premium_demo: bool, enable_ads: bool) -> void:
	refresh()
	infinite_tickets = unlimited
	_premium_override = int(premium_demo)
	_update_premium()
	ads_enabled = enable_ads
	# Un cambio de política invalida anuncios pendientes; nunca concede premios.
	cancel_pending()
	tickets_changed.emit(tickets, is_unlimited())

func debug_policy() -> Dictionary:
	return {"unlimited": infinite_tickets, "premium_override": _premium_override, "ads": ads_enabled, "online": ad_online, "available": ad_available}

func restore_debug_policy(policy: Dictionary) -> void:
	infinite_tickets = bool(policy.get("unlimited", false))
	_premium_override = int(policy.get("premium_override", -1))
	ads_enabled = bool(policy.get("ads", true))
	ad_online = bool(policy.get("online", true))
	ad_available = bool(policy.get("available", true))
	_update_premium()
	cancel_pending()
	tickets_changed.emit(tickets, is_unlimited())

func _update_premium() -> void:
	premium = simulated_purchase if _premium_override < 0 else _premium_override == 1

func bind_profile_writer(writer: Callable) -> void:
	_profile_writer = writer

func activate_simulated_premium() -> bool:
	# Solo titularidad LOCAL de prueba: nunca es un recibo verificable de tienda.
	# Refrescar ANTES de cambiar titularidad: refresh puede emitir persistencia.
	var profile := capture_profile()
	var previous := [simulated_purchase, _simulated_receipt, _premium_override]
	simulated_purchase = true
	_simulated_receipt = true
	_premium_override = -1
	_update_premium()
	profile["simulated_premium"] = true
	profile["simulated_receipt"] = true
	if _profile_writer.is_valid() and not bool(_profile_writer.call(profile)):
		simulated_purchase = previous[0]
		_simulated_receipt = previous[1]
		_premium_override = previous[2]
		_update_premium()
		return false
	cancel_pending()
	_notify()
	return true

## Vuelve al modo Básico quitando la titularidad SIMULADA (el recibo local se conserva, así que
## «restaurar» puede reactivarla). No toca tickets ni reloj. Sin compras reales: solo pruebas.
func deactivate_simulated_premium() -> bool:
	var profile := capture_profile()
	var previous := [simulated_purchase, _premium_override]
	simulated_purchase = false
	_premium_override = -1
	_update_premium()
	profile["simulated_premium"] = false
	if _profile_writer.is_valid() and not bool(_profile_writer.call(profile)):
		simulated_purchase = previous[0]
		_premium_override = previous[1]
		_update_premium()
		return false
	cancel_pending()
	_notify()
	return true

func restore_simulated_premium() -> bool:
	if not _simulated_receipt:
		return false
	return activate_simulated_premium()

func bind_prestige_rewards(lookup: Callable, claim: Callable) -> void:
	_reward_lookup = lookup
	_reward_claim = claim

func prestige_reward(run_id: String) -> Dictionary:
	return _reward_lookup.call(run_id) if _reward_lookup.is_valid() else {}

func claim_prestige_reward(run_id: String) -> bool:
	var reward := prestige_reward(run_id)
	if reward.is_empty() or bool(reward.get("claimed", false)) or float(reward.get("amount", 0.0)) <= 0.0 or not _pending.is_empty():
		return false
	if premium:
		return _reward_claim.is_valid() and bool(_reward_claim.call(run_id))
	return not request_ad(PRESTIGE_REWARDED, run_id).is_empty()

func cancel_pending() -> void:
	var ids := _pending.keys()
	_pending.clear()
	for id: String in ids:
		ad_resolved.emit(id, CANCELLED)

func is_unlimited() -> bool:
	return premium or infinite_tickets

func can_start_run() -> bool:
	refresh()
	return is_unlimited() or tickets > 0

func seconds_to_next_ticket() -> int:
	refresh()
	return 0 if tickets == MAX_TICKETS else maxi(0, RECOVERY_SECONDS - (_high_water - _recovery_at))

func refresh() -> void:
	var now := _now()
	if tickets == MAX_TICKETS:
		_recovery_at = now
		return
	var recovered := int((now - _recovery_at) / RECOVERY_SECONDS)
	if recovered <= 0:
		return
	tickets = mini(MAX_TICKETS, tickets + recovered)
	_recovery_at = now if tickets == MAX_TICKETS else _recovery_at + recovered * RECOVERY_SECONDS
	_notify()

func register_run_end(run_id: String, defeated: bool, _duration: float) -> bool:
	if run_id.is_empty() or _closed_runs.has(run_id):
		return false
	refresh()
	_closed_runs[run_id] = true
	if defeated:
		if not is_unlimited() and tickets > 0:
			if tickets == MAX_TICKETS:
				_recovery_at = _high_water
			tickets -= 1
	_notify()
	return true

## Punto de integración del proveedor de anuncios: un SDK real debe escuchar
## ad_requested(id, kind), mostrar el anuncio y llamar a resolve_ad(id, COMPLETED)
## SOLO cuando el proveedor confirme la recompensa (CANCELLED/FAILED en otro caso).
## Hasta entonces AccessModal muestra un panel vacío cerrable con X.
func request_ad(kind: String, run_id: String = "") -> String:
	refresh()
	if premium or not ads_enabled or not ad_online or not ad_available or not _pending.is_empty():
		return ""
	if kind == REWARDED:
		if is_unlimited() or tickets >= MAX_TICKETS:
			return ""
	elif kind == PRESTIGE_REWARDED:
		var reward := prestige_reward(run_id)
		if reward.is_empty() or bool(reward.get("claimed", false)) or float(reward.get("amount", 0.0)) <= 0.0:
			return ""
	else:
		return ""
	_request_serial += 1
	var id := "%s:%s" % [get_instance_id(), _request_serial]
	_pending[id] = {"kind": kind, "run_id": run_id}
	profile_changed.emit()
	ad_requested.emit(id, kind)
	return id

func resolve_ad(request_id: String, outcome: String) -> bool:
	if not _pending.has(request_id) or outcome not in [COMPLETED, CANCELLED, FAILED]:
		return false
	var request: Dictionary = _pending[request_id]
	var kind: String = request["kind"]
	_pending.erase(request_id)
	refresh()
	if outcome == COMPLETED and kind == REWARDED and not premium and ads_enabled and not is_unlimited():
		tickets = mini(MAX_TICKETS, tickets + 1)
		if tickets == MAX_TICKETS:
			_recovery_at = _high_water
		_notify()
	if outcome == COMPLETED and kind == PRESTIGE_REWARDED:
		if premium or not ads_enabled or not _reward_claim.is_valid() or not bool(_reward_claim.call(request["run_id"])):
			ad_resolved.emit(request_id, FAILED)
			return false
	ad_resolved.emit(request_id, outcome)
	return true

func _now() -> int:
	# Retroceder el reloj no resta tiempo ni permite recuperar dos veces.
	_high_water = maxi(_high_water, maxi(0, int(_clock.call())))
	return _high_water

func _notify() -> void:
	tickets_changed.emit(tickets, is_unlimited())
	profile_changed.emit()
