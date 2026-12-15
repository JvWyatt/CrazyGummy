@tool
class_name CloseButton
extends Button
## Botón de cerrar de los paneles: cuadrado, con el mismo morado de los demás botones y una «X».
## Los paneles solo conectan su señal `pressed`. El tamaño de la X sale de la variante de tema «CloseButton».

func _ready() -> void:
	text = "X"
	accessibility_name = "Cerrar"
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(56, 56)
	# Cuadrado: no se estira con la cabecera.
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	theme_type_variation = &"CloseButton"
