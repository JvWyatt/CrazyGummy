extends SceneTree
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	root.size = Vector2i(720, 1280)
	root.get_node("SoundManager").is_sound_enabled = false
	root.get_node("GameManager").set_process(false)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	for index in range(8): await process_frame
	var debug: Control = main.get_node("MainMenu/PrestigeDebugPanel")
	var save: Node = root.get_node("SaveManager")
	var original: Dictionary = save.save_data.duplicate(true)
	var bytes := FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH)
	debug._open_review()
	print("Revisión iniciada")
	var review: CanvasLayer = main.get_node("DebugReview")
	var inventory := FileAccess.open("/tmp/opencode/stabilization-review-inventory.json", FileAccess.WRITE)
	inventory.store_string(JSON.stringify(review.rows, "\t"))
	inventory.close()
	_check(review.layer > main.get_node("Modals").layer, "Navegación sobre modales")
	_check(review.rows.size() > 200, "Inventario incluye variantes y catálogos reales")
	var ids := {}
	for index: int in review.rows.size():
		var id: String = review.rows[index].id
		print("Revisión %d · %s" % [index, id])
		_check(not ids.has(id), "Identificador único: " + id)
		ids[id] = true
		review.open_at(index)
		for frame in range(3): await process_frame
		_check(review.status.selected == 0, "Abrir no aprueba: " + id)
		_check(debug.session.active, "Vista aislada en sandbox: " + id)
		_check(review.panel.is_visible_in_tree(), "Barra accesible: " + id)
		_check(FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH) == bytes, "Progreso en disco intacto: " + id)
	for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		root.size = resolution
		review.details.show()
		review._fit()
		for frame in range(5): await process_frame
		_check(root.get_visible_rect().encloses(review.panel.get_global_rect()), "Barra/registro dentro de pantalla: %s" % resolution)
	review.status.select(2)
	review.notes.text = "Segunda pasada de prueba"
	review._save_record()
	var records := ConfigFile.new()
	_check(records.load(review.RECORD_PATH) == OK, "Registro persistido separado")
	_check(records.get_value(review.rows[review.position].id, "state") == 2, "Estado explícito conservado")
	review.close_review()
	await process_frame
	_check(save.save_data == original, "Memoria original restaurada")
	_check(FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH) == bytes, "Disco original restaurado")
	main.queue_free()
	await process_frame
	print("Revisión secuencial: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
