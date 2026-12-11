extends SceneTree
## Contrato visual de los iconos oficiales; sin tocar balance o colores RNG.
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var library: Script = load("res://src/models/visuals/recipe_visual_library.gd")
	var art: Script = load("res://src/ui/theme/collection_art.gd")
	var expected_families := [0,0,0,1,1,2,2,2,2,3,3,4,4,4,4,5,5,5,5,6]
	var expected_variants := ["V1","V2","V4","V1","V2","V3","V4","V1","V2","V1","V4","V1","V4","V2","V3","V1","V3","V2","V4","CROWN"]
	_check(library.CUBES.size() == 7 and library.VISUAL_VARIANTS.keys() == ["V1","V2","V3","V4"], "Siete cubos nuevos y solo cuatro acabados base")
	for cube: PackedScene in library.CUBES:
		_check(cube.resource_path.begins_with("res://assets/models/cubes/"), "Cubos cargados exclusivamente desde la carpeta activa de modelos")
	for index in range(20):
		var id: String = library.RECIPE_IDS[index]
		var variant: Dictionary = library.cube_variant(id)
		_check(library.cube_index(id) == expected_families[index], "Familia coherente: " + id)
		_check(library.cube_index(id) < 6 if id != "bear_crown" else library.cube_index(id) == 6, "Crown exclusivo del final: " + id)
		_check(variant.profile == expected_variants[index], "Variante exacta de la tabla: " + id)
		_check(art.texture_for(id) != null, "Icono oficial existente: " + id)
		_check(not variant.has("primary_color") and not variant.has("secondary_color"), "Perfil independiente de color concreto: " + id)
		if id == "bear_crown":
			_check(variant.profile == "CROWN" and variant.gold_finish > 0, "Culminación exclusiva")
		else:
			var two_tones: bool = expected_variants[index] in ["V2","V4"]
			var sugar: bool = expected_variants[index] in ["V3","V4"]
			_check(variant.zones == (2 if two_tones else 1) and (variant.cube_pattern != 0) == two_tones, "Número de zonas según V1–V4: " + id)
			_check((variant.sugar_amount > 0) == sugar and variant.sugar_coverage == 0, "Azúcar según V1–V4 sin acabados parciales: " + id)
		if id != "bear_crown":
			_check(variant.gold_finish == 0, "Gummy no metálico: " + id)
		for previous in range(index):
			if library.cube_index(id) == library.cube_index(library.RECIPE_IDS[previous]):
				var previous_id: String = library.RECIPE_IDS[previous]
				_check(library.visual_signature(id) != library.visual_signature(previous_id), "Lectura distinta dentro de la familia")
	_check(library.cube_variant("ring_premium").cube_pattern == 4, "Aro Premium trenzado, no división plana")
	_check(library.cube_variant("heart_premium").cube_pattern == 6, "Corazón Premium exterior/núcleo")
	for id: String in ["fish_premium", "crocodile_premium", "shark", "unicorn", "unicorn_premium"]:
		_check(library.product_pattern_axis(id, library.cube_variant(id).cube_axis) == Vector3.RIGHT, "Dos tonos cabeza–cuerpo–cola: " + id)
	_check(library.product_pattern_axis("worm_premium", Vector3.RIGHT) == Vector3.UP and library.cube_variant("worm_premium").sugar_amount == 0, "Gusano+ longitudinal de dos tonos lisos")
	_check(library.cube_variant("bottle_premium").cube_axis == Vector3.UP, "Botella+ separa cuello y cuerpo")
	_check(art.mirror_x_for("fish") and not art.mirror_x_for("fish_premium") and art.mirror_x_for("dragon_premium"), "Voltear solo iconos que miran en dirección incorrecta")
	print("Perfiles de recetas: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
