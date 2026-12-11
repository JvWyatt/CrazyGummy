extends "res://src/game/motion/ballistic.gd"
## Solo producto visual: el movimiento de cubos/obstáculos sigue en Ballistic.
@export_range(0.0, 3.0, 0.05) var vertical_drag: float = 1.2

func _physics_process(delta: float) -> void:
	if is_active:
		# Resistencia del aire vertical, conserva el impulso inicial y el eje X.
		velocity.y *= exp(-vertical_drag * delta)
	super._physics_process(delta)
