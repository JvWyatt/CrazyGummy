extends Control
# ============================================================================
# HUD: la interfaz que se ve MIENTRAS juegas (barra de dinero/meta del día
# superior, barrita de racha a la derecha bajo el dinero, anillo circular de
# racha, panel de cubos/s y multiplicador y botones de
# Datos/Pausa). Solo muestra datos que vienen de GameManager/StatsManager; no
# decide reglas.
#
# El botón de pausa abre el PausePanel: pausa la ronda (pause_turn), permite
# ajustar el volumen (SettingsSection), continuar jugando o salir del negocio
# (con ConfirmDialog estilizado antes de renunciar).
#
# Layout superior: objetivo, recursos y telemetría se ordenan con Containers.
# SafeAreaLayout en Main adapta los márgenes al notch del móvil. AchToast NO
# vive aquí sino en ToastLayer, un CanvasLayer propio con layer = 10: así se
# dibuja por encima del HUD (aunque comparta su altura) y nunca queda tapado
# mientras dura el aviso.
# ============================================================================

signal open_stats_requested
signal quit_run_requested
signal bonus_celebration_requested
signal save_and_quit_requested

@onready var money_label: Label = $TopContainer/VBox/MoneyBar/MoneyLabel
@onready var money_bar: ProgressBar = $TopContainer/VBox/MoneyBar
@onready var day_label: Label = $TopContainer/VBox/TopHBox/DayLabel
@onready var status_info_label: Label = $TopContainer/VBox/TopHBox/StatusInfoLabel
@onready var stats_btn: Button = $TopContainer/VBox/TopHBox/StatsButton
@onready var pause_btn: Button = $TopContainer/VBox/TopHBox/PauseButton
@onready var modifier_label: Label = $TopContainer/VBox/ModifierLabel
@onready var pause_panel: Control = $PausePanel
@onready var pause_card: PanelContainer = $PausePanel/Card
@onready var pause_day_label: Label = $PausePanel/Card/PauseVBox/PauseDayLabel
@onready var continue_btn: Button = $PausePanel/Card/PauseVBox/ContinueButton
@onready var settings_btn: Button = $PausePanel/Card/PauseVBox/SettingsButton
@onready var pause_quit_btn: Button = $PausePanel/Card/PauseVBox/PauseQuitButton
@onready var save_and_quit_btn: Button = $PausePanel/Card/PauseVBox/SaveExitButton
@onready var pause_vbox: VBoxContainer = $PausePanel/Card/PauseVBox
@onready var settings_vbox: VBoxContainer = $PausePanel/Card/SettingsVBox
@onready var settings_section: SettingsSection = $PausePanel/Card/SettingsVBox/SettingsSection
@onready var settings_back_btn: Button = $PausePanel/Card/SettingsVBox/SettingsBackButton
@onready var pause_confirm_dialog: ConfirmDialog = $PauseConfirmDialog
@onready var streak_ring: StreakRing = $BottomContainer/CornersHBox/StreakPanel/StreakRing
@onready var time_bar: ProgressBar = $TopContainer/VBox/Resources/TimeBar
@onready var time_label: Label = $TopContainer/VBox/Resources/TimeBar/TimeLabel
@onready var energy_bar: ProgressBar = $TopContainer/VBox/Resources/EnergyBar
@onready var energy_label: Label = $TopContainer/VBox/Resources/EnergyBar/EnergyLabel
@onready var multiplier_value: Label = $BottomContainer/CornersHBox/StreakPanel/MultiplierValue
@onready var milestone_label: Label = $MilestoneLabel
@onready var ach_toast: PanelContainer = $ToastLayer/AchToast
@onready var ach_icon: Label = $ToastLayer/AchToast/HBox/AchIcon
@onready var ach_title: Label = $ToastLayer/AchToast/HBox/VBox/AchTitle
@onready var ach_desc: Label = $ToastLayer/AchToast/HBox/VBox/AchDesc
@onready var tool_icon: TextureRect = $BottomContainer/CornersHBox/ToolPanel/Badge/ToolIcon
@onready var tool_power_label: Label = $BottomContainer/CornersHBox/ToolPanel/ToolPowerLabel

# Pool de frases que se muestran en el centro al alcanzar un hito de racha.
const STREAK_PHRASES: Array[String] = [
	"¡DULCE RACHA!",
	"¡BUEN IMPACTO!",
	"¡GOMITAS A LO GRANDE!",
	"¿TÚ DUERMES?",
	"¡DEJA ALGO PARA MAÑANA!",
	"¡LOCURA GELATINOSA!",
]
var _milestone_tween: Tween
# Último multiplicador de racha mostrado, para saber si acaba de activarse o de
# subir (streak_changed llega en cada gomita producida con el valor actual).
var _last_streak_multiplier: float = 1.0

func _ready() -> void:
	var icons := preload("res://src/ui/theme/gummy_icons.gd")
	stats_btn.icon = icons.texture("stats")
	stats_btn.expand_icon = true
	stats_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_btn.icon = icons.texture("pause")
	pause_btn.expand_icon = true
	settings_btn.text = "AJUSTES"
	continue_btn.text = "CONTINUAR"
	save_and_quit_btn.text = "GUARDAR Y SALIR"
	pause_quit_btn.text = "SALIR DEL NEGOCIO"
	_resource_icon(money_bar, money_label, icons.texture("money"))
	_resource_icon(time_bar, time_label, icons.texture("time"))
	_resource_icon(energy_bar, energy_label, icons.texture("energy"))
	# La racha lleva una llama en lugar de la palabra "racha".
	var streak_caption := get_node_or_null("BottomContainer/CornersHBox/StreakPanel/StreakRing/Center/CaptionLabel") as Label
	if streak_caption != null:
		icons.replace_label(streak_caption, "streak_flame")
		streak_caption.custom_minimum_size = Vector2(34, 34)
	GameManager.money_changed.connect(_on_money_changed)
	GameManager.order_progress_changed.connect(_on_order_progress_changed)
	GameManager.order_goal_reached.connect(_on_order_goal_reached)
	GameManager.energy_changed.connect(_on_energy_changed)
	GameManager.round_time_changed.connect(_on_round_time_changed)
	GameManager.run_tool_equipped.connect(func(_t): _update_tool_display())
	StatsManager.stats_updated.connect(_on_stats_updated)
	GameManager.streak_changed.connect(_on_streak_changed)
	GameManager.streak_milestone.connect(_on_streak_milestone)
	GameManager.streak_broken.connect(_flash_streak_break)
	GameManager.day_started.connect(_update_day_rule)
	StatsManager.stats_updated.connect(func(): _update_day_rule(GameManager.current_order))
	AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	# Las acciones secundarias conservan el tema; Continuar es la acción principal.
	UiTheme.apply_button_style(continue_btn, "primary")
	UiTheme.apply_button_style(pause_quit_btn, "danger")
	UiTheme.add_hover_scale(save_and_quit_btn, 0.0)

	stats_btn.pressed.connect(_on_stats_button_pressed)
	pause_btn.pressed.connect(_on_pause_button_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	settings_btn.pressed.connect(_on_settings_button_pressed)
	settings_back_btn.pressed.connect(_on_settings_back_pressed)
	pause_quit_btn.pressed.connect(_on_pause_quit_pressed)
	save_and_quit_btn.pressed.connect(_on_save_and_quit_pressed)
	pause_confirm_dialog.confirmed.connect(_on_quit_confirmed)
	_update_tool_display()
	_last_streak_multiplier = GameManager.get_streak_multiplier()
	_set_multiplier_display(_last_streak_multiplier)
	_on_streak_changed(GameManager.current_streak, _last_streak_multiplier)
	# Estado inicial de las barras de tiempo y estamina (por si el HUD ya
	# existia cuando arranco la ronda y no llegaron las senales).
	_on_energy_changed(GameManager.current_energy, StatsManager.get_final_max_energy())
	_on_round_time_changed(GameManager.round_time_left)

func _resource_icon(bar: ProgressBar, label: Label, texture: Texture2D) -> void:
	# Arte separado del texto: tamaño estable, sin depender del glifo de emoji.
	var icon := TextureRect.new()
	icon.name = "ResourceIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	bar.add_child(icon)
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = 12
	icon.offset_right = 38
	icon.offset_top = -13
	icon.offset_bottom = 13
	label.offset_left = 42
	label.offset_right = -12

# Recuerda la regla del pedido especial mientras se juega.
func _update_day_rule(day: int) -> void:
	var modifier: Dictionary = GameManager.get_modifier_for(day)
	modifier_label.visible = not modifier.is_empty()
	if not modifier.is_empty():
		modifier_label.text = str(modifier["name"]).to_upper() + " · " + str(modifier["rule"])
		modifier_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _on_stats_updated() -> void:
	_update_tool_display()
	_update_hits_label()
	_on_streak_changed(GameManager.current_streak, GameManager.get_streak_multiplier())

func _update_tool_display() -> void:
	if not tool_icon or not tool_power_label:
		return
	var tool: ToolData = StatsManager.get_equipped_tool_data()
	tool_icon.texture = preload("res://src/ui/theme/collection_art.gd").texture_for(tool.id)
	var power: float = StatsManager.get_final_damage()
	var crit_mult: float = StatsManager.get_final_critical_multiplier()
	tool_power_label.text = "%s | ×%s" % [UiTheme.format_compact(power), UiTheme.format_compact(crit_mult)]

var _last_money: float = -1.0
var _order_target: float = 0.0

func _on_money_changed(amount: float) -> void:
	_update_money_display(amount)
	if amount > _last_money and _last_money >= 0.0:
		UiTheme.pulse_label(money_label)
	_last_money = amount

# La barra y su rótulo cuentan lo generado HOY; el saldo gastable va arriba.
# En fase de BONUS (cuota ya cumplida) el rótulo deja de mostrar el progreso hacia
# el objetivo y pasa a mostrar la ganancia extra del día, que es lo único que
# sigue aumentando al seguir produciendo gomitas.
func _update_money_display(amount: float) -> void:
	status_info_label.text = "$" + UiTheme.format_money(amount)
	if _is_bonus_phase():
		money_label.theme_type_variation = &"BonusValue"
		money_label.text = "BONUS  +$" + UiTheme.format_money(GameManager.get_order_bonus())
		money_label.modulate = Color.WHITE
	else:
		money_label.theme_type_variation = &"BarValue"
		# El día 1 no tiene cuota: decirlo en vez de mostrar "$0 / $0".
		money_label.text = "Día sin cuota" if _order_target <= 0.0 else "Meta  $" + UiTheme.format_money(GameManager.order_progress) + " / $" + UiTheme.format_money(_order_target)
		money_label.modulate = Color.WHITE

# ¿Se ha cumplido ya la cuota del día? A partir de ese momento todo el dinero que
# se genere es ganancia extra y la interfaz lo dice (barra dorada + rótulo BONUS).
func _is_bonus_phase() -> bool:
	return GameManager.daily_goal_reached

func _on_order_progress_changed(progress: float, target: float) -> void:
	_order_target = target
	var bonus_phase: bool = _is_bonus_phase()
	day_label.text = ("DÍA " + str(GameManager.current_order) + " · BONUS") if bonus_phase else ("DÍA " + str(GameManager.current_order))
	day_label.modulate = UiTheme.COLOR_ACCENT if bonus_phase else Color.WHITE
	money_bar.theme_type_variation = &"BonusBar" if bonus_phase else &"MoneyBar"
	money_bar.tooltip_text = "Generado $" + UiTheme.format_money(progress) + " · Meta $" + UiTheme.format_money(target)
	money_bar.max_value = target
	# La barra no crece con el bonus: se queda llena y en dorado, para que se lea
	# "objetivo cumplido" y no "todavía no llego".
	money_bar.value = target if bonus_phase else minf(progress, target)
	money_bar.modulate = Color.WHITE
	_update_money_display(GameManager.run_money)

# Alcanzar la meta al producir una gomita activa lluvia dorada hasta terminar
# la ronda + aviso en el centro. La interfaz se queda en modo BONUS.
func _on_order_goal_reached(_bonus: float) -> void:
	bonus_celebration_requested.emit()
	_show_bonus_banner()
	_on_order_progress_changed(GameManager.order_progress, GameManager.order_target)

func _show_bonus_banner() -> void:
	milestone_label.text = "¡META CUMPLIDA!"
	milestone_label.modulate = UiTheme.COLOR_ACCENT
	milestone_label.scale = Vector2(0.85, 0.85)
	if _milestone_tween and _milestone_tween.is_valid():
		_milestone_tween.kill()
	_milestone_tween = create_tween()
	_milestone_tween.set_parallel(true)
	_milestone_tween.tween_property(milestone_label, "scale", Vector2(1.1, 1.1), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_milestone_tween.tween_property(milestone_label, "scale", Vector2(1.0, 1.0), 0.3).set_delay(0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_milestone_tween.tween_property(milestone_label, "modulate:a", 0.0, 0.45).set_delay(1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

# La resistencia se lee mejor como "golpes que quedan".
func _update_hits_label() -> void:
	var cost: float = maxf(StatsManager.get_final_energy_cost(), 0.01)
	var hits: int = int(floor(GameManager.current_energy / cost + 0.001))
	energy_label.text = UiTheme.format_count(hits) + (" golpe" if hits == 1 else " golpes")

func _on_energy_changed(current_e: float, max_e: float) -> void:
	# La estamina es estado de partida: barra propia en el panel superior.
	energy_bar.max_value = max_e
	energy_bar.value = clampf(current_e, 0.0, max_e)
	_update_hits_label()
	var low: bool = current_e <= max_e * 0.2
	energy_label.modulate = Color(1, 0.55, 0.55) if low else Color.WHITE
	if low and not _last_energy_low and GameManager.is_round_active:
		SoundManager.play_event("low_energy")
		UiTheme.pulse_label(energy_bar, 1.08)
	_last_energy_low = low

# La señal round_time_changed llega cada frame; los rótulos solo cambian una vez
# por décima de segundo, así que se guardan para evitar escrituras redundantes.
var _last_time_text: String = ""
var _last_time_urgent: bool = false
var _last_energy_low: bool = false

func _on_round_time_changed(time_left: float) -> void:
	# El tiempo restante se vacia: la barra muestra lo que queda de la ronda.
	var secs: int = ceili(maxf(0.0, time_left))
	var total: float = GameManager.get_round_time()
	time_bar.max_value = total
	time_bar.value = clampf(time_left, 0.0, total)
	var text: String = str(secs) + " s"
	if text != _last_time_text:
		_last_time_text = text
		time_label.text = text
	var urgent: bool = secs <= 10
	if urgent != _last_time_urgent:
		if urgent and GameManager.is_round_active:
			SoundManager.play_event("time_warning")
		_last_time_urgent = urgent
		time_label.modulate = Color(1, 0.55, 0.55) if urgent else Color.WHITE

func _on_stats_button_pressed() -> void:
	SoundManager.play_click()
	emit_signal("open_stats_requested")

# --- Racha de gomitas -------------------------------------------------------

# Hitos ordenados ascendentemente para calcular progreso entre hitos. A partir
# de 1000 la progresión es por bandas de 1000 gomitas (2000, 3000...), sin más.
const STREAK_ORDER: Array[int] = [10, 50, 100, 250, 500, 1000]
@onready var multiplier_fly_label: Label = $MultiplierFlyLabel
var _multiplier_fly_tween: Tween

func _on_streak_changed(streak: int, multiplier: float) -> void:
	# La señal de reinicio envía x1; el valor real también incluye comodines.
	if streak == 0:
		multiplier = GameManager.get_streak_multiplier()
	# El aro del anillo ES el progreso hacia el siguiente nivel, asi que no hace
	# falta ningun texto del tipo "llega a X": el hueco del aro ya lo dice.
	var info: Dictionary = _streak_progress(streak)
	var span: int = maxi(int(info["range"]), 1)
	streak_ring.set_streak(float(info["progress"]) / float(span), streak)
	# El multiplicador solo se avisa cuando SUBE (se activa o aumenta); entre hito
	# y hito el anillo se queda mostrando el contador de racha, sin texto extra.
	if multiplier > _last_streak_multiplier:
		_animate_multiplier_fly(multiplier)
	elif multiplier < _last_streak_multiplier or streak == 0:
		_cancel_multiplier_fly()
		_set_multiplier_display(GameManager.get_streak_multiplier())
	_last_streak_multiplier = multiplier

func _set_multiplier_display(multiplier: float) -> void:
	multiplier_value.text = "x" + UiTheme.format_stat(multiplier)

func _cancel_multiplier_fly() -> void:
	if _multiplier_fly_tween and _multiplier_fly_tween.is_valid():
		_multiplier_fly_tween.kill()
	multiplier_fly_label.visible = false
	streak_ring.value_label.visible = true

func _animate_multiplier_fly(multiplier: float) -> void:
	_cancel_multiplier_fly()
	multiplier_fly_label.text = "x" + UiTheme.format_stat(multiplier)
	multiplier_fly_label.visible = true
	multiplier_fly_label.modulate = Color.WHITE
	# El recorrido queda en la franja superior, lejos de las frases del centro.
	var start_pos: Vector2 = streak_ring.global_position + streak_ring.size * 0.5 - multiplier_fly_label.size * 0.5
	var end_pos: Vector2 = multiplier_value.global_position + multiplier_value.size * 0.5 - multiplier_fly_label.size * 0.5
	multiplier_fly_label.global_position = start_pos
	multiplier_fly_label.scale = Vector2(0.5, 0.5)
	multiplier_fly_label.pivot_offset = multiplier_fly_label.size * 0.5
	streak_ring.value_label.visible = false

	_multiplier_fly_tween = create_tween()
	_multiplier_fly_tween.tween_property(multiplier_fly_label, "scale", Vector2(1.2, 1.2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_multiplier_fly_tween.tween_property(multiplier_fly_label, "scale", Vector2.ONE, 0.15)
	_multiplier_fly_tween.tween_interval(0.2)
	_multiplier_fly_tween.tween_callback(func(): streak_ring.value_label.visible = true)
	_multiplier_fly_tween.set_parallel(true)
	_multiplier_fly_tween.tween_property(multiplier_fly_label, "global_position", end_pos, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_multiplier_fly_tween.tween_property(multiplier_fly_label, "scale", Vector2(0.35, 0.35), 0.4)
	_multiplier_fly_tween.tween_property(multiplier_fly_label, "modulate:a", 0.0, 0.1).set_delay(0.3)
	_multiplier_fly_tween.chain().tween_callback(func():
		multiplier_fly_label.visible = false
		_set_multiplier_display(multiplier)
	)

# Destello rojo al romperse la racha (al tocar una caramelo endurecido u obstáculo).
func _flash_streak_break() -> void:
	streak_ring.flash_break()

# Calcula el progreso de la barra de racha entre el hito anterior y el siguiente.
# Devuelve {range: intervalo, progress: avance dentro del intervalo, next: hito}.
func _streak_progress(streak: int) -> Dictionary:
	var last: int = STREAK_ORDER[STREAK_ORDER.size() - 1]
	if streak >= last:
		# Por encima de 1000 se muestran bandas de 1000 gomitas, siempre abiertas:
		# next = siguiente millar, dentro de una ventana de 1000 gomitas.
		var band: int = int((streak - last) / 1000)
		var window_start: int = last + band * 1000
		var next: int = window_start + 1000
		return {"range": 1000, "progress": streak - window_start, "next": next}
	var prev: int = 0
	var next: int = STREAK_ORDER[0]
	for m in STREAK_ORDER:
		if streak < m:
			next = m
			break
		prev = m
	var range: int = next - prev
	var progress: int = streak - prev
	return {"range": range, "progress": progress, "next": next}

func _on_streak_milestone(_milestone: int) -> void:
	if STREAK_PHRASES.is_empty():
		return
	var phrase: String = STREAK_PHRASES[randi() % STREAK_PHRASES.size()]
	milestone_label.text = phrase
	milestone_label.modulate = Color(1, 1, 1, 1)
	milestone_label.scale = Vector2(0.8, 0.8)
	if _milestone_tween and _milestone_tween.is_valid():
		_milestone_tween.kill()
	_milestone_tween = create_tween()
	_milestone_tween.set_parallel(true)
	_milestone_tween.tween_property(milestone_label, "scale", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_milestone_tween.tween_property(milestone_label, "scale", Vector2(1.0, 1.0), 0.35).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_milestone_tween.tween_property(milestone_label, "modulate:a", 0.0, 0.5).set_delay(1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

# --- Notificación de logros -------------------------------------------------

var _ach_toast_tween: Tween
# Cola de logros pendientes de mostrar: si saltan varios a la vez (típico al
# completar un día), se muestran uno tras otro sin pisarse ni perderse.
var _ach_queue: Array[Dictionary] = []
var _ach_showing: bool = false

func _on_achievement_unlocked(_id: String, def: Dictionary) -> void:
	_ach_queue.append(def)
	if not _ach_showing:
		_show_next_achievement()

func _show_next_achievement() -> void:
	if _ach_queue.is_empty():
		_ach_showing = false
		return
	_ach_showing = true
	var def: Dictionary = _ach_queue.pop_front()
	var tier: int = clampi(int(def.get("tier", 1)), 1, 4)
	preload("res://src/ui/theme/gummy_icons.gd").replace_label(ach_icon, ["", "medal_bronze", "medal_silver", "medal_gold", "medal_platinum"][tier])
	ach_icon.custom_minimum_size = Vector2(72, 72)
	ach_title.text = "Logro · " + AchievementManager.TIER_NAMES[tier]
	ach_title.self_modulate = AchievementManager.TIER_COLORS[tier]
	ach_desc.text = "%s · +%d de reputación" % [str(def.get("name", "¡Logro conseguido!")), int(def.get("reward", 0))]
	if _ach_queue.size() > 0:
		var reward: int = 0
		for pending: Dictionary in _ach_queue:
			reward += int(pending.get("reward", 0))
		ach_desc.text += "\ny %d más (+%d de reputación)" % [_ach_queue.size(), reward]
		_ach_queue.clear()
	# Entrada y salida discretas sin procesar la partida (fade + escala suave,
	# sin mover la posición para no chocar con los anchors del panel).
	if _ach_toast_tween and _ach_toast_tween.is_valid():
		_ach_toast_tween.kill()
	ach_toast.visible = true
	ach_toast.modulate = Color(1, 1, 1, 0)
	ach_toast.scale = Vector2(0.9, 0.9)
	ach_toast.pivot_offset = ach_toast.size * 0.5
	_ach_toast_tween = create_tween()
	_ach_toast_tween.set_parallel(true)
	_ach_toast_tween.tween_property(ach_toast, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ach_toast_tween.tween_property(ach_toast, "scale", Vector2.ONE * 1.04, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ach_toast_tween.chain().tween_property(ach_toast, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ach_toast_tween.chain().tween_interval(2.4)
	_ach_toast_tween.chain().tween_property(ach_toast, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ach_toast_tween.chain().tween_callback(func():
		ach_toast.visible = false
		_show_next_achievement()
	)
	SoundManager.play_achievement()

# --- Pausa --------------------------------------------------------------

func _on_pause_button_pressed() -> void:
	SoundManager.play_click()
	open_pause()

## También lo usan el botón Atrás y el paso a segundo plano.
func open_pause() -> void:
	GameManager.pause_turn()
	pause_day_label.text = "Día " + str(GameManager.current_order)
	pause_vbox.visible = true
	settings_vbox.visible = false
	pause_panel.visible = true
	UiTheme.pop_in(pause_card)

func _on_continue_pressed() -> void:
	SoundManager.play_click()
	pause_panel.visible = false
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.resume_turn()

func _on_settings_button_pressed() -> void:
	SoundManager.play_click()
	settings_section.sync()
	pause_vbox.visible = false
	settings_vbox.visible = true

func _on_settings_back_pressed() -> void:
	SoundManager.play_click()
	settings_vbox.visible = false
	pause_vbox.visible = true

func _on_pause_quit_pressed() -> void:
	SoundManager.play_click()
	var successful := GameManager.has_won_run()
	pause_confirm_dialog.open(
		"FINALIZAR NEGOCIO" if successful else "RENUNCIAR AL NEGOCIO",
		"¿Quieres finalizar este negocio exitoso?\nSe registrarán los días completados y tus estadísticas." if successful else "¿Seguro que quieres renunciar a este negocio?\nSe registrarán los días completados, pero no el día actual.",
		"FINALIZAR" if successful else "RENUNCIAR",
		"CONTINUAR JUGANDO"
	)

func _on_quit_confirmed() -> void:
	pause_panel.visible = false
	emit_signal("quit_run_requested")

# "Guardar y salir": persiste la run en curso y vuelve al menú sin terminarla.
# Main.gd guarda la instantánea y abandona con GameManager.abandon_run_to_menu().
func _on_save_and_quit_pressed() -> void:
	SoundManager.play_click()
	pause_panel.visible = false
	emit_signal("save_and_quit_requested")
