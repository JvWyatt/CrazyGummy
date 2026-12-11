extends Node3D
class_name GummyVisual
# Presentación definitiva por receta: no conoce vida, economía ni colisiones.

signal finished

@export_group("Color de gelatina")
@export var palette: Array[Color] = [
	Color("#F2384A"), Color("#FF8A24"), Color("#FFD83D"), Color("#72D94C"),
	Color("#20E6C1"), Color("#32A8F0"), Color("#9B55E7"), Color("#FF65A3")
]
@export var fallback_color: Color = Color("#F2384A")
@export var randomize_material_color: bool = true
@export_range(0.0, 1.0, 0.01) var roughness: float = 0.25
@export_group("Impacto")
@export var squash: Vector3 = Vector3(1.18, 0.72, 1.18)
@export var stretch: Vector3 = Vector3(0.92, 1.18, 0.92)
@export_range(0.01, 0.2, 0.01) var squash_duration: float = 0.05
@export_range(0.01, 0.2, 0.01) var stretch_duration: float = 0.07
@export_range(0.01, 0.5, 0.01) var recovery_duration: float = 0.16
@export_range(0.0, 2.0, 0.05) var hit_particle_extent_ratio: float = 0.8
@export_range(0.0, 2.0, 0.05) var hit_particle_front_ratio: float = 1.25
@export_group("Producto terminado")
@export_range(0.1, 2.0, 0.05) var product_scale: float = 1.0
@export var product_rotation_degrees: Vector3 = Vector3.ZERO
@export var product_offset: Vector3 = Vector3.ZERO
@export_range(0.01, 0.5, 0.01) var product_reveal_duration: float = 0.12
@export_range(0.1, 1.0, 0.05) var product_reveal_scale: float = 0.65
@export var product_fallback_velocity: Vector2 = Vector2(100.0, -250.0)
@export_range(0.1, 1.0, 0.005) var product_gravity_scale: float = 0.575
@export_range(50.0, 600.0, 5.0) var product_release_speed: float = 345.0
@export_range(0.0, 45.0, 1.0) var product_sway_angle_degrees: float = 18.0
@export_range(0.1, 6.0, 0.1) var product_sway_speed: float = 2.0

var current_color: Color
var appearance_material: Material
var _cube_recipe_id: String = ""
var _product_materials: Array[ShaderMaterial] = []
var _product_spin: Vector3 = Vector3.ZERO
var _inertial_rotation: Vector3 = Vector3.ZERO
var _motion_profile: Dictionary = {}
var _product_model_scale: Vector3 = Vector3.ONE
var _visual_rng := RandomNumberGenerator.new()
var _materials: Array[StandardMaterial3D] = []
var _hit_tween: Tween
var _broken: bool = false
var _product_sway_direction: float = 1.0
var _broken_elapsed: float = 0.0
var _radius: float = 0.0

@onready var cube: Node3D = $Cube
@onready var product: Node3D = $Product
@onready var product_model: Node3D = $Product/Model
@onready var particles: CPUParticles3D = $Burst
@onready var hit_particles: CPUParticles3D = $HitBurst
@onready var product_motion: Node2D = $ProductMotion
@onready var product_ballistic: Ballistic = $ProductMotion/Ballistic

func setup(radius: float, appearance: Material = null, golden: bool = false, recipe_id: String = "bear_classic") -> void:
	_radius = radius
	_cube_recipe_id = "" if golden else recipe_id
	_motion_profile = RecipeVisualLibrary.motion_profile(recipe_id)
	_install_model($Cube/Model, RecipeVisualLibrary.cube_scene(recipe_id))
	_install_model($Product/Model, RecipeVisualLibrary.gummy_scene(recipe_id))
	$Product/Model.rotation_degrees = RecipeVisualLibrary.product_orientation(recipe_id)
	_visual_rng.randomize()
	particles.seed = _visual_rng.randi()
	hit_particles.seed = _visual_rng.randi()
	hit_particles.emission_box_extents = Vector3(radius, radius, 0.0) * hit_particle_extent_ratio
	for emitter: CPUParticles3D in [particles, hit_particles]:
		# Material propio: el RGB no depende del tinte de vértices del backend.
		emitter.material_override = emitter.mesh.surface_get_material(0).duplicate()
		emitter.color = Color.WHITE
	set_process(false)
	_fit_model($Cube/Model, radius)
	_fit_model($Product/Model, radius * product_scale)
	_product_model_scale = product_model.scale
	product.rotation_degrees = product_rotation_degrees
	product.position = product_offset
	if appearance != null:
		appearance_material = appearance
		_assign_appearance(cube)
		_assign_appearance(product)
		if appearance is ShaderMaterial:
			var tint: Variant = appearance.get_shader_parameter("primary_color")
			current_color = tint if tint is Color else fallback_color
		elif appearance is BaseMaterial3D:
			current_color = appearance.albedo_color
		if randomize_material_color and not golden and not palette.is_empty():
			# Un índice uniforme: todos los colores tienen la misma probabilidad.
			var color_index := _visual_rng.randi_range(0, palette.size() - 1)
			set_color(palette[color_index])
			if appearance_material is ShaderMaterial:
				# Los patrones bicolor también usan la paleta fija, sin generar tonos HSV.
				appearance_material.set_shader_parameter("secondary_color", palette[(color_index + palette.size() / 2) % palette.size()])
		else:
			_set_particle_color(current_color)
		_refresh_cube_appearance()
		return
	_prepare_materials(cube)
	_prepare_materials(product)
	var color := fallback_color
	if not palette.is_empty():
		color = palette[_visual_rng.randi_range(0, palette.size() - 1)]
	set_color(color)

# Permite variantes visuales futuras (por ejemplo doradas) con los mismos modelos.
func set_color(color: Color) -> void:
	current_color = color
	if appearance_material != null:
		# El cubo y la gomita comparten su copia, sin modificar el acabado base del tier.
		appearance_material = appearance_material.duplicate()
		if appearance_material is ShaderMaterial:
			appearance_material.set_shader_parameter("primary_color", color)
		elif appearance_material is BaseMaterial3D:
			appearance_material.albedo_color = color
		_assign_appearance(cube)
		_assign_appearance(product)
		_refresh_cube_appearance()
	for material in _materials:
		material.albedo_color = color
	_set_particle_color(color)

func _set_particle_color(color: Color) -> void:
	for emitter: CPUParticles3D in [particles, hit_particles]:
		(emitter.material_override as StandardMaterial3D).albedo_color = color

func _assign_appearance(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = appearance_material

func _refresh_cube_appearance() -> void:
	if _cube_recipe_id.is_empty() or not appearance_material is ShaderMaterial:
		return
	# La misma variante se traduce al AABB de cada geometría, sin cambiar colores.
	_product_materials.clear()
	for model: Node3D in [cube, product]:
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var pattern_bounds := AABB()
		var has_bounds := false
		for node in meshes:
			var mesh_instance := node as MeshInstance3D
			var relative := model.global_transform.affine_inverse() * mesh_instance.global_transform
			var box: AABB = relative * mesh_instance.mesh.get_aabb()
			pattern_bounds = pattern_bounds.merge(box) if has_bounds else box
			has_bounds = true
		for node in meshes:
			var mesh_instance := node as MeshInstance3D
			var material := RecipeVisualLibrary.cube_material(
				_cube_recipe_id, appearance_material as ShaderMaterial, mesh_instance.mesh.get_aabb())
			mesh_instance.material_override = material
			# Espacio del modelo completo: neutraliza ejes/rotaciones de importación
			# y evita que cada pieza del GLB repita el patrón por separado.
			material.set_shader_parameter("pattern_transform", model.global_transform.affine_inverse() * mesh_instance.global_transform)
			material.set_shader_parameter("pattern_bounds_min", pattern_bounds.position)
			material.set_shader_parameter("pattern_bounds_size", pattern_bounds.size)
			if model == product:
				material.set_shader_parameter("braid_radial", _cube_recipe_id == "ring_premium")
				material.set_shader_parameter("core_shape", 1 if _cube_recipe_id == "heart_premium" else 0)
				material.set_shader_parameter("cube_axis", RecipeVisualLibrary.product_pattern_axis(
					_cube_recipe_id, material.get_shader_parameter("cube_axis")))
				material.set_shader_parameter("product_bend_axis", _motion_profile["axis"])
				_product_materials.append(material)

func play_hit(is_critical: bool = false) -> void:
	if _broken:
		return
	# Emite delante de la cara visible para que el cubo no oculte los fragmentos.
	hit_particles.global_position = global_position + Vector3(0.0, 0.0, _radius * hit_particle_front_ratio)
	hit_particles.seed = _visual_rng.randi()
	hit_particles.restart()
	_reset_hit()

	# Deformación física elástica: squash (ensanchamiento) -> stretch (contracción) -> pequeño rebote
	var sq := Vector3(1.28, 0.72, 1.28) if not is_critical else Vector3(1.42, 0.60, 1.42)
	var st := Vector3(0.86, 1.18, 0.86) if not is_critical else Vector3(0.80, 1.25, 0.80)
	var rb := Vector3(1.08, 0.94, 1.08)

	_hit_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(cube, "scale", sq, 0.04)
	_hit_tween.tween_property(cube, "scale", st, 0.06).set_trans(Tween.TRANS_SINE)
	_hit_tween.tween_property(cube, "scale", rb, 0.05).set_trans(Tween.TRANS_QUAD)
	_hit_tween.tween_property(cube, "scale", Vector3.ONE, 0.07).set_trans(Tween.TRANS_QUAD)

func _reset_hit() -> void:
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	cube.scale = Vector3.ONE

func break_apart(motion: Ballistic = null, inherited_spin: Vector3 = Vector3.ZERO, inherited_basis: Basis = Basis.IDENTITY) -> void:
	if _broken:
		return
	_broken = true
	_reset_hit()
	cube.hide()
	particles.restart()
	particles.emitting = true
	product.show()
	# Nace con la orientación y el giro que ya llevaba el cubo, sin pose frontal.
	var parent_basis := global_basis.orthonormalized()
	_inertial_rotation = (parent_basis.inverse() * inherited_basis).get_euler()
	product.rotation = _inertial_rotation
	_product_spin = inherited_spin
	_product_sway_direction = -1.0 if inherited_spin.z < 0.0 else 1.0
	var viewport_size := get_viewport().get_visible_rect().size
	var origin := global_position
	var screen_position := Vector2(origin.x + viewport_size.x / 2.0, viewport_size.y / 2.0 - origin.y)
	if motion != null:
		# Mismo origen y dirección tangente, con velocidad propia reducida al salir.
		var release_velocity := motion.velocity.normalized() * product_release_speed
		product_ballistic.launch(screen_position, release_velocity, motion.gravity, motion.wall_left, motion.wall_right, motion.escape_y)
	else:
		product_ballistic.launch(screen_position, product_fallback_velocity)
	product_ballistic.gravity *= product_gravity_scale
	set_process(true)
	product.scale = Vector3.ONE * product_reveal_scale
	for material in _product_materials:
		material.set_shader_parameter("product_bend_amount", _motion_profile["bend"])
	var tween := create_tween()
	tween.tween_property(product, "scale", Vector3.ONE, product_reveal_duration) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_broken_elapsed += delta
	var viewport_size := get_viewport().get_visible_rect().size
	var pos := product_motion.position
	product.global_position = Vector3(pos.x - viewport_size.x / 2.0, viewport_size.y / 2.0 - pos.y, 0.0) + product_offset
	_inertial_rotation += _product_spin * delta
	product.rotation = _inertial_rotation
	if float(_motion_profile["bend"]) > 0.0:
		for material in _product_materials:
			material.set_shader_parameter("product_bend_phase", _broken_elapsed * float(_motion_profile["speed"]))
	if _product_materials.is_empty() and float(_motion_profile["bend"]) > 0.0:
		# Oro usa otro shader: respuesta flexible ligera sin alterar su material.
		var wobble := sin(_broken_elapsed * float(_motion_profile["speed"])) * float(_motion_profile["bend"])
		product_model.scale = _product_model_scale * Vector3(1.0 + wobble, 1.0 - wobble * 0.4, 1.0)
	# Se libera al escapar por abajo, como los cubos; las partículas terminan antes.
	if not product_ballistic.is_active and _broken_elapsed >= maxf(particles.lifetime, hit_particles.lifetime):
		set_process(false)
		finished.emit()

func _prepare_materials(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var source := mesh_instance.get_active_material(surface) as StandardMaterial3D
			var material: StandardMaterial3D = source.duplicate() if source else StandardMaterial3D.new()
			material.roughness = roughness
			mesh_instance.set_surface_override_material(surface, material)
			_materials.append(material)

# Normaliza cada modelo una sola vez; el wobble actúa en su padre visual.
func _install_model(container: Node3D, scene: PackedScene) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.free()
	container.add_child(scene.instantiate())

func _fit_model(model: Node3D, radius: float) -> void:
	var bounds := AABB()
	var has_bounds := false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var relative: Transform3D = (model.get_parent() as Node3D).global_transform.affine_inverse() * mesh_instance.global_transform
		var box: AABB = relative * mesh_instance.mesh.get_aabb()
		bounds = bounds.merge(box) if has_bounds else box
		has_bounds = true
	var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if longest > 0.0:
		var factor := radius * 2.0 / longest
		model.scale *= factor
		model.position = -bounds.get_center() * factor
