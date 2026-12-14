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

func _find_button(node: Node, text: String) -> Button:
	for child: Node in node.get_children():
		if child is Button and child.text == text:
			return child
		var found := _find_button(child, text)
		if found != null:
			return found
	return null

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
	var ids := {}
	var remembered := {}
	var inventory_rows: Array[Dictionary] = []
	for section: String in ["screens", "audio"]:
		root.get_node("SoundManager").is_sound_enabled = section == "audio"
		var launch := _find_button(debug, "PROBAR AUDIOS" if section == "audio" else "REVISAR PANTALLAS")
		_check(launch != null, "Acceso separado para " + section)
		launch.pressed.emit()
		print("Revisión iniciada · ", section)
		var review: CanvasLayer = main.get_node("DebugReview")
		_check(review.section == section, "El botón abre su sección: " + section)
		inventory_rows.append_array(review.rows)
		_check(review.layer > main.get_node("Modals").layer, "Navegación sobre modales: " + section)
		_check(review.rows.size() > (200 if section == "screens" else 0), "Inventario de la sección: " + section)
		for index: int in review.rows.size():
			var id: String = review.rows[index].id
			print("Revisión %s %d · %s" % [section, index, id])
			_check(str(id).begins_with("audio:") == (section == "audio"), "Sin mezclar pantallas y audio: " + id)
			_check(not ids.has(id), "Identificador único entre secciones: " + id)
			ids[id] = true
			review.open_at(index)
			for frame in range(3): await process_frame
			_check(review.status.selected == 0, "Abrir no aprueba: " + id)
			_check(debug.session.active, "Vista aislada en sandbox: " + id)
			_check(review.panel.is_visible_in_tree(), "Barra accesible: " + id)
			_check(FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH) == bytes, "Progreso en disco intacto: " + id)
			if section == "audio":
				_check(save.save_data.days_started == original.days_started, "Escuchar no inicia negocios: " + id)
		# La navegación circular se queda en su sección, incluso en los extremos.
		var navigation: Node = review.panel.get_child(0).get_child(1)
		review.open_at(0)
		navigation.get_child(0).pressed.emit()
		_check(review.position == review.rows.size() - 1, "Anterior envuelve dentro de " + section)
		navigation.get_child(1).pressed.emit()
		_check(review.position == 0, "Siguiente envuelve dentro de " + section)
		for resolution: Vector2i in [Vector2i(720, 960), Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
			root.size = resolution
			review.details.show()
			review._fit()
			for frame in range(5): await process_frame
			_check(root.get_visible_rect().encloses(review.panel.get_global_rect()), "Barra/registro dentro de pantalla: %s %s" % [section, resolution])
		if section == "audio":
			_check(not review.seed_input.visible, "Audio no muestra semilla de gameplay")
			var stop := _find_button(review.panel, "Detener audio")
			_check(stop != null and _find_button(review.panel, "Repetir audio") != null, "Repetir y detener accesibles sin desplegar Registro")
			stop.pressed.emit()
			for player: AudioStreamPlayer in root.get_node("SoundManager").player_pool:
				_check(not player.playing, "Detener silencia las muestras")
			review.open_at(0)
			_check(not root.get_node("SoundManager").music_player.playing, "Una muestra SFX no deja música de menú de fondo")
		review.status.select(2)
		review.notes.text = "Nota separada de " + section
		review._save_record()
		remembered[section] = review.rows[review.position].id
		var records := ConfigFile.new()
		_check(records.load(review.RECORD_PATH) == OK, "Registro persistido separado: " + section)
		_check(records.get_value(review.rows[review.position].id, "state") == 2, "Estado explícito conservado: " + section)
		review.close_review()
		await process_frame
	var catalog: Script = load("res://src/ui/debug/review_catalog.gd")
	_check(ids.size() == catalog.entries().size(), "La separación no pierde ni duplica elementos")
	var inventory := FileAccess.open("/tmp/opencode/stabilization-review-inventory.json", FileAccess.WRITE)
	inventory.store_string(JSON.stringify(inventory_rows, "\t"))
	inventory.close()
	for section: String in ["screens", "audio"]:
		debug._open_review(section)
		var review: CanvasLayer = main.get_node("DebugReview")
		_check(review.rows[0].id == remembered[section] and review.status.selected == 2 and review.notes.text == "Nota separada de " + section, "Reabrir conserva notas y estado de " + section)
		review.close_review()
		await process_frame
	_check(save.save_data == original, "Memoria original restaurada")
	_check(FileAccess.get_file_as_bytes(save.SAVE_FILE_PATH) == bytes, "Disco original restaurado")
	main.queue_free()
	await process_frame
	print("Revisión secuencial: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
