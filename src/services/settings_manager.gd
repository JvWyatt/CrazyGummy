extends Node
# ============================================================================
# SettingsManager (Autoload / Singleton)
# ----------------------------------------------------------------------------
# Ajustes del JUGADOR que persisten entre partidas pero NO son progreso de
# juego (los progreso viven en SaveManager). Aqui viven los volúmenes de
# audio por bus: general (Master), música y efectos (SFX). Se guardan en un
# ConfigFile ("user://settings.cfg") independiente del save para que
# "Reiniciar progreso" no los borre.
# ============================================================================

const SETTINGS_FILE: String = "user://settings.cfg"

signal cosmetics_changed

const SAVE_DEBOUNCE: float = 0.5

var _cfg := ConfigFile.new()
var _save_pending: bool = false
var _save_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cfg.load(SETTINGS_FILE)
	# Migración: el ambiente sonoro independiente se retiró; se descarta su preferencia guardada.
	if _cfg.has_section_key("audio", "ambient_enabled"):
		_cfg.erase_section_key("audio", "ambient_enabled")
	_apply_audio()

# Guarda en disco refrescando 0.5s después del último cambio (así mover el
# slider no escribe el archivo 60 veces por segundo mientras se arrastra).
func _process(delta: float) -> void:
	if get_tree().get_first_node_in_group("temporary_debug_session") != null:
		return
	if not _save_pending:
		return
	_save_timer -= delta
	if _save_timer <= 0.0:
		_save_pending = false
		_cfg.save(SETTINGS_FILE)

# Fuerza el guardado inmediato al cerrar/poner en segundo plano el juego.
func _notification(what: int) -> void:
	if what not in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] or not is_inside_tree():
		return
	if get_tree().get_first_node_in_group("temporary_debug_session") != null:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _save_pending:
			_save_pending = false
			_cfg.save(SETTINGS_FILE)

# ---------------------------------------------------------------------------
# Audio (0.0 - 1.0 lineales sobre los buses del mezclador)
# ---------------------------------------------------------------------------

func get_master_volume() -> float:
	return float(_cfg.get_value("audio", "master", 1.0))

func get_music_volume() -> float:
	return float(_cfg.get_value("audio", "music", 1.0))

func get_sfx_volume() -> float:
	return float(_cfg.get_value("audio", "sfx", 1.0))

func set_master_volume(linear: float) -> void:
	if is_equal_approx(get_master_volume(), linear):
		return
	_apply_volume("Master", linear)
	_cfg.set_value("audio", "master", clampf(linear, 0.0, 1.0))
	_request_save()

func set_music_volume(linear: float) -> void:
	if is_equal_approx(get_music_volume(), linear):
		return
	_apply_volume("Music", linear)
	_cfg.set_value("audio", "music", clampf(linear, 0.0, 1.0))
	_request_save()

func set_sfx_volume(linear: float) -> void:
	if is_equal_approx(get_sfx_volume(), linear):
		return
	_apply_volume("SFX", linear)
	_cfg.set_value("audio", "sfx", clampf(linear, 0.0, 1.0))
	_request_save()

# ---------------------------------------------------------------------------
# Accesibilidad y ayudas (no son progreso: "Reiniciar progreso" no los borra)
# ---------------------------------------------------------------------------

func is_screen_shake_enabled() -> bool:
	return bool(_cfg.get_value("feel", "screen_shake", true))

func is_flash_enabled() -> bool:
	return bool(_cfg.get_value("feel", "flashes", true))

func is_vibration_enabled() -> bool:
	return bool(_cfg.get_value("feel", "vibration", true))

func has_seen_tutorial() -> bool:
	return bool(_cfg.get_value("help", "tutorial_seen", false))

func set_screen_shake_enabled(enabled: bool) -> void:
	_set_flag("feel", "screen_shake", enabled)

func set_flash_enabled(enabled: bool) -> void:
	_set_flag("feel", "flashes", enabled)

func set_vibration_enabled(enabled: bool) -> void:
	_set_flag("feel", "vibration", enabled)

func mark_tutorial_seen() -> void:
	_set_flag("help", "tutorial_seen", true)

func get_trail() -> String:
	return str(_cfg.get_value("cosmetic", "trail", "clasico"))

func set_trail(trail_id: String) -> void:
	_cfg.set_value("cosmetic", "trail", trail_id)
	_request_save()
	cosmetics_changed.emit()

func vibrate(milliseconds: int) -> void:
	if is_vibration_enabled() and OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds)

func _set_flag(section: String, key: String, value: bool) -> void:
	_cfg.set_value(section, key, value)
	_request_save()

# ---------------------------------------------------------------------------
# Internos
# ---------------------------------------------------------------------------

func _apply_audio() -> void:
	# Los setters comparan contra el ConfigFile ya cargado y saldrían por igualdad.
	# Aplicar sin reescribir preferencias ni activar el debounce al arrancar.
	_apply_volume("Master", get_master_volume())
	_apply_volume("Music", get_music_volume())
	_apply_volume("SFX", get_sfx_volume())

# Convierte el valor lineal (0..1) a dB y lo aplica al bus. 0 = silencio total
# (-80 dB) para que el interruptor "mute" sea de verdad silencio.
func _apply_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if not is_finite(linear):
		linear = 1.0
	var db: float = -80.0 if linear <= 0.0001 else linear_to_db(clampf(linear, 0.0001, 1.0))
	AudioServer.set_bus_mute(idx, linear <= 0.0001)
	AudioServer.set_bus_volume_db(idx, db)

func _request_save() -> void:
	_save_pending = true
	_save_timer = SAVE_DEBOUNCE

## Snapshot independiente, sin tocar disco; usado por el sandbox de desarrollo.
func capture_debug_settings() -> Dictionary:
	return {"text": _cfg.encode_to_text(), "pending": _save_pending, "timer": _save_timer}

func restore_debug_settings(snapshot: Dictionary) -> void:
	_cfg = ConfigFile.new()
	_cfg.parse(str(snapshot.get("text", "")))
	_save_pending = bool(snapshot.get("pending", false))
	_save_timer = float(snapshot.get("timer", 0.0))
	_apply_audio()
	cosmetics_changed.emit()
