extends Node
# ============================================================================
# Main: el "director de orquesta" de la escena principal (src/app/main.tscn).
# No contiene l\u00f3gica de balance ni reglas del juego: solo conecta las
# se\u00f1ales de GameManager y de cada pantalla/modal de la interfaz (ui/*.gd)
# para mostrar/ocultar lo correcto en cada momento (men\u00fa, juego, tiendas,
# resultados). Si buscas c\u00f3mo se pasa de una pantalla a otra, es aqu\u00ed.
# ============================================================================

const PROJECTILE3D_WORLD_SCENE: PackedScene = preload("res://src/game/visuals/projectile3_d_world.tscn")

# Respuesta sensorial del gameplay (sacudida, destellos, combos, avisos).
var game_feel: GameFeel
var _projectile_world: Node3D
var session_access: SessionAccess
var access_modal: Control
var _saving_access: bool = false

# Diagnóstico de cierres SOLO en móvil (no reproducibles en escritorio): cada
# cambio de pantalla y un latido periódico se vuelcan a user://crashlog.txt.
# Si la app muere, la última línea indica en qué pantalla/acción se quedó.
const CRASH_LOG_PATH: String = "user://crashlog.txt"
var _heartbeat_acc: float = 0.0
var _crash_log_enabled: bool = OS.has_feature("mobile") and OS.is_debug_build()

func _log(_tag: String, _detail: String = "") -> void:
	if not _crash_log_enabled:
		return
	var f := FileAccess.open(CRASH_LOG_PATH, FileAccess.WRITE)
	if f:
		f.store_line("[%.2f] %s %s" % [Time.get_ticks_msec() / 1000.0, _tag, _detail])

func _process(delta: float) -> void:
	if not _crash_log_enabled:
		return
	_heartbeat_acc += delta
	if _heartbeat_acc >= 1.0:
		_heartbeat_acc = 0.0
		_log("heartbeat", _current_screen_tag())

@onready var main_menu: Control = $MainMenu
@onready var game_world: Node2D = $GameWorld
@onready var gummy_background: Control = $GummyBackground
@onready var goal_celebration: Node2D = $GoalCelebration
@onready var block_spawner: Node2D = $GameWorld/BlockSpawner
@onready var swipe_controller: Node2D = $GameWorld/SwipeController
@onready var hud: Control = $GameWorld/HUDLayer/HUD
@onready var projectile3d_layer: SubViewportContainer = $Projectile3DLayer
var _projectile3d_viewport: SubViewport

@onready var run_upgrade_modal: Control = $Modals/RunUpgradeModal
@onready var stats_modal: Control = $Modals/StatsModal
@onready var card_selection_modal: Control = $Modals/CardSelectionModal
@onready var results_modal: Control = $Modals/ResultsModal
@onready var prestige_shop_modal: Control = $Modals/PrestigeShopModal
@onready var progress_modal: Control = $Modals/ProgressModal
@onready var cards_modal: Control = $Modals/CardsModal
@onready var credits_modal: Control = $Modals/CreditsModal
@onready var achievements_modal: Control = $Modals/AchievementsModal
@onready var how_to_play_modal: Control = $Modals/HowToPlayModal

func _ready() -> void:
	session_access = SessionAccess.new()
	session_access.name = "SessionAccess"
	add_child(session_access)
	session_access.initialize(SaveManager.save_data.get("access_profile", {}))
	if OS.is_debug_build():
		# Las compilaciones de depuración arrancan SIEMPRE en Básico (aunque quedara un Premium de
		# prueba guardado); el interruptor del menú Debug alterna a Premium en caliente.
		session_access.set_debug_overrides(false, false, true)
	session_access.bind_prestige_rewards(SaveManager.get_run_reward, SaveManager.claim_run_reward)
	session_access.bind_profile_writer(SaveManager.store_access_profile)
	access_modal = preload("res://src/ui/modals/access_modal.tscn").instantiate()
	access_modal.name = "AccessModal"
	$Modals.add_child(access_modal)
	access_modal.bind_access(session_access)
	$SafeAreaLayout.register_target(access_modal.get_node("Panel"))
	session_access.profile_changed.connect(_persist_access)
	session_access.tickets_changed.connect(func(_tickets: int, _unlimited: bool): _refresh_access())
	main_menu.open_access_requested.connect(func(): access_modal.open_modal())
	results_modal.bind_access(session_access)
	results_modal.tickets_requested.connect(func(): access_modal.open_modal())
	var access_timer := Timer.new()
	access_timer.wait_time = 1.0
	access_timer.timeout.connect(func():
		if main_menu.is_visible_in_tree() or results_modal.visible:
			session_access.refresh()
			_refresh_access()
			results_modal.refresh_access()
	)
	add_child(access_timer)
	access_timer.start()
	_persist_access()
	_refresh_access()
	# El fondo sigue la visibilidad del gameplay y conserva anchors al viewport.
	game_world.visibility_changed.connect(func():
		gummy_background.visible = game_world.visible
		# El espejo 3D se dibuja por encima del menú: solo existe con el gameplay.
		projectile3d_layer.visible = game_world.visible
	)
	# Wire Main Menu events
	main_menu.start_game_requested.connect(_on_start_game_requested)
	main_menu.how_to_play_requested.connect(how_to_play_modal.open_modal)
	# El botón "¡A jugar!" del tutorial sigue el mismo camino que JUGAR.
	how_to_play_modal.start_requested.connect(func(): main_menu.start_game_requested.emit())
	main_menu.continue_run_requested.connect(_on_continue_run_requested)
	main_menu.open_prestige_shop_requested.connect(_on_open_prestige_shop_requested)
	main_menu.open_progress_requested.connect(_on_open_progress_requested)
	main_menu.open_achievements_requested.connect(_on_open_achievements_requested)
	main_menu.open_cards_requested.connect(_on_open_cards_requested)

	# Wire HUD events
	hud.open_stats_requested.connect(_on_open_stats_requested)
	hud.quit_run_requested.connect(_on_quit_run_requested)
	hud.bonus_celebration_requested.connect(_on_bonus_celebration_requested)
	hud.save_and_quit_requested.connect(_on_save_and_quit_requested)
	stats_modal.open_cards_requested.connect(_on_open_active_cards_requested)

	# Wire Modals events
	run_upgrade_modal.open_stats_requested.connect(_on_open_stats_requested)
	run_upgrade_modal.save_and_quit_requested.connect(_on_save_and_quit_requested)
	card_selection_modal.card_chosen.connect(_on_card_chosen)
	run_upgrade_modal.start_next_order_requested.connect(_on_start_next_order_from_shop)
	stats_modal.modal_closed.connect(_on_stats_modal_closed)
	results_modal.return_to_menu_requested.connect(_on_return_to_menu_requested)

	# Wire Credits (día 100) events
	credits_modal.continue_requested.connect(_on_credits_continue_requested)
	credits_modal.exit_requested.connect(_on_credits_exit_requested)

	# Wire Modal events for completion flow
	card_selection_modal.unpayable.connect(func(): GameManager.end_run_failed())

	# Wire Game Manager events
	GameManager.order_completed.connect(_on_order_completed)
	GameManager.run_ended.connect(_on_run_ended)

	_init_projectile3d_overlay()
	game_feel = GameFeel.new()
	game_feel.name = "GameFeel"
	add_child(game_feel)
	game_feel.setup(swipe_controller, _projectile_world.get_node("Camera3D"))
	GameManager.round_active_changed.connect(_on_round_active_changed)
	get_tree().root.close_requested.connect(_autosave_run)

	# Initial state: Show Main Menu
	_show_main_menu()

# Instancia el mundo 3D de cubos/gomitas en el SubViewport transparente,
# que espeja cubos/caramelos endurecidos 2D (Projectile3DWorld.gd). Nombre/ruta históricos.
# Projectile3DLayer es hijo directo de Main (como Background/MainMenu), por lo que
# sus anchors abarcan el canvas completo (720x1280 de base, mas alto en moviles).
# El SubViewportContainer tiene `stretch` activado: el contenedor redimensiona
# el SubViewport a su propio rect cada frame, asi la camara/set_pos2d mapean 1:1
# con cualquier alto real (no hay que fijar `size` a mano: se ignora + warning).
func _init_projectile3d_overlay() -> void:
	var world: Node3D = PROJECTILE3D_WORLD_SCENE.instantiate()
	_projectile3d_viewport = projectile3d_layer.get_node("Viewport")
	_projectile3d_viewport.add_child(world)
	_projectile_world = world
	if world.has_method("setup_block_spawner"):
		world.setup_block_spawner(block_spawner)

func _current_screen_tag() -> String:
	if main_menu.visible and (settings_panel_visible()):
		if main_menu.reset_confirm_dialog.visible: return "menu+settings+reset"
		return "menu+settings"
	if main_menu.visible:
		if prestige_shop_modal.visible: return "menu+prestige"
		if progress_modal.visible: return "menu+progress"
		if achievements_modal.visible: return "menu+achievements"
		if cards_modal.visible: return "menu+cards"
		return "menu"
	if game_world.visible:
		return "game"
	return "?"

func settings_panel_visible() -> bool:
	return main_menu.has_node("SettingsPanel") and main_menu.get_node("SettingsPanel").visible

# Pausar detiene también la física: antes los cubos seguían cayendo detrás del
# panel de pausa y se perdían.
func _on_round_active_changed(_active: bool) -> void:
	# Diferido: al cerrar un día la ronda se detiene ANTES de cambiar de estado.
	_apply_freeze.call_deferred()

func _apply_freeze() -> void:
	var frozen: bool = not GameManager.is_round_active and GameManager.current_state == GameManager.GameState.PLAYING
	var mode := Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	block_spawner.process_mode = mode
	_projectile_world.process_mode = mode
	if frozen:
		game_feel.reset()

# --- Atrás (Android), Escape y paso a segundo plano --------------------------

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back(true)
		NOTIFICATION_APPLICATION_PAUSED:
			_suspend()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# En escritorio perder el foco no suspende la app.
			if OS.has_feature("mobile"):
				_suspend()

func _suspend() -> void:
	if hud.visible and GameManager.is_round_active:
		hud.open_pause()
	_autosave_run()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Escape en escritorio no cierra la app desde el menú.
		_handle_back(false)
		get_viewport().set_input_as_handled()

# El sistema puede matar la app en segundo plano: se conserva el negocio vivo
# para "Continuar". No termina la partida ni cuenta como derrota.
func _autosave_run() -> void:
	_persist_access()
	if not game_world.visible or results_modal.visible:
		return
	if GameManager.current_state in [GameManager.GameState.PLAYING, GameManager.GameState.ORDER_CLEARED_CARD_SELECT]:
		SaveManager.save_active_run(GameManager.capture_run_state())

# Cierra lo que esté más arriba. Nunca confirma acciones destructivas.
func _handle_back(can_quit: bool) -> void:
	var review := get_node_or_null("DebugReview")
	if is_instance_valid(review):
		review.close_review()
		return
	if is_instance_valid(access_modal) and access_modal.visible:
		access_modal.close_modal()
		return
	for path: NodePath in [NodePath("MainMenu/PrestigeDebugPanel"), NodePath("Modals/PrestigeDebugPanel")]:
		var debug := get_node_or_null(path) as FoldableContainer
		if is_instance_valid(debug) and not debug.folded:
			debug.folded = true
			return
	for dialog: Control in [main_menu.new_run_confirm_dialog, main_menu.reset_confirm_dialog, hud.pause_confirm_dialog]:
		if dialog.is_visible_in_tree():
			dialog.hide()
			return
	for modal: Control in [how_to_play_modal, cards_modal, stats_modal, prestige_shop_modal, progress_modal, achievements_modal]:
		if modal.visible:
			modal._on_close_pressed()
			return
	if results_modal.visible:
		results_modal._on_continue_pressed()
	elif card_selection_modal.visible or credits_modal.visible or run_upgrade_modal.visible:
		return
	elif game_world.visible:
		if hud.pause_panel.visible:
			if hud.settings_vbox.visible:
				hud._on_settings_back_pressed()
			else:
				hud._on_continue_pressed()
		elif GameManager.is_round_active:
			hud.open_pause()
	elif main_menu.settings_panel.visible:
		main_menu._on_settings_closed()
	elif can_quit:
		get_tree().quit()

func _on_bonus_celebration_requested() -> void:
	UiTheme.golden_confetti(goal_celebration, get_viewport().get_visible_rect().size)

func _clear_goal_celebration() -> void:
	for child in goal_celebration.get_children():
		child.queue_free()

func _show_main_menu() -> void:
	_clear_goal_celebration()
	game_feel.reset()
	# Salir desde la pausa deja la física congelada: descongelar para limpiar.
	block_spawner.process_mode = Node.PROCESS_MODE_INHERIT
	_projectile_world.process_mode = Node.PROCESS_MODE_INHERIT
	_log("show_menu")
	main_menu.visible = true
	SoundManager.play_menu_music()
	SoundManager.set_paused_mix(false)
	if is_instance_valid(session_access):
		session_access.refresh()
		_refresh_access()
	game_world.visible = false
	hud.visible = false
	block_spawner.disable_spawning()
	block_spawner.clear_all()
	run_upgrade_modal.visible = false
	stats_modal.visible = false
	card_selection_modal.visible = false
	results_modal.visible = false
	prestige_shop_modal.visible = false
	progress_modal.visible = false
	cards_modal.visible = false
	credits_modal.visible = false
	achievements_modal.visible = false
	how_to_play_modal.visible = false

func _on_start_game_requested() -> void:
	if not session_access.can_start_run():
		access_modal.open_modal()
		return
	main_menu.visible = false
	game_world.visible = true
	hud.visible = true
	block_spawner.enable_spawning()
	SoundManager.play_game_music()
	GameManager.start_new_run()

# "Guardar y salir" (pausa o mercado): persiste la run en curso y vuelve al menú
# SIN terminarla. No cuenta como derrota (abandon_run_to_menu no emite
# run_ended), así que "Continuar" puede recuperarla desde donde se quedó.
func _on_save_and_quit_requested() -> void:
	if not SaveManager.save_active_run(GameManager.capture_run_state()):
		if GameManager.checkpoint_phase == "market":
			run_upgrade_modal.show()
		else:
			hud.pause_panel.show()
		return
	GameManager.abandon_run_to_menu()
	SoundManager.play_event("save_success")
	_show_main_menu()

# "Continuar": reaparece la run guardada exactamente donde estaba. Según el
# estado persistido reanuda la ronda (PLAYING) o vuelve a abrir el mercado
# (ORDER_CLEARED_CARD_SELECT).
func _on_continue_run_requested() -> void:
	var snapshot: Dictionary = SaveManager.get_active_run_snapshot()
	if not GameManager.restore_run_state(snapshot):
		push_error("Continuar falló: la partida guardada se descartó")
		return
	_clear_goal_celebration()
	_log("continue", "day %d" % GameManager.current_order)
	main_menu.visible = false
	game_world.visible = true
	hud.visible = true
	block_spawner.enable_spawning()
	block_spawner.clear_all()
	SoundManager.play_game_music()
	hud.pause_panel.hide()
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.resume_turn()
		if GameManager.daily_goal_reached:
			SoundManager.play_bonus_music()
	elif GameManager.current_state == GameManager.GameState.ORDER_CLEARED_CARD_SELECT:
		match GameManager.checkpoint_phase:
			"cards": card_selection_modal.open_modal(GameManager.current_order)
			"credits": credits_modal.open_modal(GameManager.current_order)
			_: run_upgrade_modal.open_modal(GameManager.current_order)

func _on_open_prestige_shop_requested() -> void:
	_log("open", "prestige")
	prestige_shop_modal.open_modal()

func _on_open_progress_requested() -> void:
	_log("open", "progress")
	progress_modal.open_modal()

func _on_open_achievements_requested() -> void:
	_log("open", "achievements")
	achievements_modal.open_modal()

func _on_open_cards_requested() -> void:
	_log("open", "cards")
	cards_modal.open_discovered_cards()

func _on_open_active_cards_requested() -> void:
	cards_modal.open_active_cards()

func _on_open_stats_requested() -> void:
	if game_world.visible and GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.pause_turn()
	stats_modal.open_modal()

func _on_stats_modal_closed() -> void:
	if game_world.visible and GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.resume_turn()

func _on_quit_run_requested() -> void:
	GameManager.end_run()

func _on_order_completed(order_num: int) -> void:
	_clear_goal_celebration()
	block_spawner.clear_all()
	# Objetivo del juego: al completar el día de victoria (get_win_day()) se muestran los CRÉDITOS
	# en lugar del flujo normal de fin de día. Desde ahí se puede continuar
	# (nuevos récords) o salir al menú.
	if order_num == GameManager.get_win_day():
		credits_modal.open_modal(order_num)
		return
	# Resumen del día (conseguido/impuesto/ganancia) y comodines se muestran
	# juntos en el CardSelectionModal (el impuesto se paga automáticamente ahí).
	card_selection_modal.open_modal(order_num)

func _on_credits_continue_requested() -> void:
	# Tras los créditos, retomar el flujo normal de fin de día (comodín + tienda)
	# para seguir haciendo récords a partir del día 100.
	GameManager.checkpoint_phase = "cards"
	card_selection_modal.open_modal(GameManager.current_order)

func _on_credits_exit_requested() -> void:
	GameManager.end_run()

func _on_card_chosen(order_num: int) -> void:
	# After choosing blessing card, open in-run upgrades shop between rounds
	GameManager.checkpoint_phase = "market"
	run_upgrade_modal.open_modal(order_num)

func _on_start_next_order_from_shop() -> void:
	_clear_goal_celebration()
	block_spawner.enable_spawning()
	GameManager.advance_to_next_order()

func _on_run_ended(summary: Dictionary) -> void:
	_clear_goal_celebration()
	block_spawner.clear_all()
	credits_modal.hide()
	card_selection_modal.hide()
	run_upgrade_modal.hide()
	stats_modal.hide()
	cards_modal.hide()
	hud.pause_panel.hide()
	results_modal.open_modal(summary)
	SoundManager.play_menu_music()
	SoundManager.set_paused_mix(false)
	# Toda derrota consume, incluida la renuncia antes de completar el negocio.
	# Salir tras una victoria conserva el tiquete; una derrota real posterior sí consume.
	var end_reason: String = str(summary.get("end_reason", ""))
	var defeated: bool = end_reason == "failed" or (end_reason == "quit" and not bool(summary.get("successful", false)))
	session_access.register_run_end(str(summary.get("run_id", GameManager.run_id)), defeated, GameManager.run_play_seconds)
	_persist_access()

func _persist_access() -> void:
	if not is_instance_valid(session_access) or _saving_access:
		return
	_saving_access = true
	SaveManager.store_access_profile(session_access.capture_profile())
	_saving_access = false

func _refresh_access() -> void:
	main_menu.update_access(session_access.tickets, session_access.is_unlimited(), session_access.premium, session_access.seconds_to_next_ticket())

func _on_return_to_menu_requested() -> void:
	_show_main_menu()
