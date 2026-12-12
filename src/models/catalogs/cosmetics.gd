class_name Cosmetics
extends RefCounted
## Colores de trazo que se ganan con logros. Solo estética.

const TRAILS: Array[Dictionary] = [
	{"id": "clasico", "name": "Clásico", "achievement": "", "colors": [Color(1.0, 0.35, 0.7, 0.0), Color(0.45, 0.95, 0.9, 0.85), Color.WHITE]},
	{"id": "miel", "name": "Miel", "achievement": "racha_de_30", "colors": [Color(1.0, 0.3, 0.2, 0.0), Color(1.0, 0.6, 0.1, 0.9), Color(1.0, 0.95, 0.6)]},
	{"id": "menta", "name": "Menta", "achievement": "mes_entero", "colors": [Color(0.1, 0.6, 0.9, 0.0), Color(0.3, 1.0, 0.6, 0.9), Color(0.9, 1.0, 0.95)]},
	{"id": "uva", "name": "Uva", "achievement": "trazo_maestro", "colors": [Color(0.4, 0.2, 1.0, 0.0), Color(0.75, 0.35, 1.0, 0.9), Color(1.0, 0.85, 1.0)]},
	{"id": "dorado", "name": "Dorado", "achievement": "centenario", "colors": [Color(1.0, 0.55, 0.0, 0.0), Color(1.0, 0.82, 0.2, 0.95), Color(1.0, 1.0, 0.85)]},
]

static func trail(trail_id: String) -> Dictionary:
	for entry: Dictionary in TRAILS:
		if entry["id"] == trail_id:
			return entry
	return TRAILS[0]

static func gradient(trail_id: String) -> Gradient:
	var result := Gradient.new()
	result.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	result.colors = PackedColorArray(trail(trail_id)["colors"])
	return result
