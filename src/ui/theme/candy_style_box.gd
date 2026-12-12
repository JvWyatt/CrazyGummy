@tool
class_name CandyStyleBox
extends StyleBox
## Superficie "caramelo": base con relieve inferior, cara y brillo superior.
## Se dibuja por código (nítida a cualquier tamaño, sin texturas). Al pulsar,
## la cara baja y el relieve se acorta.

@export var face: Color = Color("#8a55d6")
@export var lip: Color = Color("#4a2a80")
@export var edge: Color = Color("#b58cf0")
@export var radius: int = 22
@export var lip_height: float = 7.0
@export var sink: float = 0.0
@export var gloss: float = 0.2
@export var shadow: int = 6
## Botón de cerrar: dibuja una equis en lugar de depender de un glifo.
@export var cross: bool = false

var _base := StyleBoxFlat.new()
var _top := StyleBoxFlat.new()
var _shine := StyleBoxFlat.new()

func _draw(canvas_item: RID, rect: Rect2) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var r: int = mini(radius, int(minf(rect.size.x, rect.size.y) * 0.5))
	var depth: float = minf(lip_height, rect.size.y * 0.18)
	var down: float = minf(sink, depth)

	_base.bg_color = lip
	_base.set_corner_radius_all(r)
	_base.shadow_size = shadow
	_base.shadow_color = Color(0.03, 0.0, 0.09, 0.45)
	_base.shadow_offset = Vector2(0, 4)
	_base.draw(canvas_item, Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, down)))

	var top_rect := Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, depth))
	_top.bg_color = face
	_top.set_corner_radius_all(r)
	_top.border_color = edge
	_top.set_border_width_all(2)
	_top.draw(canvas_item, top_rect)

	if gloss > 0.0 and top_rect.size.y >= 14.0 and top_rect.size.x >= 20.0:
		_shine.bg_color = Color(1, 1, 1, gloss)
		var side: float = minf(r * 0.55, top_rect.size.x * 0.12)
		var height: float = maxf(3.0, top_rect.size.y * 0.26)
		_shine.set_corner_radius_all(int(height * 0.5))
		_shine.draw(canvas_item, Rect2(top_rect.position + Vector2(side, 4), Vector2(top_rect.size.x - side * 2.0, height)))

	if cross:
		var center: Vector2 = top_rect.get_center()
		var arm: float = minf(top_rect.size.x, top_rect.size.y) * 0.19
		for direction: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			RenderingServer.canvas_item_add_line(canvas_item, center - direction * arm, center + direction * arm, Color.WHITE, maxf(4.0, arm * 0.5), true)
