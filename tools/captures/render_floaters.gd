extends SceneTree
## Renderiza con fondo transparente los modelos 3D reales del juego para usarlos
## como decoración 2D (assets/ui/backgrounds/floaters/). Ejecutar SIN --headless:
##   godot --path . --script tools/captures/render_floaters.gd

const OUTPUT := "res://assets/ui/backgrounds/floaters/"
const SIZE := 256
# nombre de salida: [receta, color, orientación en grados]
const GUMMIES := {
	"heart": ["heart", "#ff5c9a", Vector3(0, -18, 0)],
	"ring": ["ring", "#ff9a2e", Vector3(0, -22, 0)],
	"bear": ["bear_classic", "#f2384a", Vector3(0, -16, 0)],
	"worm": ["worm", "#72d94c", Vector3(0, -10, 0)],
	"fish": ["fish", "#32a8f0", Vector3(0, -14, 0)],
	"dragon": ["dragon", "#9b55e7", Vector3(0, -20, 0)],
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var recipes: GDScript = load("res://src/models/catalogs/recipe_database.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world: Node3D = load("res://src/game/visuals/projectile3_d_world.tscn").instantiate()
	viewport.add_child(world)
	var names: Array = GUMMIES.keys()
	names.append("hard_candy")
	for item: String in names:
		var model: Node3D = load("res://src/game/visuals/projectile3_d.tscn").instantiate()
		world.add_child(model)
		if item == "hard_candy":
			model.setup_obstacle(150.0)
			model.rotation_degrees = Vector3(18, 28, 8)
		else:
			var recipe: Resource = recipes.get_recipe_data(GUMMIES[item][0]).duplicate()
			recipe.radius = 150.0
			model.setup_block(recipe, false)
			var visual: Node3D = model.get_node("GummyVisual")
			visual.set_color(Color(GUMMIES[item][1]))
			visual.get_node("Cube").hide()
			visual.get_node("Product").show()
			visual.get_node("Product").rotation_degrees = GUMMIES[item][2]
		model.position = Vector3.ZERO
		model.set_process(false)
		for frame in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path(OUTPUT + item + ".png"))
		print("floater: ", item, " ", image.get_used_rect())
		model.queue_free()
		await process_frame
	quit()
