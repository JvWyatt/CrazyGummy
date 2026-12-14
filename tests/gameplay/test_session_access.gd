extends SceneTree
## Ejecutar con XDG_DATA_HOME aislado: los autoloads del proyecto sí usan disco.
const ACCESS: Script = preload("res://src/services/session_access.gd")
var checks := 0
var failures := 0
var now := 100000

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _new(profile: Dictionary = {}) -> Node:
	var access: Node = ACCESS.new()
	access.set_clock(func() -> int: return now)
	access.initialize(profile)
	return access

func _run() -> void:
	var access := _new()
	_check(access.tickets == 5 and not access.infinite_tickets and access.ads_enabled, "Por defecto se comporta como Básico")
	access.set_debug_overrides(true, false, true)
	access.register_run_end("dev", true, 200.0)
	_check(access.tickets == 5, "Infinito no consume")
	access.initialize({})
	access.set_debug_overrides(false, false, true)
	_check(access.register_run_end("quit", false, 900.0), "Registra salida voluntaria")
	_check(access.tickets == 5, "Salida y guardado no consumen")
	_check(access.register_run_end("first", true, 120.0), "Primera derrota")
	_check(access.tickets == 4 and access.request_ad(ACCESS.INTERSTITIAL).is_empty(), "Primera derrota libre de anuncios")
	_check(not access.register_run_end("first", true, 120.0) and access.tickets == 4, "Cierre idempotente")
	access.register_run_end("short", true, 119.9)
	_check(access.request_ad(ACCESS.INTERSTITIAL).is_empty(), "Duración inferior a 120 no anuncia")
	access.register_run_end("long", true, 120.0)
	var ad: String = access.request_ad(ACCESS.INTERSTITIAL)
	_check(ad.is_empty(), "Nunca se admiten anuncios automáticos")
	ad = access.request_ad(ACCESS.REWARDED)
	_check(access.request_ad(ACCESS.REWARDED).is_empty(), "Solo un anuncio pendiente")
	_check(access.resolve_ad(ad, ACCESS.CANCELLED) and access.tickets == 2, "Cerrar anuncio voluntario no premia")
	_check(not access.resolve_ad(ad, ACCESS.COMPLETED), "Callback repetido no resuelve")
	access.register_run_end("cooldown", true, 200.0)
	_check(access.request_ad(ACCESS.INTERSTITIAL).is_empty(), "Cooldown 180 segundos")
	now += 180
	access.register_run_end("post100_real_defeat", true, 200.0)
	ad = access.request_ad(ACCESS.INTERSTITIAL)
	_check(ad.is_empty() and not access.can_start_run(), "Derrota real post100 consume pero nunca anuncia automáticamente")
	access.resolve_ad(ad, ACCESS.CANCELLED)
	ad = access.request_ad(ACCESS.REWARDED)
	_check(not ad.is_empty(), "Rewarded disponible con cero")
	_check(not access.resolve_ad(ad, "unknown"), "Outcome desconocido no resuelve")
	access.resolve_ad(ad, ACCESS.CANCELLED)
	_check(access.tickets == 0, "Cerrar rewarded nunca premia")
	ad = access.request_ad(ACCESS.REWARDED)
	_check(access.resolve_ad(ad, ACCESS.COMPLETED) and access.tickets == 1, "Completion explícita suma un ticket")
	_check(not access.resolve_ad(ad, ACCESS.COMPLETED) and access.tickets == 1, "No duplica premio")
	for i in range(4):
		ad = access.request_ad(ACCESS.REWARDED)
		_check(not ad.is_empty() and access.resolve_ad(ad, ACCESS.COMPLETED), "Rewarded sin cooldown artificial")
	_check(access.tickets == 5 and access.request_ad(ACCESS.REWARDED).is_empty(), "Tope cinco")
	access.register_run_end("recovery", true, 0.0)
	now += 1799
	_check(access.seconds_to_next_ticket() == 1 and access.tickets == 4, "Frontera antes de recuperación")
	var profile: Dictionary = JSON.parse_string(JSON.stringify(access.capture_profile()))
	var restored := _new(profile)
	restored.set_debug_overrides(false, false, true)
	now += 1
	restored.refresh()
	_check(restored.tickets == 5, "Recuperación offline tras JSON")
	_check(not restored.register_run_end("recovery", true, 1000.0), "Idempotencia persiste tras reinicio")
	restored.register_run_end("rollback", true, 0.0)
	var anchor := now
	now -= 5000
	restored.refresh()
	_check(restored.tickets == 4 and restored.seconds_to_next_ticket() == 1800, "Rollback congela recuperación")
	profile = restored.capture_profile()
	var rollback := _new(profile)
	rollback.set_debug_overrides(false, false, true)
	now = anchor + 1800
	rollback.refresh()
	_check(rollback.tickets == 5, "Rollback persistido no duplica ni resta tiempo")
	rollback.register_run_end("premium_setup", true, 1.0)
	ad = rollback.request_ad(ACCESS.REWARDED)
	rollback.set_debug_overrides(false, true, true)
	_check(rollback.can_start_run() and rollback.is_unlimited(), "Premium ilimitado")
	_check(rollback.request_ad(ACCESS.REWARDED).is_empty() and rollback.request_ad(ACCESS.INTERSTITIAL).is_empty(), "Premium sin anuncios")
	_check(not rollback.resolve_ad(ad, ACCESS.COMPLETED), "Premium invalida callback pendiente")
	rollback.register_run_end("premium", true, 900.0)
	_check(rollback.tickets == 4, "Premium no consume ni rellena artificialmente")
	rollback.set_debug_overrides(false, false, false)
	_check(rollback.request_ad(ACCESS.REWARDED).is_empty(), "Ads desactivados")
	profile = rollback.capture_profile()
	_check(not profile.has("premium") and not profile.has("infinite_tickets") and not profile.has("ads_enabled"), "Overrides de debug no se persisten como compra")
	var capped := _new({"tickets": -50, "recovery_at": now})
	capped.set_debug_overrides(false, false, true)
	now += 100 * 3600
	capped.refresh()
	_check(capped.tickets == 5, "Offline largo limitado a cinco")
	capped.register_run_end("no_banked_time", true, 1.0)
	_check(capped.seconds_to_next_ticket() == 1800 and capped.tickets == 4, "Tiempo sobrante al máximo no se acumula")
	now += 1680
	capped.register_run_end("partial", true, 1.0)
	_check(capped.seconds_to_next_ticket() == 120, "Otra derrota conserva progreso parcial")
	ad = capped.request_ad(ACCESS.REWARDED)
	capped.resolve_ad(ad, ACCESS.COMPLETED)
	_check(capped.seconds_to_next_ticket() == 120, "Rewarded parcial conserva progreso")
	_check(not capped.register_run_end("", true, 1.0), "ID de negocio vacío rechazado")
	_check(not capped.resolve_ad("fake", ACCESS.COMPLETED), "Callback inventado rechazado")
	ad = capped.request_ad(ACCESS.REWARDED)
	capped.initialize({"tickets": 0, "recovery_at": now})
	_check(not capped.resolve_ad(ad, ACCESS.COMPLETED) and not capped.can_start_run(), "Recarga invalida solicitud y cero bloquea")
	capped.set_debug_overrides(false, true, true)
	_check(capped.can_start_run(), "Premium inicia incluso con cero tickets")
	# Modal real: cierre inmediato cancela; solo el botón explícito completa.
	var modal: Control = load("res://src/ui/modals/access_modal.tscn").instantiate()
	root.add_child(modal)
	modal.bind_access(rollback)
	rollback.set_debug_overrides(false, false, true)
	rollback.refresh()
	rollback.register_run_end("ui_cancel", true, 0.0)
	ad = rollback.request_ad(ACCESS.REWARDED)
	_check(modal.visible and modal._title.text == "ANUNCIO SIMULADO", "Modal rotula simulación")
	modal.close_modal()
	_check(not rollback.resolve_ad(ad, ACCESS.COMPLETED) and rollback.tickets == 4, "Cierre modal cancela callback sin premio")
	rollback.request_ad(ACCESS.REWARDED)
	_check(modal._action.text == "RECIBIR TICKET" and modal._title.text == "ANUNCIO SIMULADO", "CTA y contexto explícitos de simulación")
	modal._action.pressed.emit()
	_check(rollback.tickets == 5 and not modal.visible, "Botón explícito premia exactamente uno")
	for viewport_size: Vector2i in [Vector2i(720, 1280), Vector2i(720, 960), Vector2i(360, 640)]:
		root.size = viewport_size
		modal.open_modal()
		await process_frame
		await process_frame
		var panel := modal.get_node("Panel") as Control
		_check(panel.get_global_rect().position.y >= 0 and panel.get_global_rect().end.y <= modal.size.y, "Modal cabe en %s" % viewport_size)
		modal.close_modal()
	modal.queue_free()
	access.free()
	restored.free()
	rollback.free()
	capped.free()
	var sound := root.get_node_or_null("SoundManager")
	if sound:
		for child in sound.get_children():
			if child is AudioStreamPlayer:
				child.stop()
	await process_frame
	print("SessionAccess: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
