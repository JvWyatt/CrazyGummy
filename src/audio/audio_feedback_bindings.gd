extends Node
## Enlaces UI centralizados: aperturas/cierres reales y navegación por pestañas.
## Las pulsaciones existentes conservan play_click(); no se conectan otra vez.

# Mientras se elige comodín o se compra, suena la música tranquila del mercado.
const MARKET_MODALS: Array[StringName] = [&"RunUpgradeModal", &"CardSelectionModal"]
const MODAL_NAMES: Array[StringName] = [
	&"PrestigeShopModal", &"ProgressModal", &"AchievementsModal", &"CardsModal",
	&"StatsModal", &"RunUpgradeModal", &"CardSelectionModal", &"ResultsModal",
	&"CreditsModal", &"HowToPlayModal", &"SettingsPanel", &"PausePanel", &"ResetConfirmDialog",
	&"NewRunConfirmDialog", &"PauseConfirmDialog",
]

func _ready() -> void:
	get_tree().node_added.connect(_queue_watch)
	for node in get_tree().root.find_children("*", "Control", true, false):
		_queue_watch(node)

func _queue_watch(node: Node) -> void:
	if node is Control and (MODAL_NAMES.has(node.name) or node is TabContainer):
		_watch.call_deferred(weakref(node))

func _watch(reference: WeakRef) -> void:
	var control := reference.get_ref() as Control
	if not is_instance_valid(control) or control.is_queued_for_deletion():
		return
	if control is TabContainer:
		var tab_callback := func(_tab: int):
			if control.is_visible_in_tree():
				SoundManager.play_event("tab_change")
		control.tab_changed.connect(tab_callback)
	if MODAL_NAMES.has(control.name):
		# El array conserva el estado mutable en el cierre. No confundir cambios
		# del padre (menú/juego ocultos) con apertura/cierre local de un modal.
		var previous: Array[bool] = [control.visible]
		control.visibility_changed.connect(func():
			if control.visible == previous[0]:
				return
			previous[0] = control.visible
			var opened: bool = control.visible and control.is_visible_in_tree()
			if control.name == &"PausePanel":
				# La pausa tiene su propio par de sonidos y apaga la música.
				SoundManager.set_paused_mix(opened)
				if opened or not control.visible:
					SoundManager.play_event("pause_in" if opened else "resume_out")
				return
			if opened:
				SoundManager.play_event("modal_open")
				if control.name in MARKET_MODALS:
					SoundManager.play_market_music()
			elif not control.visible:
				SoundManager.play_event("modal_close")
		)
