extends SceneTree
## Regresión: interacción real enviada al Viewport, no emisión directa de pressed.
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _click(position: Vector2, touch: bool = false) -> void:
	if touch:
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_EMULATION
		motion.position = position
		root.push_input(motion)
		for down: bool in [true, false]:
			var event := InputEventScreenTouch.new()
			event.position = position
			event.pressed = down
			root.push_input(event)
			# push_input no fabrica el ratón de emulate_mouse_from_touch: se
			# inyecta la pareja que entrega Android, como test_touch_interaction.
			var mouse := InputEventMouseButton.new()
			mouse.device = InputEvent.DEVICE_ID_EMULATION
			mouse.position = position
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			root.push_input(mouse)
			await process_frame
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = position
		root.push_input(motion)
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = position
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event)
			await process_frame

func _run() -> void:
	root.size = Vector2i(720, 1280)
	root.get_node("SoundManager").is_sound_enabled = false
	root.get_node("GameManager").set_process(false)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	for index in range(12):
		await process_frame
	var debug: FoldableContainer = main.get_node("MainMenu/PrestigeDebugPanel")
	debug.folded = false
	for index in range(8):
		await process_frame
	_check(not debug.folded, "Debug se abre")
	var toggle: CheckButton = debug.premium_switch
	var before: bool = main.session_access.premium
	await _click(toggle.get_global_rect().get_center())
	_check(not debug.folded, "Pulsar Premium no cierra Debug")
	_check(main.session_access.premium != before, "Pulsación real alterna Premium")
	before = main.session_access.premium
	await _click(toggle.get_global_rect().get_center(), true)
	_check(not debug.folded and main.session_access.premium != before, "Toque + ratón emulado alterna sin cerrar")
	for index in range(10):
		await _click(toggle.get_global_rect().get_center(), true)
	_check(not debug.folded, "Pulsaciones táctiles repetidas no cierran")
	debug.folded = false
	for index in range(4):
		await process_frame
	await _click(debug.get_node("Content/Status").get_global_rect().get_center())
	_check(not debug.folded, "Tocar contenido no interactivo no cierra Debug")
	debug.session.restore_all()
	main.queue_free()
	await process_frame
	print("Debug interacción: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
