class_name GameFeel
extends CanvasLayer
## Capa de respuesta sensorial del gameplay: sacudida, micro-pausa, destellos,
## vibración, combos, presentación del día y cuenta atrás. Solo escucha señales:
## nunca decide daño, recompensas, tiempo ni colisiones.

const VIGNETTE_SHADER: Shader = preload("res://assets/materials/ui/vignette.gdshader")
const MAX_OFFSET := Vector2(16.0, 12.0)
const TRAUMA_DECAY: float = 1.9
const COUNTDOWN_FROM: int = 5
# Con mucha probabilidad de Jackpot no se debe congelar ni destellar sin parar
# (máximo tres destellos grandes por segundo, WCAG 2.3.1).
const JACKPOT_COOLDOWN_MS: int = 600
const COMBO_NAMES: Dictionary = {2: "¡DOBLE!", 3: "¡TRIPLE!", 4: "¡CUÁDRUPLE!"}

var _camera: Camera3D
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _hit_stop_id: int = 0
var _flash_color := Color.TRANSPARENT
var _flash: float = 0.0
var _danger: float = 0.0
var _danger_time: float = 0.0
var _last_countdown: int = 0
var _next_jackpot_ms: int = 0
var _vignette: ColorRect
var _banner: VBoxContainer
var _banner_title: Label
var _banner_subtitle: Label
var _countdown: Label
var _combo: Label
var _banner_tween: Tween
var _countdown_tween: Tween
var _combo_tween: Tween

func _ready() -> void:
	layer = 5
	_vignette = ColorRect.new()
	_vignette.name = "Vignette"
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = VIGNETTE_SHADER
	_vignette.material = vignette_material
	_vignette.visible = false
	add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_banner = VBoxContainer.new()
	_banner.name = "DayBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner.anchor_top = 0.38
	_banner.anchor_bottom = 0.58
	_banner_title = _make_label(_banner, &"Wordmark")
	_banner_subtitle = _make_label(_banner, &"Banner")
	_banner_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_countdown = _make_label(self, &"BigNumber")
	_countdown.name = "Countdown"
	_place_band(_countdown, 380.0, 530.0)
	_combo = _make_label(self, &"Banner")
	_combo.name = "Combo"
	_place_band(_combo, 340.0, 400.0)

	GameManager.day_started.connect(_on_day_started)
	GameManager.round_time_changed.connect(_on_round_time_changed)
	GameManager.gummy_produced_event.connect(_on_gummy_produced)
	GameManager.streak_broken.connect(_on_streak_broken)
	GameManager.order_completed.connect(_on_order_completed)
	GameManager.run_ended.connect(_on_run_ended)

func setup(swipe_controller: SwipeController, camera: Camera3D) -> void:
	_camera = camera
	swipe_controller.block_struck.connect(_on_block_struck)
	swipe_controller.candy_struck.connect(_on_candy_struck)
	swipe_controller.stroke_combo.connect(_on_stroke_combo)

func _make_label(parent: Node, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

# Franjas a distancia fija del borde superior: el HUD mide lo mismo en todas las
# proporciones, así los rótulos nunca lo pisan.
func _place_band(label: Label, top: float, bottom: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = bottom
	label.modulate.a = 0.0

# --- API ---------------------------------------------------------------------

func add_trauma(amount: float) -> void:
	if SettingsManager.is_screen_shake_enabled():
		_trauma = clampf(_trauma + amount, 0.0, 1.0)

func flash(color: Color, strength: float) -> void:
	if not SettingsManager.is_flash_enabled():
		return
	_flash_color = color
	_flash = maxf(_flash, clampf(strength, 0.0, 1.0))

## Micro-pausa en tiempo real. Solo la llamada más reciente restaura el tiempo.
func hit_stop(duration: float) -> void:
	_hit_stop_id += 1
	var id := _hit_stop_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	if id == _hit_stop_id:
		Engine.time_scale = 1.0

## Deja la capa en reposo (fin de ronda, pausa larga o salida al menú).
func reset() -> void:
	_hit_stop_id += 1
	Engine.time_scale = 1.0
	_trauma = 0.0
	_flash = 0.0
	_danger = 0.0
	_last_countdown = 0
	for tween: Tween in [_banner_tween, _countdown_tween, _combo_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_banner.modulate.a = 0.0
	_countdown.modulate.a = 0.0
	_combo.modulate.a = 0.0
	_vignette.visible = false
	_apply_shake(Vector2.ZERO)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# --- Reacciones --------------------------------------------------------------

func _on_block_struck(block: GummyBlock, _damage: float, is_critical: bool) -> void:
	var destroyed: bool = block.is_dying
	add_trauma(0.34 if is_critical else (0.2 if destroyed else 0.08))
	if is_critical:
		SettingsManager.vibrate(25)
		if destroyed:
			hit_stop(0.05)

func _on_candy_struck(_position: Vector2, outcome: String) -> void:
	match outcome:
		"penalty":
			add_trauma(0.7)
			flash(Color(1.0, 0.12, 0.25), 0.9)
			SettingsManager.vibrate(90)
		"broken":
			add_trauma(0.45)
			SettingsManager.vibrate(40)
		_:
			add_trauma(0.3)
			flash(Color(0.25, 0.8, 1.0), 0.45)

func _on_streak_broken() -> void:
	flash(Color(1.0, 0.2, 0.3), 0.6)

func _on_order_completed(_day: int) -> void:
	reset()

func _on_run_ended(_summary: Dictionary) -> void:
	reset()

func _on_gummy_produced(_recipe: RecipeData, _reward: float, is_jackpot: bool) -> void:
	if is_jackpot and Time.get_ticks_msec() >= _next_jackpot_ms:
		_next_jackpot_ms = Time.get_ticks_msec() + JACKPOT_COOLDOWN_MS
		add_trauma(0.55)
		flash(Color(1.0, 0.8, 0.2), 0.75)
		SettingsManager.vibrate(60)
		hit_stop(0.09)

func _on_stroke_combo(count: int, _position: Vector2) -> void:
	_combo.text = COMBO_NAMES.get(count, "¡COMBO x%d!" % count)
	_combo.modulate = Color(1.0, 0.86, 0.35)
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	_combo.pivot_offset = _combo.size * 0.5
	_combo.scale = Vector2.ONE * 1.35
	_combo.rotation = deg_to_rad(-4.0 if count % 2 == 0 else 4.0)
	_combo_tween = create_tween().set_ignore_time_scale(true)
	_combo_tween.tween_property(_combo, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_combo_tween.tween_interval(0.45)
	_combo_tween.tween_property(_combo, "modulate:a", 0.0, 0.25)
	SoundManager.play_event("combo", minf(1.0 + (count - 2) * 0.09, 1.7))

func _on_day_started(day: int) -> void:
	reset()
	_banner_title.text = "DÍA %d" % day
	var target: float = GameManager.order_target
	var modifier: Dictionary = GameManager.get_modifier_for(day)
	_banner_subtitle.text = "¡Rompe y gana!" if target <= 0.0 else "Meta $" + UiTheme.format_money(target)
	if not modifier.is_empty():
		_banner_title.text = "PEDIDO ESPECIAL"
		_banner_subtitle.text = str(modifier["name"]) + "\nMeta $" + UiTheme.format_money(target)
	_banner_subtitle.modulate = Color(1.0, 0.86, 0.35)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2.ONE * 0.6
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.parallel().tween_property(_banner, "modulate:a", 1.0, 0.12)
	_banner_tween.tween_interval(0.85)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.3)
	SoundManager.play_event("day_start" if modifier.is_empty() else "special_order")

func _on_round_time_changed(time_left: float) -> void:
	var seconds: int = ceili(time_left)
	if not GameManager.is_round_active or seconds > COUNTDOWN_FROM or seconds <= 0 or seconds == _last_countdown:
		return
	_last_countdown = seconds
	var pending: bool = not GameManager.daily_goal_reached
	_countdown.text = str(seconds)
	_countdown.modulate = Color(1.0, 0.45, 0.5, 0.9) if pending else Color(1.0, 0.86, 0.35, 0.75)
	_countdown.pivot_offset = _countdown.size * 0.5
	_countdown.scale = Vector2.ONE * 1.3
	if _countdown_tween != null and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_tween = create_tween()
	_countdown_tween.tween_property(_countdown, "scale", Vector2.ONE * 0.8, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_countdown_tween.parallel().tween_property(_countdown, "modulate:a", 0.0, 0.8).set_delay(0.1)
	SoundManager.play_event("countdown_tick", 1.0 + (COUNTDOWN_FROM - seconds) * 0.06)

# --- Animación ---------------------------------------------------------------

func _process(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.01)
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * real_delta)
		_shake_time += real_delta * 34.0
		var power: float = _trauma * _trauma
		_apply_shake(Vector2(sin(_shake_time * 1.7), sin(_shake_time * 2.3 + 1.1)) * MAX_OFFSET * power)
	_flash = maxf(0.0, _flash - real_delta * 2.4)
	# Peligro: pulso rojo en los bordes cuando la meta sigue pendiente y quedan
	# pocos segundos o poca resistencia.
	var in_danger: bool = GameManager.is_round_active and not GameManager.daily_goal_reached and (
		GameManager.round_time_left <= 10.0
		or GameManager.current_energy <= StatsManager.get_final_max_energy() * 0.2)
	_danger = move_toward(_danger, 1.0 if in_danger and SettingsManager.is_flash_enabled() else 0.0, real_delta * 3.0)
	_danger_time += real_delta
	var pulse: float = _danger * (0.28 + 0.14 * sin(_danger_time * 6.0))
	var strength: float = maxf(_flash, pulse)
	_vignette.visible = strength > 0.01
	if _vignette.visible:
		var color: Color = _flash_color if _flash >= pulse else Color(1.0, 0.15, 0.3)
		color.a = strength
		(_vignette.material as ShaderMaterial).set_shader_parameter("tint", color)

# Desplaza solo la cámara de presentación: los hitboxes 2D no se mueven.
func _apply_shake(offset_px: Vector2) -> void:
	if is_instance_valid(_camera):
		_camera.h_offset = offset_px.x
		_camera.v_offset = offset_px.y
