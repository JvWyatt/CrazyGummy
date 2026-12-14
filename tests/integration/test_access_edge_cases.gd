extends SceneTree
var checks := 0
var failures := 0
var now := 500000

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	await process_frame
	root.get_node("SoundManager").is_sound_enabled = false
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var access: SessionAccess = main.session_access
	access.set_clock(func() -> int: return now)
	for count in range(6):
		access.initialize({"tickets": count, "high_water": now, "recovery_at": now})
		main._refresh_access()
		_check(main.main_menu.ticket_bar.tickets == count, "Estado %d/5" % count)
		_check(access.can_start_run() == (count > 0), "Puerta de acceso %d/5" % count)
	access.initialize({"tickets": 0, "high_water": now, "recovery_at": now})
	for environment: Array in [[false, true], [true, false]]:
		access.set_ad_environment(environment[0], environment[1])
		main.access_modal.open_modal()
		main.access_modal._on_action()
		_check(access.tickets == 0 and main.access_modal._request_id.is_empty(), "Sin conexión/disponibilidad no solicita ni premia")
		_check(not main.access_modal._notice.text.is_empty(), "Explica indisponibilidad y recuperación")
		main.access_modal.close_modal()
	access.set_ad_environment(true, true)
	for outcome: String in [SessionAccess.CANCELLED, SessionAccess.FAILED, SessionAccess.COMPLETED]:
		var before := access.tickets
		var id := access.request_ad(SessionAccess.REWARDED)
		_check(not id.is_empty(), "Solicitud aceptada")
		_check(access.resolve_ad(id, outcome), "Resultado válido: " + outcome)
		_check(access.tickets == before + (1 if outcome == SessionAccess.COMPLETED else 0), "Solo completado premia")
		_check(not access.resolve_ad(id, SessionAccess.COMPLETED), "Callback repetido rechazado")
		main.access_modal.close_modal()
	var stale := access.request_ad(SessionAccess.REWARDED)
	access.set_debug_overrides(false, true, true)
	_check(not access.resolve_ad(stale, SessionAccess.COMPLETED), "Cambiar a Premium invalida callback")
	_check(access.request_ad(SessionAccess.REWARDED).is_empty() and access.request_ad(SessionAccess.PRESTIGE_REWARDED).is_empty(), "Premium sin anuncios")
	main.access_modal.open_modal()
	_check(main.access_modal._view == "premium" and not main.access_modal._counter_row.visible, "Premium no muestra gestión/contador de tiquetes")
	main.access_modal.close_modal()
	access.set_debug_overrides(false, false, true)
	# Suspensión y recarga JSON, un mes sin red: máximo cinco y sin reserva oculta.
	access.initialize({"tickets": 0, "high_water": now, "recovery_at": now})
	now += 900
	var profile: Dictionary = JSON.parse_string(JSON.stringify(access.capture_profile()))
	now += 30 * 86400
	access.initialize(profile)
	_check(access.tickets == 5 and access.seconds_to_next_ticket() == 0, "Ausencia prolongada llena solo hasta cinco")
	access.register_run_end("after-month", true, 1)
	_check(access.tickets == 4 and access.seconds_to_next_ticket() == 1800, "Sin regeneración acumulada al máximo")
	main.queue_free()
	await process_frame
	print("Acceso casos límite: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
