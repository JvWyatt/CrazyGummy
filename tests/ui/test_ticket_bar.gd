extends SceneTree
## Barra de tickets, panel «+» y duplicación de recompensa (Básico y Premium).
## Ejecutar con datos aislados (tools/validation/run_checks.py).
var checks := 0
var failures := 0
var now := 200000

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	await process_frame
	var save: Node = root.get_node("SaveManager")
	save.reset_save()
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var access: SessionAccess = main.session_access
	var menu: Node = main.main_menu
	var bar: Control = menu.ticket_bar
	access.set_clock(func() -> int: return now)
	access.initialize({"tickets": 5, "high_water": now, "recovery_at": now})
	access.set_debug_overrides(false, false, true)
	main._refresh_access()
	_check(bar != null and bar.counter_label != null and bar.visible, "El HUD de tiquete tiene contador central en Básico")
	_check(bar.counter_label.text == "5/5" and bar.perimeter_length() > 200, "Contador real y perímetro cóncavo, no anillo")
	for index in range(5):
		var points: PackedVector2Array = bar.segment_points(index * bar.perimeter_length() / 5.0, (index + 1) * bar.perimeter_length() / 5.0)
		var length := 0.0
		for point_index in range(points.size() - 1):
			length += points[point_index].distance_to(points[point_index + 1])
		_check(points.size() >= 2 and absf(length - bar.perimeter_length() / 5.0) < 0.01, "Cinco segmentos de igual longitud sobre el contorno")
	_check(menu.get_node_or_null("CenterVBox/ButtonsVBox/AccessButton") == null and not menu.has_signal("open_premium_requested") and not menu.has_signal("last_result_requested"), "Sin botones de tickets/Premium ni «Último negocio» en el menú")
	_check(bar.tickets == 5 and bar.recovery_fraction == 0.0 and not bar._shows_badge(), "5 tickets: anillo completo, sin regeneración ni «+»")
	# Parcial: se vacían de derecha a izquierda y aparece la cuenta atrás.
	access.register_run_end("loss:1", true, 10.0)
	access.register_run_end("loss:2", true, 10.0)
	main._refresh_access()
	_check(access.tickets == 3 and bar.tickets == 3 and bar.time_text() == "30:00" and bar.recovery_fraction == 0.0, "3 tickets: contador 3 y 30:00 para el siguiente")
	now += 1799
	main._refresh_access()
	_check(bar.time_text() == "00:01" and access.tickets == 3 and bar.recovery_fraction > 0.99, "Cuenta atrás hasta el límite exacto; el segmento casi lleno")
	now += 1
	access.refresh()
	main._refresh_access()
	_check(access.tickets == 4 and bar.tickets == 4 and bar.time_text() == "30:00", "Se recupera uno y el HUD se actualiza")
	# Cerrar y reabrir: el progreso parcial no se reinicia.
	now += 900
	var saved: Dictionary = JSON.parse_string(JSON.stringify(access.capture_profile()))
	now += 600
	access.initialize(saved)
	main._refresh_access()
	_check(access.tickets == 4 and bar.time_text() == "05:00" and absf(bar.recovery_fraction - 25.0 / 30.0) < 0.01, "Reabrir conserva el tiempo parcial (25 de 30 min)")
	# Cero tickets.
	for index in 4:
		access.register_run_end("zero:%d" % index, true, 1.0)
	main._refresh_access()
	_check(access.tickets == 0 and bar.tickets == 0 and bar._shows_badge() and not access.can_start_run(), "0 tickets: contador 0, «+» destacado y no se puede jugar")
	# El «+» abre el panel con las dos opciones.
	bar.pressed.emit()
	_check(main.access_modal.visible and main.access_modal._action.visible and main.access_modal._premium_button.visible, "tocar el HUD abre el panel con anuncio y Premium")
	_check(main.access_modal._action.text.begins_with("VER ANUNCIO") and main.access_modal._premium_button.text.begins_with("PREMIUM"), "Opciones A y B rotuladas")
	# Anuncio: cerrar con X no concede; completar sí, una sola vez.
	main.access_modal._action.pressed.emit()
	_check(main.access_modal._view == "ad" and main.access_modal.visible, "El anuncio se muestra en un panel")
	main.access_modal._close.pressed.emit()
	_check(access.tickets == 0 and not main.access_modal.visible, "Cerrar con X no concede ticket")
	bar.pressed.emit()
	main.access_modal._action.pressed.emit()
	main.access_modal._action.pressed.emit()
	_check(access.tickets == 1, "Completar concede exactamente un ticket")
	# Nunca más de cinco.
	for index in 8:
		var id: String = access.request_ad(SessionAccess.REWARDED)
		if not id.is_empty():
			access.resolve_ad(id, SessionAccess.COMPLETED)
	_check(access.tickets == 5, "Nunca se superan 5 tickets")
	# Premium: ilimitado.
	access.set_debug_overrides(false, true, true)
	main._refresh_access()
	_check(not bar.visible and access.can_start_run(), "Premium: sin HUD de tickets y sin límite")
	access.set_debug_overrides(false, false, true)
	# Duplicación tras perder: Básico.
	var results: Node = main.results_modal
	var summary := {"run_id": "dup:basic", "earned_prestige": 6.0, "completed_orders": 6, "end_reason": "failed"}
	save.register_run_reward("dup:basic", 6.0, summary)
	var before: float = save.get_prestige_points()
	results.open_modal(summary)
	_check(results.reward_button.visible and results.reward_button.text == "DUPLICAR VIENDO UN ANUNCIO", "Básico: botón de duplicar con anuncio")
	_check(save.get_prestige_points() == before, "Mostrar el botón no duplica nada")
	results.reward_button.pressed.emit()
	_check(main.access_modal._view == "ad" and save.get_prestige_points() == before, "Básico abre el panel de anuncio, sin pagar")
	main.access_modal._close.pressed.emit()
	_check(save.get_prestige_points() == before, "Cerrar el anuncio no duplica")
	results.reward_button.pressed.emit()
	main.access_modal._action.pressed.emit()
	_check(save.get_prestige_points() == before + 6.0 and results.reward_button.disabled, "Completar el anuncio duplica una vez")
	results.reward_button.pressed.emit()
	_check(save.get_prestige_points() == before + 6.0, "No se puede duplicar dos veces")
	# Premium: botón directo, sin anuncio, sin duplicar automáticamente.
	access.set_debug_overrides(false, true, true)
	var premium_summary := {"run_id": "dup:premium", "earned_prestige": 4.0, "completed_orders": 4, "end_reason": "failed"}
	save.register_run_reward("dup:premium", 4.0, premium_summary)
	before = save.get_prestige_points()
	results.open_modal(premium_summary)
	_check(results.reward_button.visible and results.reward_button.text == "DUPLICAR · BENEFICIO PREMIUM" and not results.reward_button.disabled and not results.ticket_button.visible, "Premium: botón directo rotulado como beneficio y sin interfaz de tickets")
	_check(save.get_prestige_points() == before and not main.access_modal.visible, "Premium no duplica automáticamente ni abre anuncio")
	results.reward_button.pressed.emit()
	_check(save.get_prestige_points() == before + 4.0 and not main.access_modal.visible, "Premium duplica al tocar, sin anuncio")
	results.reward_button.pressed.emit()
	_check(save.get_prestige_points() == before + 4.0, "Premium tampoco duplica dos veces")
	# Si no se duplica al momento, al cerrar el resultado ya no se puede reclamar.
	var late := {"run_id": "dup:late", "earned_prestige": 5.0, "completed_orders": 5, "end_reason": "failed"}
	save.register_run_reward("dup:late", 5.0, late)
	results.open_modal(late)
	before = save.get_prestige_points()
	results._on_continue_pressed()
	_check(save.get_run_reward("dup:late").is_empty() and not access.claim_prestige_reward("dup:late") and save.get_prestige_points() == before, "Cerrar el resultado sin duplicar caduca la recompensa")
	# Salir voluntariamente no es una derrota: conserva tickets y el incentivo existente.
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 4, "high_water": now, "recovery_at": now})
	var quit_summary := {"run_id": "quit:1", "earned_prestige": 3.0, "completed_orders": 3, "end_reason": "quit", "successful": false}
	save.register_run_reward("quit:1", 3.0, quit_summary)
	main._on_run_ended(quit_summary)
	_check(access.tickets == 4, "Cerrar voluntariamente no consume ticket")
	_check(results.reward_button.visible, "Tras cerrar voluntariamente también se ofrece duplicar")
	var win_summary := {"run_id": "win:1", "earned_prestige": 3.0, "completed_orders": 100, "end_reason": "quit", "successful": true}
	main._on_run_ended(win_summary)
	_check(access.tickets == 4, "Un negocio completado con éxito no consume ticket")
	# Solo se ofrece tras perder.
	var win := {"run_id": "dup:win", "earned_prestige": 9.0, "completed_orders": 9, "end_reason": "success", "successful": true}
	save.register_run_reward("dup:win", 9.0, win)
	results.open_modal(win)
	_check(not results.reward_button.visible, "No se ofrece duplicar si no se perdió")
	# Interruptor Debug Básico ↔ Premium: cambia el modo sin tocar tickets ni reloj.
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 2, "high_water": now, "recovery_at": now - 600})
	var debug: Node = menu.get_node("PrestigeDebugPanel")
	var tickets_before: int = access.tickets
	var seconds_before: int = access.seconds_to_next_ticket()
	debug.premium_switch.toggled.emit(true)
	main._refresh_access()
	_check(access.premium and not bar.visible and access.tickets == tickets_before and debug.premium_switch.button_pressed, "Switch Debug → Premium: HUD oculto, tickets intactos")
	debug.premium_switch.toggled.emit(false)
	main._refresh_access()
	_check(not access.premium and bar.visible and access.tickets == tickets_before and access.seconds_to_next_ticket() == seconds_before, "Switch Debug → Básico: HUD visible, tickets y reloj intactos")
	# Premium de prueba guardado: se puede volver a Básico desde el panel sin reiniciar ni perder tickets.
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 2, "high_water": now, "recovery_at": now})
	access.activate_simulated_premium()
	main._refresh_access()
	_check(access.premium and not bar.visible, "Premium simulado guardado: HUD oculto")
	main.access_modal.open_premium()
	_check(main.access_modal._action.text == "VOLVER A BÁSICO (PRUEBA)", "El panel Premium ofrece volver a Básico")
	main.access_modal._action.pressed.emit()
	main._refresh_access()
	_check(not access.premium and bar.visible and access.tickets == 2 and not bool(save.save_data["access_profile"].get("simulated_premium", true)), "Volver a Básico: HUD visible, tickets intactos y cambio guardado")
	main.access_modal.close_modal()
	main.queue_free()
	await process_frame
	print("Barra de tickets: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
