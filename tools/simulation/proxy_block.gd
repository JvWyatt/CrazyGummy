extends GummyBlock
## Se heredan setup/die reales: solo se omite presentación, nunca premios.

func _spawn_floating_text(_text: String, _color: Color, _scale_mult: float = 1.0, _duration: float = 0.75) -> void:
	pass

func _emit_gelatin_splash() -> void:
	pass

# El marcador evita escritura de progreso de laboratorio en SaveManager.
func resolve_roll(_kind: String, result: bool) -> bool:
	return result
