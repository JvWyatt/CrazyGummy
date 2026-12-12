extends SceneTree
## Reproduce una sesión de audio representativa con el SoundManager real y deja un
## registro de cuándo suena cada evento. Se graba con el motor:
##   godot --path . --write-movie /tmp/mix.avi --fixed-fps 60 --script tools/validation/record_audio_session.gd
## y luego tools/validation/analyze_audio_session.py mide nivel de cada evento frente a la
## música y el ambiente. No forma parte de las pruebas automáticas.

const FPS: float = 60.0
var _log: PackedStringArray = []
var _sound: Node

func _initialize() -> void:
	_run.call_deferred()

func _now() -> float:
	return float(Engine.get_process_frames()) / FPS

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _play(id: String, gap: float = 0.0) -> void:
	_log.append("%.3f %s" % [_now(), id])
	_sound.play_event(id)
	if gap > 0.0:
		await _wait(gap)

func _run() -> void:
	_sound = root.get_node("SoundManager")
	var game: Node = root.get_node("GameManager")
	game.is_round_active = true
	# Menú: solo música y ambiente (nivel de referencia).
	_log.append("%.3f bed_menu" % _now())
	_sound.play_menu_music()
	await _wait(5.0)
	for id in ["button_press", "button_press", "tab_change", "modal_open", "button_back", "modal_close", "purchase", "unlock"]:
		await _play(id, 0.9)
	await _wait(1.0)
	# Partida: lecho de música + ambiente.
	_log.append("%.3f bed_game" % _now())
	_sound.play_game_music()
	await _wait(6.0)
	# Calibración: cada evento frecuente suelto y varias veces, para medir el rango entre variantes.
	_log.append("%.3f calib" % _now())
	for id in ["block_launch", "stroke", "gummy_hit", "gummy_break", "coin_reward", "critical_hit", "hard_candy_hit",
			"hard_candy_break", "block_miss", "chain_pop", "button_press"]:
		for i in 4:
			await _play(id, 1.1)
	_log.append("%.3f calib_end" % _now())
	# Ráfaga de golpes y cubos como en una partida normal.
	for i in 8:
		await _play("block_launch", 0.18)
		await _play("stroke", 0.12)
		await _play("gummy_hit", 0.15)
		await _play("gummy_break", 0.35)
		await _play("coin_reward", 0.55)
	await _play("critical_hit", 0.9)
	await _play("hard_candy_hit", 0.9)
	await _play("hard_candy_break", 1.0)
	await _play("block_miss", 0.8)
	await _play("block_miss", 0.8)
	await _play("chain_pop", 0.8)
	await _play("tool_equip", 0.9)
	await _play("gold_spawn", 1.8)
	await _play("combo", 1.2)
	await _play("streak_milestone", 1.5)
	await _play("streak_break", 1.2)
	for id in ["warning", "low_energy", "countdown_tick", "day_start", "obstacle_launch", "offer_reserve", "special_order", "trail_select",
			"card_flip", "card_select", "card_deal", "reroll", "family_complete", "pause_in", "resume_out", "action_success", "prestige_earned"]:
		await _play(id, 1.6)
	await _wait(1.0)
	# Recompensas especiales, una detrás de otra con pausa para distinguirlas.
	await _play("jackpot", 4.0)
	await _play("jackpot_grand", 7.0)
	await _play("bonus_start", 2.0)
	await _play("day_complete", 3.0)
	await _play("achievement", 2.5)
	await _play("prestige_purchase", 3.0)
	await _play("run_success", 5.0)
	await _play("run_failure", 3.5)
	_log.append("%.3f end" % _now())
	var file := FileAccess.open("/tmp/cg-a/session_log.txt", FileAccess.WRITE)
	file.store_string("\n".join(_log))
	file.close()
	quit()
