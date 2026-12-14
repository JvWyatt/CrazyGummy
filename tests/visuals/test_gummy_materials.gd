extends SceneTree
# Catálogo visual completo. -- --capture guarda una lámina en /tmp/opencode.

var checks: int = 0
var failures: int = 0
var viewport: SubViewport
var world: Node3D
var capture: bool = false
var same_colors: bool = false
var expected_colors: Array[Color] = [
	Color("#F2384A"), Color("#FF8A24"), Color("#FFD83D"), Color("#72D94C"),
	Color("#20E6C1"), Color("#32A8F0"), Color("#9B55E7"), Color("#FF65A3")
]

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _mesh(model: Node3D) -> MeshInstance3D:
	return model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D

func _snapshot(fd: Resource) -> Array:
	var values: Array = []
	for key in ["id", "display_name", "max_hp", "min_reward", "max_reward", "unlock_order", "price", "radius", "visual_family", "base_color", "inner_color", "accent_color"]:
		values.append(fd.get(key))
	return values

func _show_pair(mirror: Node3D, index: int, title: String, finish_name: String) -> void:
	var visual := mirror.get_node("GummyVisual") as GummyVisual
	var x := 50.0 + float(index % 5) * 200.0
	var y := 85.0 + float(index / 5) * 165.0
	mirror.position = Vector3(x - 500.0, 425.0 - y, 0.0)
	# Tamaño uniforme solo en la lámina de comparación, no durante el juego.
	var comparison_scale: float = (22.5 if "--small-cubes" in OS.get_cmdline_user_args() else 45.0) / mirror._radius
	mirror.scale = Vector3.ONE * comparison_scale
	mirror.set_process(false)
	visual.set_process(false)
	visual.product_ballistic.stop()
	visual.particles.hide()
	visual.hit_particles.hide()
	visual.cube.show()
	visual.cube.rotation = Vector3(0.15, 0.25, 0.0)
	if "--rotated" in OS.get_cmdline_user_args():
		visual.cube.rotation = Vector3(0.35, 0.8, 0.45)
	visual.product.show()
	visual.product.scale = Vector3.ONE
	visual.product.position = Vector3(85.0 / comparison_scale, 0.0, 0.0)
	visual.product.rotation = Vector3.ZERO
	var label := Label.new()
	var prefix := "%02d" % (index + 1) if index < 20 else "★"
	label.text = "%s · %s\n%s" % [prefix, title, finish_name]
	label.position = Vector2(x - 42.0, y + 47.0)
	label.size = Vector2(190.0, 62.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_contents = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	viewport.add_child(label)

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	same_colors = "--same-colors" in OS.get_cmdline_user_args()
	root.get_node("SoundManager").is_sound_enabled = false
	root.get_node("GameManager").set_process(false)
	var database: Script = load("res://src/models/catalogs/recipe_database.gd")
	var palette: Resource = load("res://assets/materials/palette.tres")
	var ids: Array[String] = database.get_sorted_recipe_ids()
	var expected_ids: Array[String] = ["bear_classic", "ring", "ring_premium", "worm", "worm_premium", "bottle", "bottle_premium", "heart", "heart_premium", "fish", "fish_premium", "crocodile", "crocodile_premium", "shark", "shark_premium", "dragon", "dragon_premium", "unicorn", "unicorn_premium", "bear_crown"]
	_check(ids == expected_ids and palette.tiers.size() == ids.size(), "Se conservan las 20 recetas y hay un material por tier")
	viewport = SubViewport.new()
	viewport.size = Vector2i(1000, 850)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	world = load("res://src/game/visuals/projectile3_d_world.tscn").instantiate()
	viewport.add_child(world)
	var block_scene: PackedScene = load("res://src/game/visuals/projectile3_d.tscn")
	var normals: Array[Material] = []
	var spawn_colors: Array[Color] = []
	var golden_mirror: Node3D
	for index in ids.size():
		var fd: Resource = database.create_block_recipe(ids[index])
		var snapshot := _snapshot(fd)
		var mirror: Node3D = block_scene.instantiate()
		world.add_child(mirror)
		mirror.setup_block(fd, false, 1.5)
		mirror.set_process(false)
		var visual := mirror.get_node("GummyVisual") as GummyVisual
		var cube := _mesh(visual.cube)
		var bear := _mesh(visual.product)
		var cube_source: Node3D = RecipeVisualLibrary.cube_scene(fd.id).instantiate()
		var gummy_source: Node3D = RecipeVisualLibrary.gummy_scene(fd.id).instantiate()
		_check(cube.mesh == _mesh(cube_source).mesh and bear.mesh == _mesh(gummy_source).mesh, "Geometría definitiva para " + fd.id)
		cube_source.free()
		gummy_source.free()
		var source: ShaderMaterial = palette.material_for(fd.unlock_order, false)
		var same_finish: bool = visual.appearance_material.shader == source.shader
		for parameter in ["opacity", "surface_roughness", "specular_strength", "edge_opacity", "volume_contrast", "pattern_mode", "pattern_scale", "pattern_mix", "sugar_amount", "sugar_scale"]:
			same_finish = same_finish and visual.appearance_material.get_shader_parameter(parameter) == source.get_shader_parameter(parameter)
		_check(same_finish, "Color aleatorio conserva el acabado para " + fd.id)
		_check(visual.palette.has(visual.current_color) and visual.appearance_material != source, "Color de spawn aleatorio y material propio para " + fd.id)
		_check(visual.palette == expected_colors and expected_colors.has(visual.current_color), "Paleta exacta de 8 colores en " + fd.id)
		_check(material_color(visual) == visual.current_color and expected_colors.has(visual.appearance_material.get_shader_parameter("secondary_color")), "Colores del material solo de la paleta fija en " + fd.id)
		if not spawn_colors.has(visual.current_color):
			spawn_colors.append(visual.current_color)
		var cube_material := cube.material_override as ShaderMaterial
		var gummy_material := bear.material_override as ShaderMaterial
		_check(cube_material != gummy_material and cube_material.shader == gummy_material.shader, "Copias locales del mismo shader para " + fd.id)
		for parameter: String in ["primary_color", "secondary_color", "cube_visual_enabled", "cube_pattern", "sugar_amount", "sugar_scale", "surface_roughness", "opacity", "pattern_split", "pattern_width", "pattern_contrast", "pattern_frequency", "sugar_coverage", "premium_finish", "gold_finish", "soft_finish", "specular_strength", "volume_contrast"]:
			_check(cube_material.get_shader_parameter(parameter) == gummy_material.get_shader_parameter(parameter), "Identidad compartida cubo/gomita: " + fd.id + "/" + parameter)
		_check(gummy_material.get_shader_parameter("cube_axis") == RecipeVisualLibrary.product_pattern_axis(fd.id, cube_material.get_shader_parameter("cube_axis")), "Distribución equivalente adaptada a geometría: " + fd.id)
		_check(cube_material.get_shader_parameter("primary_color") == visual.current_color and cube_material.get_shader_parameter("secondary_color") == visual.appearance_material.get_shader_parameter("secondary_color"), "Cubo conserva ambos colores runtime en " + fd.id)
		_check(source.get_shader_parameter("cube_visual_enabled") != true, "El catálogo compartido no recibe parámetros runtime en " + fd.id)
		for previous in range(index):
			var family := RecipeVisualLibrary.cube_index(fd.id)
			if family == RecipeVisualLibrary.cube_index(ids[previous]):
				_check(RecipeVisualLibrary.visual_signature(fd.id) != RecipeVisualLibrary.visual_signature(ids[previous]), "Variante distinta dentro del cubo asignado: " + ids[previous] + "/" + fd.id)
		_check(not normals.has(visual.appearance_material), "Variante diferenciada para " + fd.id)
		normals.append(visual.appearance_material)
		var material := visual.appearance_material as ShaderMaterial
		_check(material.shader.resource_path.ends_with("gummy.gdshader"), "Shader gummy ligero compartido en " + fd.id)
		var opacity: Variant = material.get_shader_parameter("opacity")
		var expected_opacity := 0.9 if source.resource_path.contains("/sugar/") else 0.8
		_check(opacity is float and is_equal_approx(opacity, expected_opacity), "Opacidad exacta: lisas 80%, azucaradas 90% en " + fd.id)
		mirror.play_hit()
		visual._hit_tween.custom_step(0.04)
		_check(not visual.cube.scale.is_equal_approx(Vector3.ONE), "Wobble existente funciona en " + fd.id)
		visual._hit_tween.custom_step(1.0)
		_check(visual.cube.scale.is_equal_approx(Vector3.ONE), "Wobble recupera forma en " + fd.id)
		mirror.break_apart()
		_check(not visual.cube.visible and visual.product.visible and not mirror._broken_has_halves, "Transformación existente a un osito para " + fd.id)
		_check(material_color(visual) == visual.current_color and cube_material.get_shader_parameter("primary_color") == visual.current_color and visual.particles.material_override.albedo_color == visual.current_color, "Ruptura conserva exactamente el color en cubo, osito y partículas de " + fd.id)
		_check(_snapshot(fd) == snapshot, "Datos originales intactos para " + fd.id)
		if capture:
			if same_colors:
				visual.set_color(expected_colors[0])
				visual.appearance_material.set_shader_parameter("secondary_color", expected_colors[0])
				visual._refresh_cube_appearance()
				_check(cube.material_override.get_shader_parameter("primary_color") == expected_colors[0] and cube.material_override.get_shader_parameter("secondary_color") == expected_colors[0], "Comparación real con ambos tonos idénticos en " + fd.id)
			_show_pair(mirror, index, fd.display_name, RecipeVisualLibrary.cube_variant(fd.id)["name"])
		else:
			mirror.queue_free()

		var gold: Node3D = block_scene.instantiate()
		world.add_child(gold)
		gold.setup_block(fd, true, 1.5)
		var gold_visual := gold.get_node("GummyVisual") as GummyVisual
		_check(gold_visual.appearance_material == palette.golden_material and _mesh(gold_visual.cube).material_override == _mesh(gold_visual.product).material_override, "Dorada conserva oro fijo en cubo/osito de " + fd.id)
		_check(_snapshot(fd) == snapshot, "Variante dorada no modifica valores de " + fd.id)
		if golden_mirror == null and capture:
			golden_mirror = gold
			_show_pair(gold, 22, "Dorada", "Oro metálico opaco")
		else:
			gold.queue_free()

	_check(spawn_colors.size() > 1, "Los spawns muestran varios colores reales, no un tinte fijo")
	var base_shader: Shader = palette.tiers[0].shader
	_check(not base_shader.code.contains("hint_screen_texture") and RecipeVisualLibrary.cube_variant("bear_classic")["gold_finish"] == 0.0 and RecipeVisualLibrary.cube_variant("bear_crown")["gold_finish"] > 0.0, "Reflejo simulado reservado al final; sin refracción de pantalla")
	var candy: Node3D = block_scene.instantiate()
	world.add_child(candy)
	candy.setup_obstacle(40.0)
	_check(candy.is_obstacle and not candy.has_node("GummyVisual") and _mesh(candy.get_node("Whole")).mesh is ArrayMesh, "Terrón de azúcar conserva la malla del GLB original")
	var original: ShaderMaterial = palette.tiers[0]
	var original_color: Color = original.get_shader_parameter("primary_color")
	var custom: Node3D = block_scene.instantiate()
	world.add_child(custom)
	custom.setup_block(database.create_block_recipe("bear_classic"), false)
	custom.get_node("GummyVisual").set_color(Color.BLUE)
	_check(original.get_shader_parameter("primary_color") == original_color, "Personalizar una instancia no modifica el material compartido")
	candy.queue_free()
	custom.queue_free()
	await _test_fixed_palette(palette.tiers[0])
	if capture:
		for frame in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var suffix := "_same_colors" if same_colors else "_materials"
		if "--small-cubes" in OS.get_cmdline_user_args():
			suffix += "_45px"
		if "--rotated" in OS.get_cmdline_user_args():
			suffix += "_rotated"
		viewport.get_texture().get_image().save_png("/tmp/opencode/gummy_20" + suffix + ".png")
	viewport.queue_free()
	await process_frame
	print("Materiales Crazy Gummy: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)

func material_color(visual: GummyVisual) -> Color:
	return visual.appearance_material.get_shader_parameter("primary_color")

func _test_fixed_palette(base_material: ShaderMaterial) -> void:
	var color_viewport := SubViewport.new()
	color_viewport.size = Vector2i(1000, 450)
	color_viewport.own_world_3d = true
	color_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(color_viewport)
	var color_world: Node3D = load("res://src/game/visuals/projectile3_d_world.tscn").instantiate()
	color_viewport.add_child(color_world)
	var scene: PackedScene = load("res://src/game/visuals/gummy_visual.tscn")
	var names: Array[String] = ["Rojo", "Naranja", "Amarillo", "Verde lima", "Aqua", "Azul", "Violeta", "Rosa"]
	for index in expected_colors.size():
		var visual: GummyVisual = scene.instantiate()
		color_world.add_child(visual)
		# Fuerza cada color de la paleta solo en la prueba; el juego conserva sus 8 índices.
		visual.palette = [expected_colors[index]]
		visual.setup(35.0, base_material)
		var chosen_color := visual.current_color
		_check(chosen_color == expected_colors[index], "Color hexadecimal exacto: " + names[index])
		_check(visual.appearance_material.shader == base_material.shader and visual.appearance_material.get_shader_parameter("opacity") == base_material.get_shader_parameter("opacity") and visual.appearance_material.get_shader_parameter("surface_roughness") == base_material.get_shader_parameter("surface_roughness"), "Mismo material base para " + names[index])
		visual.break_apart()
		_check(visual.current_color == chosen_color and material_color(visual) == chosen_color and _mesh(visual.cube).material_override.get_shader_parameter("primary_color") == chosen_color and (visual.particles.material_override as StandardMaterial3D).albedo_color == chosen_color, "Cubo, osito y partículas heredan el color exacto: " + names[index])
		if capture:
			var x := 70.0 + float(index % 4) * 250.0
			var y := 95.0 + float(index / 4) * 205.0
			visual.position = Vector3(x - 500.0, 225.0 - y, 0.0)
			visual.set_process(false)
			visual.product_ballistic.stop()
			visual.particles.hide()
			visual.hit_particles.hide()
			visual.cube.show()
			visual.cube.rotation = Vector3(0.15, 0.25, 0.0)
			visual.product.position = Vector3(85.0, 0.0, 0.0)
			var label := Label.new()
			label.text = names[index] + "\n#" + chosen_color.to_html(false).to_upper()
			label.position = Vector2(x - 45.0, y + 50.0)
			label.size = Vector2(185.0, 50.0)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 16)
			color_viewport.add_child(label)
		else:
			visual.queue_free()
	if capture:
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		color_viewport.get_texture().get_image().save_png("/tmp/opencode/gummy_fixed_palette.png")
	color_viewport.queue_free()
	await process_frame
