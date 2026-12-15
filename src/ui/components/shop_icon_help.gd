class_name ShopIconHelp
extends Node
## Ayuda al soltar un toque, nunca al comprar. No altera el tamaño del icono.
## El velo consume también el toque de cierre: no atraviesa hasta una compra.

const TOOLTIP: PackedScene = preload("res://src/ui/components/card_tooltip.tscn")
const DRAG_SLOP := 8.0
var help_text: String = ""
var target: Control
var popup: PanelContainer
var _layer: CanvasLayer
var _pressed := false
var _pointer_id := -1
var _opened_frame := -1
var _origin := Vector2.ZERO
var _anchor := Rect2()
var _viewport_size := Vector2.ZERO

static func bind(control: Control, text: String) -> void:
	var help := control.get_node_or_null("ShopIconHelp") as ShopIconHelp
	if help == null:
		help = ShopIconHelp.new()
		help.name = "ShopIconHelp"
		help.target = control
		control.add_child(help)
		help.set_process(false)
		help.set_process_input(false)
		control.mouse_filter = Control.MOUSE_FILTER_STOP
		control.focus_mode = Control.FOCUS_ALL
		control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		control.gui_input.connect(help._on_gui_input)
		help.visibility_bind.call_deferred()
	text = ShopHelpText.brief(text)
	if help.help_text != text:
		help.dismiss()
	help.help_text = text
	control.set_meta("shop_help", text)
	# Solo al pulsar, no tooltip automático de escritorio.
	control.tooltip_text = ""

func visibility_bind() -> void:
	target.visibility_changed.connect(_on_visibility_changed)
	var ancestor := target.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
			ancestor.get_h_scroll_bar().value_changed.connect(_on_scroll_changed)
		ancestor = ancestor.get_parent()

func _on_scroll_changed(_value: float) -> void:
	_pressed = false
	dismiss()

func _on_visibility_changed() -> void:
	_pressed = false
	if not target.is_visible_in_tree():
		dismiss()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		target.accept_event()
		return
	if event.is_action_pressed("ui_accept"):
		open_help()
		target.accept_event()
		return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if event is InputEventScreenDrag and event.index != _pointer_id:
			return
		if _pressed and _origin.distance_to(event.position) > DRAG_SLOP:
			_pressed = false
		return
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if event.pressed:
		if _pressed:
			target.accept_event()
			return
		_pressed = true
		_pointer_id = event.index if event is InputEventScreenTouch else -1
		_origin = event.position
	else:
		if event is InputEventScreenTouch and event.index != _pointer_id:
			return
		var activate: bool = _pressed and _origin.distance_to(event.position) <= DRAG_SLOP \
			and Rect2(Vector2.ZERO, target.size).has_point(event.position)
		_pressed = false
		if event is InputEventScreenTouch and event.canceled:
			activate = false
		if activate:
			open_help()
	target.accept_event()

func open_help() -> void:
	if help_text.is_empty() or not target.is_visible_in_tree():
		return
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 90
		add_child(_layer)
		var shield := Control.new()
		shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shield.mouse_filter = Control.MOUSE_FILTER_STOP
		_layer.add_child(shield)
		popup = TOOLTIP.instantiate()
		_layer.add_child(popup)
	_layer.show()
	_viewport_size = target.get_viewport_rect().size
	_anchor = target.get_global_rect()
	popup.preferred_width = minf(380.0, _viewport_size.x - 24.0)
	popup.show_at(help_text, _anchor, target.get_viewport_rect())
	popup.get_node("DismissTimer").stop()
	_opened_frame = Engine.get_process_frames()
	set_process(true)
	set_process_input(true)

func dismiss() -> void:
	if _layer != null:
		_layer.hide()
	set_process(false)
	set_process_input(false)

func is_open() -> bool:
	return _layer != null and _layer.visible

func _process(_delta: float) -> void:
	if not target.is_visible_in_tree() or target.get_viewport_rect().size != _viewport_size:
		dismiss()
	elif target.get_global_rect() != _anchor:
		# Sigue la animación de apertura del modal; el scroll se cierra por su señal.
		_anchor = target.get_global_rect()
		popup.show_at(help_text, _anchor, target.get_viewport_rect())
		popup.get_node("DismissTimer").stop()

func _input(event: InputEvent) -> void:
	if _layer == null or not _layer.visible:
		return
	# En PC (emulate_touch_from_mouse) un clic llega como toque y como ratón real: el segundo
	# soltado, del mismo gesto que abrió la ayuda, no debe cerrarla al instante.
	if Engine.get_process_frames() == _opened_frame and (event is InputEventScreenTouch or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		# Esperar a soltar impide que el mismo gesto pulse el botón situado debajo.
		if not event.pressed:
			dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
