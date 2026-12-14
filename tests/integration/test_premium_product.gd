extends SceneTree
## Producto simulado completo; ejecutar solo con datos aislados (run_checks.py).
var checks := 0
var failures := 0
var now := 100000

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
	access.set_clock(func() -> int: return now)
	access.initialize({"tickets": 0, "high_water": now, "recovery_at": now})
	access.set_debug_overrides(false, false, true)
	_check(not access.can_start_run(), "Básico sin tickets bloquea nueva partida")
	now += 1799
	access.refresh()
	_check(access.tickets == 0 and access.seconds_to_next_ticket() == 1, "30 minutos: frontera exacta")
	now += 1
	access.refresh()
	_check(access.tickets == 1, "Recarga un ticket a los treinta minutos")
	now += 4 * 1800
	access.refresh()
	_check(access.tickets == 5, "De cero a cinco en dos horas y media offline")
	var requests := []
	access.ad_requested.connect(func(id: String, kind: String): requests.append([id, kind]))
	for index in 8:
		access.register_run_end("defeat:%d" % index, true, 9999.0)
	_check(requests.is_empty() and access.request_ad(SessionAccess.INTERSTITIAL).is_empty(), "Ninguna derrota solicita publicidad automática")
	main.access_modal.open_premium()
	main.access_modal._action.pressed.emit()
	_check(not access.premium and main.access_modal._view == "confirm", "Activación requiere confirmación explícita sin cobro")
	main.access_modal.close_modal()
	_check(not access.premium, "Cerrar confirmación no activa Premium")
	main.access_modal.open_premium()
	main.access_modal._action.pressed.emit()
	main.access_modal._action.pressed.emit()
	_check(access.premium and access.simulated_purchase and access.can_start_run(), "Activación simulada da acceso Premium")
	main.access_modal.close_modal()
	var persisted: Dictionary = access.capture_profile()
	_check(bool(save.save_data["access_profile"]["simulated_premium"]), "Titularidad simulada conectada al guardado")
	var restored := SessionAccess.new()
	restored.set_clock(func() -> int: return now)
	restored.initialize(JSON.parse_string(JSON.stringify(persisted)))
	_check(restored.premium and restored.simulated_purchase, "Premium sobrevive a reinicio JSON")
	_check(restored.request_ad(SessionAccess.REWARDED).is_empty(), "Premium nunca solicita anuncios por tickets")
	restored.set_debug_overrides(false, false, true)
	_check(not restored.premium and restored.simulated_purchase, "Básico Debug no borra titularidad")
	_check(restored.restore_simulated_premium() and restored.premium, "Restauración local simulada restaura acceso")
	var no_receipt := SessionAccess.new()
	no_receipt.initialize({})
	_check(not no_receipt.restore_simulated_premium(), "Restaurar sin recibo local no inventa compra")
	no_receipt.bind_profile_writer(func(_profile: Dictionary) -> bool: return false)
	_check(not no_receipt.activate_simulated_premium() and not no_receipt.simulated_purchase and not no_receipt.premium, "Fallo de escritura no deja una titularidad ficticia activa")
	# Cierre real: GameManager fija la base; ni días sin jugar ni logros la inflan.
	main._on_start_game_requested()
	var game: Node = root.get_node("GameManager")
	game.set_process(false)
	game._on_day_completed()
	var real_base: float = game.prestige_earned_this_run
	save.add_prestige_points(25.0)
	game.completed_orders_run += 3
	game.end_run_failed()
	_check(float(save.get_run_reward(game.run_id).get("amount", 0.0)) == real_base and real_base > 0.0, "Cierre real excluye días no jugados y premios ajenos de la base ×2")
	_check(str(save.save_data["last_result"].get("run_id", "")) == game.run_id and main.results_modal.visible, "Cierre real persiste el resultado recuperable")
	main._show_main_menu()
	# La base de días ya fue pagada; el premio añade exactamente esa base, no el saldo.
	save.add_prestige_points(137.0)
	var summary := {"run_id": "reward:one", "earned_prestige": 7.0, "completed_orders": 7, "end_reason": "failed"}
	_check(save.register_run_reward("reward:one", 7.0, summary), "Registro de recompensa de cierre")
	access.set_debug_overrides(false, false, true)
	main.results_modal.open_modal(summary)
	var before: float = save.get_prestige_points()
	main.results_modal.reward_button.pressed.emit()
	_check(main.access_modal.visible and requests.back()[1] == SessionAccess.PRESTIGE_REWARDED, "Básico abre panel de anuncio ×2")
	var id: String = requests.back()[0]
	main.access_modal.close_modal()
	_check(save.get_prestige_points() == before and not access.resolve_ad(id, SessionAccess.COMPLETED), "Cancelar ×2 no paga y callback tardío es inválido")
	main.results_modal.reward_button.pressed.emit()
	id = requests.back()[0]
	access.resolve_ad(id, SessionAccess.FAILED)
	_check(save.get_prestige_points() == before and main.access_modal._view == "feedback", "Fallo muestra feedback sin pago")
	main.access_modal.close_modal()
	main.results_modal.reward_button.pressed.emit()
	id = requests.back()[0]
	main.access_modal._action.pressed.emit()
	_check(save.get_prestige_points() == before + 7.0, "Completar ×2 suma solo siete, excluye saldo y logros")
	_check(not access.resolve_ad(id, SessionAccess.COMPLETED) and not save.claim_run_reward("reward:one"), "Ni callback ni reclamación repetida duplican")
	_check(main.results_modal.reward_button.disabled, "Resultados muestra ×2 reclamado")
	save.load_data()
	_check(bool(save.get_run_reward("reward:one").get("claimed", false)), "La reclamación persiste en disco")
	_check(not save.claim_run_reward("reward:one") and not save.claim_run_reward("invented"), "Reinicio e ID inventado no vuelven a pagar")
	_check(save.register_run_reward("reward:two", 3.0, {"run_id": "reward:two", "earned_prestige": 3.0}), "Segundo negocio independiente")
	access.set_debug_overrides(false, true, true)
	before = save.get_prestige_points()
	var count := requests.size()
	_check(access.claim_prestige_reward("reward:two") and save.get_prestige_points() == before + 3.0, "Premium reclama mismo ×2 gratis")
	_check(requests.size() == count, "Premium no abre publicidad para reclamar")
	access.set_debug_overrides(false, false, true)
	access.initialize({"tickets": 0, "recovery_at": now, "high_water": now})
	id = access.request_ad(SessionAccess.REWARDED)
	access.set_debug_overrides(false, true, true)
	_check(not main.access_modal.visible and not access.resolve_ad(id, SessionAccess.COMPLETED), "Cambiar versión cierra anuncio e invalida callback")
	# Los presets Debug son temporales, reversibles y no escriben una compra.
	var debug: Node = main.main_menu.get_node("PrestigeDebugPanel")
	debug.premium_switch.toggled.emit(false)
	_check(debug.session.active and not access.premium and not access.is_unlimited(), "Selector Básico aplica límites reales en sandbox")
	debug.premium_switch.toggled.emit(true)
	_check(access.premium and access.is_unlimited(), "Selector Premium aplica versión completa")
	debug.category_selector.item_selected.emit(3)
	_check(debug.tabs.current_tab == 3 and not debug.tabs.tabs_visible, "Navegación por categorías sin pestañas desbordadas")
	debug._search.text = "ningún control coincide"
	debug.category_selector.item_selected.emit(8)
	debug.category_selector.item_selected.emit(3)
	_check(debug.tabs.get_current_tab_control().get_child(0).get_child(0).visible, "Cambiar de categoría restaura controles filtrados previamente")
	debug.folded = false
	await process_frame
	_check(debug._scrim.visible and debug._scrim.size == debug.get_viewport_rect().size, "Debug abierto bloquea el fondo: visible=%s tamaño=%s viewport=%s" % [debug._scrim.visible, debug._scrim.size, debug.get_viewport_rect().size])
	main._handle_back(false)
	_check(debug.folded, "Atrás cierra Debug antes de navegar")
	debug.session.restore_all()
	_check(access.premium and not debug.session.active, "Restaurar todo recupera política anterior")
	access.activate_simulated_premium()
	save.reset_save()
	_check(bool(save.save_data["access_profile"].get("simulated_premium", false)) and save.get_run_reward("reward:one").is_empty(), "Reset borra recompensas pero conserva titularidad simulada")
	restored.free()
	no_receipt.free()
	main.queue_free()
	await process_frame
	print("Producto Premium: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
