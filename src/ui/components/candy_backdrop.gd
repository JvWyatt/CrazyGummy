class_name CandyBackdrop
extends ColorRect
## Fondo animado compartido por menú y gameplay. El shader pinta la atmósfera y,
## opcionalmente, las gomitas del juego flotan por los bordes.
## Puramente visual: no captura input.

const SHADER: Shader = preload("res://assets/materials/ui/candy_backdrop.gdshader")
# Renders transparentes de los modelos reales (tools/captures/render_floaters.gd).
const FLOATER_DIR: String = "res://assets/ui/backgrounds/floaters/"
# posición normalizada, tamaño px, opacidad, modelo.
const FLOATERS: Array[Array] = [
	[Vector2(0.11, 0.15), 130.0, 0.75, "heart"],
	[Vector2(0.89, 0.21), 150.0, 0.75, "ring"],
	[Vector2(0.07, 0.44), 110.0, 0.55, "worm"],
	[Vector2(0.93, 0.47), 130.0, 0.55, "fish"],
	[Vector2(0.10, 0.80), 140.0, 0.35, "bear"],
	[Vector2(0.90, 0.91), 160.0, 0.35, "dragon"],
]

@export var show_floaters: bool = false
## Gameplay: fondo más sereno para que cubos y trazo destaquen.
@export var calm: bool = false

var _sprites: Array[TextureRect] = []
var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	material = shader_material
	if calm:
		shader_material.set_shader_parameter("top_color", Color(0.10, 0.08, 0.22))
		shader_material.set_shader_parameter("bottom_color", Color(0.045, 0.06, 0.13))
		shader_material.set_shader_parameter("glow_strength", 0.15)
		shader_material.set_shader_parameter("ray_strength", 0.015)
		shader_material.set_shader_parameter("bubble_strength", 0.09)
	if show_floaters:
		for entry: Array in FLOATERS:
			var sprite := TextureRect.new()
			sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sprite.texture = load(FLOATER_DIR + str(entry[3]) + ".png") as Texture2D
			sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sprite.size = Vector2.ONE * float(entry[1])
			sprite.pivot_offset = sprite.size * 0.5
			sprite.modulate = Color(1, 1, 1, float(entry[2]))
			add_child(sprite)
			_sprites.append(sprite)
	resized.connect(_on_resized)
	visibility_changed.connect(func(): set_process(show_floaters and is_visible_in_tree()))
	set_process(show_floaters)
	_on_resized()

func _on_resized() -> void:
	if size.x > 0.0:
		(material as ShaderMaterial).set_shader_parameter("aspect", size.y / size.x)
	_place_floaters()

func _process(delta: float) -> void:
	_time += delta
	_place_floaters()

func _place_floaters() -> void:
	for index in _sprites.size():
		var entry: Array = FLOATERS[index]
		var sprite := _sprites[index]
		var phase: float = float(index) * 1.7
		var bob := Vector2(sin(_time * 0.55 + phase) * 7.0, sin(_time * 0.8 + phase) * 14.0)
		sprite.position = (entry[0] as Vector2) * size - sprite.size * 0.5 + bob
		sprite.rotation = sin(_time * 0.45 + phase) * 0.18
