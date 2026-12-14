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
	_title = _label("TICKETS DE NEGOCIO", &"CardTitle")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close = CLOSE.new()
	header.add_child(_close)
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
	_description = _label("", &"Body")
	body.add_child(_description)
	body.add_child(_label("Los anuncios son siempre voluntarios", &"Body"))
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
	_description.text = "Espacio reservado para el proveedor de anuncios.\nCierra con la X: no se concede ninguna recompensa."
	_details.text = "+1 ticket al completar" if kind == ACCESS.REWARDED else "Recompensa del negocio ×2 al completar"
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
			_notice.text = "Has vuelto al modo Básico." if back else "No se pudo guardar el cambio."
		else:
			_view = "confirm"
			_refresh()
		return
	if _view == "confirm":
		if not _access.activate_simulated_premium():
			_view = "feedback"
			_title.text = "NO SE GUARDÓ"
			_description.text = "No se pudo guardar la activación. No se ha cambiado tu versión."
			_details.text = "Cierra y vuelve a intentarlo."
			_action.text = "VOLVER"
			return
		_view = "premium"
		_refresh()
		return
	if not _request_id.is_empty():
		var id := _request_id
		_access.resolve_ad(id, ACCESS.COMPLETED)
	else:
		_access.request_ad(ACCESS.REWARDED)

func _on_ad_resolved(id: String, outcome: String) -> void:
	if id != _request_id:
		return
	_request_id = ""
	_kind = ""
	if outcome == ACCESS.FAILED:
		_view = "feedback"
		_title.text = "NO SE COMPLETÓ"
		_description.text = "No se pudo completar el anuncio o guardar la recompensa. Puedes volver a intentarlo."
		_details.text = "No se ha concedido ninguna recompensa."
		_action.text = "VOLVER"
		_action.show()
		_failure_button.hide()
	else:
		close_modal()

func _refresh() -> void:
	if not visible or not _request_id.is_empty() or not is_instance_valid(_access):
		return
	_access.refresh()
	if _view == "feedback":
		return
	_failure_button.hide()
	_action.show()
	var premium_view: bool = _view in ["premium", "confirm"]
	_premium_button.visible = not premium_view
	_restore_button.visible = premium_view
	_icon.texture = ICONS.texture("prestige" if premium_view else "ticket")
	if premium_view:
		_title.text = "PREMIUM" if _view == "premium" else "ACTIVACIÓN DE PRUEBA"
		_description.text = "Pago único · sin suscripción\nTickets ilimitados · sin anuncios\nDuplica recompensas sin anuncio cuando tú lo pidas"
		_details.text = "Básico: juego completo, 5 tickets (1 cada 30 min) y anuncios solo voluntarios.\nMisma potencia y recompensa máxima en ambos modos."
		if _view == "confirm":
			_details.text = "Activarás Premium simulado en este dispositivo.\nNo se cobra dinero. No es una compra real."
		_action.text = "CONFIRMAR SIN COBRO" if _view == "confirm" else ("VOLVER A BÁSICO (PRUEBA)" if _access.premium else "SIMULAR ACTIVACIÓN")
		_action.disabled = false
		return
	_title.text = "TICKETS DE NEGOCIO"
	var unlimited: bool = _access.is_unlimited()
	_description.text = "Tickets ilimitados" if unlimited else "Tickets: %d / 5\nPróximo ticket en %d min %d s" % [_access.tickets, int(_access.seconds_to_next_ticket() / 60), _access.seconds_to_next_ticket() % 60]
	if not unlimited and _access.tickets == ACCESS.MAX_TICKETS:
		_description.text = "Tickets: 5 / 5 · completos"
	_details.text = "1 ticket cada 30 min, de uno en uno.\nPerder consume 1. Guardar o salir no consume.\nLos tickets no son Resistencia."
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
