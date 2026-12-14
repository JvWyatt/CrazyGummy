extends Control
## Una única presentación para acceso y anuncio de prueba; ningún SDK ni compra.

signal modal_closed

const ACCESS: Script = preload("res://src/services/session_access.gd")
const ICONS: Script = preload("res://src/ui/theme/gummy_icons.gd")
const CLOSE: Script = preload("res://src/ui/components/close_button.gd")

var _access: Node
var _request_id := ""
var _kind := ""
var _title: Label
var _description: Label
var _counter: Label
var _counter_row: HBoxContainer
var _action: Button
var _close: Button
var _timer: Timer
var _view := "tickets"
var _icon: TextureRect
var _details: Label
var _premium_button: Button
var _restore_button: Button
var _failure_button: Button
var _notice: Label

func _ready() -> void:
	theme = preload("res://src/ui/theme/game_ui_theme.tres")
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 80
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.08, 0.82)
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.theme_type_variation = &"ModalPanel"
	panel.set_script(preload("res://src/ui/layout/content_sized_modal.gd"))
	add_child(panel)
	panel.anchor_left = 0.05
	panel.anchor_right = 0.95
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	# Reserva simétrica al cierre para centrar el título sobre TODO el panel.
	var header_spacer := Control.new()
	header.add_child(header_spacer)
	_title = _label("TICKETS DE NEGOCIO", &"CardTitle")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close = CLOSE.new()
	header.add_child(_close)
	header_spacer.custom_minimum_size = _close.get_combined_minimum_size()
	_close.pressed.connect(close_modal)
	var scroll := ScrollContainer.new()
	scroll.set_script(preload("res://src/ui/layout/touch_scroll_container.gd"))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 100
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	scroll.add_child(body)
	var icon := TextureRect.new()
	_icon = icon
	icon.texture = ICONS.texture("ticket")
	icon.custom_minimum_size = Vector2(0, 108)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(icon)
	# Icono y cifra forman un único grupo centrado, sin superponerlos.
	_counter_row = HBoxContainer.new()
	_counter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_counter_row.add_theme_constant_override("separation", 12)
	body.add_child(_counter_row)
	var ticket_icon := TextureRect.new()
	ticket_icon.texture = ICONS.texture("ticket")
	ticket_icon.custom_minimum_size = Vector2(64, 64)
	ticket_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ticket_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ticket_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ticket_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter_row.add_child(ticket_icon)
	_counter = _label("", &"HudValue")
	_counter.add_theme_font_size_override("font_size", 64)
	_counter.autowrap_mode = TextServer.AUTOWRAP_OFF
	_counter_row.add_child(_counter)
	_description = _label("", &"Body")
	body.add_child(_description)
	_details = _label("", &"Body")
	body.add_child(_details)
	_notice = _label("", &"Body")
	body.add_child(_notice)
	_premium_button = Button.new()
	_premium_button.text = "CONOCER PREMIUM"
	_premium_button.theme_type_variation = &"PremiumButton"
	_premium_button.custom_minimum_size.y = 56
	column.add_child(_premium_button)
	_premium_button.pressed.connect(open_premium)
	_restore_button = Button.new()
	_restore_button.text = "RESTAURAR PRUEBA"
	_restore_button.custom_minimum_size.y = 48
	column.add_child(_restore_button)
	_restore_button.pressed.connect(func():
		var restored: bool = _access.restore_simulated_premium()
		_refresh()
		_notice.text = "Premium de prueba restaurado." if restored else "No se pudo restaurar. Necesitas una activación local guardada y espacio para guardar."
	)
	_action = Button.new()
	_action.custom_minimum_size.y = 72
	_action.theme_type_variation = &"BuyButton"
	column.add_child(_action)
	_action.pressed.connect(_on_action)
	# Opción A (anuncio) primero, opción B (Premium) debajo.
	column.move_child(_action, _premium_button.get_index())
	_failure_button = Button.new()
	_failure_button.text = "DEBUG · SIMULAR FALLO"
	_failure_button.custom_minimum_size.y = 48
	column.add_child(_failure_button)
	_failure_button.pressed.connect(func(): _access.resolve_ad(_request_id, ACCESS.FAILED))
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_refresh)
	add_child(_timer)
	hide()

func bind_access(access: Node) -> void:
	# Conectar antes de request_ad(): ad_requested se emite síncronamente.
	if is_instance_valid(_access) and _access.ad_requested.is_connected(show_ad):
		_access.ad_requested.disconnect(show_ad)
		_access.ad_resolved.disconnect(_on_ad_resolved)
	close_modal()
	_access = access
	_access.ad_requested.connect(show_ad)
	_access.ad_resolved.connect(_on_ad_resolved)

func open_modal() -> void:
	if not is_instance_valid(_access):
		return
	if not _request_id.is_empty():
		return
	_view = "tickets"
	if _access.premium:
		open_premium()
		return
	_notice.text = ""
	show()
	_timer.start()
	_refresh()
	_close.grab_focus()

func open_premium() -> void:
	if not is_instance_valid(_access) or not _request_id.is_empty():
		return
	_view = "premium"
	_notice.text = ""
	show()
	_timer.start()
	_refresh()
	_close.grab_focus()

func show_ad(request_id: String, kind: String) -> void:
	_request_id = request_id
	_kind = kind
	_view = "ad"
	show()
	_timer.stop()
	_title.text = "ANUNCIO SIMULADO"
	_counter_row.hide()
	_icon.show()
	_description.text = "Simulación de desarrollo · sin anuncios comerciales.\nCerrar cancela; solo Completar concede la recompensa."
	_details.text = "+1 ticket al completarlo" if kind == ACCESS.REWARDED else "Recompensa ×2 al completarlo"
	_icon.texture = ICONS.texture("ticket" if kind == ACCESS.REWARDED else "prestige")
	_premium_button.hide()
	_restore_button.hide()
	# Solo las compilaciones de depuración pueden simular un anuncio completado.
	_failure_button.visible = OS.is_debug_build()
	_action.visible = OS.is_debug_build()
	_action.text = "RECIBIR TICKET" if kind == ACCESS.REWARDED else "COMPLETAR ×2"
	_action.disabled = false
	_close.grab_focus()

func close_modal() -> void:
	var was_visible := visible
	_cancel_pending()
	hide()
	if is_instance_valid(_timer):
		_timer.stop()
	if was_visible:
		modal_closed.emit()

func _cancel_pending() -> void:
	var id := _request_id
	_request_id = ""
	_kind = ""
	if not id.is_empty() and is_instance_valid(_access):
		_access.resolve_ad(id, ACCESS.CANCELLED)

func _on_action() -> void:
	if _view == "feedback":
		close_modal()
		return
	if _view == "premium":
		if _access.premium:
			# Premium de prueba: se puede volver al modo Básico sin reiniciar.
			var back: bool = _access.deactivate_simulated_premium()
			_view = "tickets"
			_refresh()
			_notice.text = "Modo Básico." if back else "No se pudo guardar el cambio."
		else:
			_view = "confirm"
			_refresh()
		return
	if _view == "confirm":
		if not _access.activate_simulated_premium():
			_view = "feedback"
			_title.text = "NO SE GUARDÓ"
			_description.text = "No se pudo guardar. Tu versión no cambió."
			_details.text = "Inténtalo de nuevo."
			_action.text = "VOLVER"
			return
		_view = "premium"
		_refresh()
		return
	if not _request_id.is_empty():
		var id := _request_id
		_access.resolve_ad(id, ACCESS.COMPLETED)
	else:
		if _access.request_ad(ACCESS.REWARDED).is_empty():
			_notice.text = _access.ad_unavailable_reason()

func _on_ad_resolved(id: String, outcome: String) -> void:
	if id != _request_id:
		return
	_request_id = ""
	_kind = ""
	if outcome == ACCESS.FAILED:
		_view = "feedback"
		_title.text = "NO SE COMPLETÓ"
		_description.text = "El anuncio no se completó."
		_details.text = "No se concedió recompensa."
		_action.text = "VOLVER"
		_action.show()
		_failure_button.hide()
	else:
		close_modal()

func _refresh() -> void:
	if not visible or not _request_id.is_empty() or not is_instance_valid(_access):
		return
	_access.refresh()
	if _access.premium and _view == "tickets":
		_view = "premium"
	if _view == "feedback":
		return
	_failure_button.hide()
	_action.show()
	var premium_view: bool = _view in ["premium", "confirm"]
	_premium_button.visible = not premium_view
	_restore_button.visible = premium_view
	# El icono de ticket se sustituye por el contador grande; el icono solo queda en Premium.
	_icon.visible = premium_view
	_counter_row.visible = not premium_view
	_icon.texture = ICONS.texture("prestige")
	if premium_view:
		_title.text = "PREMIUM"
		_description.text = "Tickets ilimitados · sin anuncios\nDuplicar recompensa directo"
		_details.text = "Pago único · sin suscripción"
		if _view == "confirm":
			_title.text = "ACTIVAR PREMIUM"
			_details.text = "Prueba simulada: no se cobra nada."
		_action.text = "CONFIRMAR SIN COBRO" if _view == "confirm" else ("VOLVER A BÁSICO (PRUEBA)" if _access.premium else "SIMULAR ACTIVACIÓN")
		_action.disabled = false
		return
	_title.text = "TICKETS"
	var unlimited: bool = _access.is_unlimited()
	var seconds: int = _access.seconds_to_next_ticket()
	_counter.text = "∞" if unlimited else "%d/%d" % [_access.tickets, ACCESS.MAX_TICKETS]
	if unlimited:
		_description.text = ""
	elif _access.tickets >= ACCESS.MAX_TICKETS:
		_description.text = "Completo"
	else:
		_description.text = "Próximo en %02d:%02d" % [seconds / 60, seconds % 60]
	_details.text = "1 ticket cada 30 min"
	_notice.text = _access.ad_unavailable_reason()
	_premium_button.text = "PREMIUM ACTIVO" if _access.premium else "PREMIUM · TICKETS ILIMITADOS"
	_action.text = "VER ANUNCIO · +1 TICKET"
	_action.disabled = unlimited or not _access.ads_enabled or _access.tickets >= ACCESS.MAX_TICKETS

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_modal()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	_cancel_pending()

func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
