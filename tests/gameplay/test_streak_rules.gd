extends SceneTree
## Reglas de la racha con el flujo real de golpes (SwipeController + GummyBlock + terrones).
## Ejecutar con XDG_DATA_HOME aislado.

var failures: int = 0
var checks: int = 0
var game: Node
var stats: Node
var main: Node
var breaks: Array[int] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _frames(count: int = 4) -> void:
	for frame in count:
		await process_frame

func _clear() -> void:
	main.block_spawner.clear_all()
	game.is_round_active = true
	game.current_energy = stats.get_final_max_energy()
	game.current_streak = 5
	game._refresh_streak_multiplier()
	game._candies_hit_this_day = 0
	game.free_candies_used = 0
	stats.card_first_candy_free = 0
	stats.card_candy_break_chance = 0.0
	stats.card_crit_chance = 0.0
	stats.invalidate_stat_cache()

func _block(position: Vector2, hp: float) -> Node2D:
	main.block_spawner._launch_block()
	var block: Node2D = main.block_spawner.active_blocks.back()
	block.ballistic.stop()
	block.global_position = position
	block.current_hp = hp
	block.max_hp = maxf(block.max_hp, hp)
	return block

func _candy(position: Vector2) -> Obstacle:
	main.block_spawner._launch_obstacle()
	var candy: Obstacle = main.block_spawner.active_obstacles.back()
	candy.ballistic.stop()
	candy.global_position = position
	return candy

func _sound_reset() -> void:
	var sound: Node = root.get_node("SoundManager")
	sound._last_play_ms.clear()
	sound._last_fanfare_ms = -100000

func _played(event: String) -> bool:
	return root.get_node("SoundManager")._last_play_ms.has(event)

func _swipe(from: Vector2, to: Vector2) -> void:
	main.swipe_controller._start_drag(from)
	main.swipe_controller._process_drag(to)
	main.swipe_controller._end_drag()

func _run() -> void:
	game = root.get_node("GameManager")
	stats = root.get_node("StatsManager")
	root.get_node("SaveManager").reset_save()
	main = load("res://src/app/main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)
	main.main_menu._on_play_pressed()
	if main.how_to_play_modal.visible:
		main.how_to_play_modal.action_button.pressed.emit()
	main.block_spawner.disable_spawning()
	game.streak_broken.connect(func(): breaks.append(1))
	await _frames(3)

	# 1) Un golpe que rompe un cubo conserva y aumenta la racha.
	_clear()
	_block(Vector2(360, 700), 0.1)
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak >= 6 and breaks.is_empty(), "Romper un cubo conserva la racha y la aumenta (algunas recetas suman más de 1)")

	# 2) Un crítico que rompe el cubo conserva la racha.
	_clear()
	stats.card_crit_chance = 1.0
	stats.invalidate_stat_cache()
	_block(Vector2(360, 700), 0.1)
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak >= 6 and breaks.is_empty(), "Un crítico que rompe conserva la racha")

	# 3) Un golpe que no rompe el cubo no toca la racha.
	_clear()
	var tough: Node2D = _block(Vector2(360, 700), 1.0e9)
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak == 5 and breaks.is_empty() and tough.current_hp > 0.0, "Un golpe que no rompe no cambia la racha")

	# 4) Un terrón con daño rompe la racha una sola vez y quita resistencia; una única respuesta sonora.
	_clear()
	_sound_reset()
	var energy_before: float = game.current_energy
	_candy(Vector2(360, 700))
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak == 0 and breaks.size() == 1 and game.current_energy < energy_before, "El terrón con daño rompe la racha y resta resistencia")
	_check(_played("streak_break") and not _played("hard_candy_hit"), "Racha perdida: suena streak_break y no además el golpe del terrón")

	# 5) Sin racha activa no hay aviso de pérdida de racha.
	_clear()
	game.current_streak = 0
	breaks.clear()
	_sound_reset()
	_candy(Vector2(360, 700))
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(breaks.is_empty() and not _played("streak_break") and _played("hard_candy_hit"), "Sin racha no se anuncia pérdida y suena solo el golpe del terrón")

	# 6) Terrón bloqueado por un comodín: no hay daño ni pérdida de racha.
	_clear()
	breaks.clear()
	stats.card_first_candy_free = 1
	stats.invalidate_stat_cache()
	energy_before = game.current_energy
	_candy(Vector2(360, 700))
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak == 5 and breaks.is_empty() and is_equal_approx(game.current_energy, energy_before), "El terrón bloqueado no quita resistencia ni racha")

	# 7) Terrón roto por un comodín: sin penalización.
	_clear()
	breaks.clear()
	stats.card_candy_break_chance = 1.0
	stats.invalidate_stat_cache()
	energy_before = game.current_energy
	# La probabilidad de romper está limitada al 90 %: se fija la semilla de azar para que el
	# resultado no dependa de un 10 % de fallo (antes la prueba era intermitente).
	seed(4)
	_candy(Vector2(360, 700))
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak == 5 and breaks.is_empty() and is_equal_approx(game.current_energy, energy_before), "El terrón roto no penaliza ni rompe la racha")

	# 8) Golpe que rompe un cubo + terrón lejano en el mismo trazo: solo cuenta el que se toca.
	_clear()
	breaks.clear()
	_block(Vector2(300, 700), 0.1)
	_candy(Vector2(360, 1000))
	_swipe(Vector2(200, 700), Vector2(520, 700))
	_check(game.current_streak >= 6 and breaks.is_empty(), "Un terrón fuera del trazo no afecta a la racha")

	# 9) Un cubo que sale de pantalla sin romperse no rompe la racha.
	_clear()
	breaks.clear()
	var escaping: Node2D = _block(Vector2(360, 700), 5.0)
	escaping._on_projectile_escaped()
	_check(game.current_streak == 5 and breaks.is_empty(), "Un cubo que escapa no rompe la racha")

	print("Reglas de la racha: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
