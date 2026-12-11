extends RefCounted
class_name RecipeVisualLibrary
## Catálogo visual: geometrías definitivas y acabados reutilizables de cubo.

const RECIPE_IDS = ["bear_classic", "ring", "ring_premium", "worm", "worm_premium", "bottle", "bottle_premium", "heart", "heart_premium", "fish", "fish_premium", "crocodile", "crocodile_premium", "shark", "shark_premium", "dragon", "dragon_premium", "unicorn", "unicorn_premium", "bear_crown"]
const GUMMIES = [
	preload("res://assets/models/gummies/gummy_01_bear.glb"),
	preload("res://assets/models/gummies/gummy_02_ring.glb"),
	preload("res://assets/models/gummies/gummy_03_ring_premium.glb"),
	preload("res://assets/models/gummies/gummy_04_worm.glb"),
	preload("res://assets/models/gummies/gummy_04_worm.glb"),
	preload("res://assets/models/gummies/gummy_06_bottle.glb"),
	preload("res://assets/models/gummies/gummy_06_bottle.glb"),
	preload("res://assets/models/gummies/gummy_08_heart.glb"),
	preload("res://assets/models/gummies/gummy_09_heart_premium.glb"),
	preload("res://assets/models/gummies/gummy_10_fish.glb"),
	preload("res://assets/models/gummies/gummy_10_fish.glb"),
	preload("res://assets/models/gummies/gummy_12_crocodile.glb"),
	preload("res://assets/models/gummies/gummy_12_crocodile.glb"),
	preload("res://assets/models/gummies/gummy_14_shark.glb"),
	preload("res://assets/models/gummies/gummy_15_shark_premium.glb"),
	preload("res://assets/models/gummies/gummy_16_dragon.glb"),
	preload("res://assets/models/gummies/gummy_17_dragon_premium.glb"),
	preload("res://assets/models/gummies/gummy_18_unicorn.glb"),
	preload("res://assets/models/gummies/gummy_19_unicorn_premium.glb"),
	preload("res://assets/models/gummies/gummy_20_bear_crown.glb"),
]
const CUBES = [
	preload("res://assets/models/cubes/cube_01_classic.glb"),
	preload("res://assets/models/cubes/cube_02_wavy.glb"),
	preload("res://assets/models/cubes/cube_03_faceted.glb"),
	preload("res://assets/models/cubes/cube_04_relief.glb"),
	preload("res://assets/models/cubes/cube_05_crown.glb"),
	preload("res://assets/models/cubes/cube_06_crown_exclusive.glb"),
	preload("res://assets/models/cubes/cube_07_crown_exclusive.glb"),
]
const CUBE_NAMES = ["Cubo 1", "Cubo 2", "Cubo 3", "Cubo 4", "Cubo 5", "Cubo 6", "Crown"]
# Índices de familia 0–6 en el orden canónico, sin reordenar recetas.
const CUBE_FAMILIES = [0, 0, 0, 1, 1, 2, 2, 2, 2, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 6]
const CUBE_VARIANTS = ["V1", "V2", "V4", "V1", "V2", "V3", "V4", "V1", "V2", "V1", "V4", "V1", "V4", "V2", "V3", "V1", "V3", "V2", "V4", "CROWN"]
const PROFILE_DEFAULTS = {
	"cube_pattern": 0, "cube_axis": Vector3.RIGHT, "pattern_split": 0.5,
	"pattern_width": 0.20, "pattern_contrast": 0.48, "pattern_frequency": 3.0,
	"sugar_amount": 0.0, "sugar_coverage": 0, "surface_roughness": 0.18,
	"specular_strength": 0.65, "opacity": 0.82, "volume_contrast": 0.10,
	"premium_finish": 0.0, "gold_finish": 0.0, "soft_finish": 0.0,
	"rim_strength": 0.24, "edge_opacity": 0.08, "pattern_mode": 0,
	"pattern_mix": 1.0,
}
const VISUAL_VARIANTS = {
	"V1": {"name": "V1 · Liso, un tono", "zones": 1},
	"V2": {"name": "V2 · Liso, dos tonos", "zones": 2, "cube_pattern": 1},
	"V3": {"name": "V3 · Azúcar, un tono", "zones": 1, "sugar_amount": 0.8, "surface_roughness": 0.4, "opacity": 0.90},
	"V4": {"name": "V4 · Azúcar, dos tonos", "zones": 2, "cube_pattern": 1, "sugar_amount": 0.8, "surface_roughness": 0.4, "opacity": 0.90},
}
# Crown es el final exclusivo, separado de los cuatro acabados base.
const CROWN_FINISH = {"name": "Crown exclusivo", "zones": 1, "surface_roughness": 0.13, "specular_strength": 0.9, "opacity": 0.94, "gold_finish": 0.85}
# Solo distribución de zonas según la forma; no acabados extra ni colores fijos.
const RECIPE_PARAMETERS = {
	"ring_premium": {"cube_pattern": 4, "pattern_frequency": 2.0},
	"heart_premium": {"cube_pattern": 6, "pattern_width": 0.30},
	"bottle_premium": {"cube_axis": Vector3.UP, "pattern_split": 0.66},
}

const HARD_CANDY = preload("res://assets/models/obstacles/obstacle_hard_candy.glb")

static func recipe_index(recipe_id: String) -> int:
	var index := RECIPE_IDS.find(recipe_id)
	assert(index >= 0, "Receta sin geometría definitiva: " + recipe_id)
	return maxi(index, 0)

static func cube_index(recipe_id: String) -> int:
	return CUBE_FAMILIES[recipe_index(recipe_id)]

static func gummy_scene(recipe_id: String) -> PackedScene:
	return GUMMIES[recipe_index(recipe_id)]

static func cube_scene(recipe_id: String) -> PackedScene:
	return CUBES[cube_index(recipe_id)]

static func cube_name(recipe_id: String) -> String:
	return CUBE_NAMES[cube_index(recipe_id)]

static func product_orientation(recipe_id: String) -> Vector3:
	# El cocodrilo se exportó longitudinal al eje Z: presentar su perfil.
	return Vector3(0, 90, 0) if recipe_id in ["crocodile", "crocodile_premium"] else Vector3.ZERO

static func cube_variant(recipe_id: String) -> Dictionary:
	var profile: String = CUBE_VARIANTS[recipe_index(recipe_id)]
	var variant := PROFILE_DEFAULTS.duplicate()
	variant.merge(CROWN_FINISH if profile == "CROWN" else VISUAL_VARIANTS[profile], true)
	variant.merge(RECIPE_PARAMETERS.get(recipe_id, {}), true)
	variant["profile"] = profile
	return variant

static func visual_signature(recipe_id: String) -> Dictionary:
	var signature := cube_variant(recipe_id)
	for field: String in ["name", "profile", "zones"]:
		signature.erase(field)
	return signature

static func cube_material(recipe_id: String, source: ShaderMaterial, bounds: AABB) -> ShaderMaterial:
	var material := source.duplicate() as ShaderMaterial
	var variant := cube_variant(recipe_id)
	for parameter: String in variant:
		if parameter not in ["name", "profile", "zones"]:
			material.set_shader_parameter(parameter, variant[parameter])
	material.set_shader_parameter("cube_visual_enabled", true)
	material.set_shader_parameter("cube_bounds_min", bounds.position)
	material.set_shader_parameter("cube_bounds_size", bounds.size)
	material.set_shader_parameter("sugar_scale", 18.0)
	return material

static func motion_profile(recipe_id: String) -> Dictionary:
	# Flexión local económica: conserva la trayectoria común y se adapta al largo.
	const PROFILES = {
		"worm": {"bend": 0.09, "axis": Vector3.UP, "speed": 7.0},
		"worm_premium": {"bend": 0.09, "axis": Vector3.UP, "speed": 7.0},
		"crocodile": {"bend": 0.025, "axis": Vector3.FORWARD, "speed": 5.0},
		"crocodile_premium": {"bend": 0.025, "axis": Vector3.FORWARD, "speed": 5.0},
		"shark": {"bend": 0.02, "axis": Vector3.UP, "speed": 5.0},
		"shark_premium": {"bend": 0.02, "axis": Vector3.UP, "speed": 5.0},
	}
	return PROFILES.get(recipe_id, {"bend": 0.0, "axis": Vector3.UP, "speed": 5.0}).duplicate()

static func product_pattern_axis(recipe_id: String, cube_axis: Vector3) -> Vector3:
	# Eje longitudinal de la silueta, en el espacio completo del modelo presentado.
	# Peces/cocodrilos/tiburones/ponys: cabeza–cuerpo–cola sobre X.
	# Gusano: su longitud principal y cabeza/cola recorren Y.
	if recipe_id in ["worm", "worm_premium"]:
		return Vector3.UP
	return cube_axis
