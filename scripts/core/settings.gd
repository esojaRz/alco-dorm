extends Node

## Настройки игры: громкость и режим окна.
## Хранятся в user://settings.cfg и применяются при каждом запуске.
## Автолоад: доступен из любого места как Settings.

const CONFIG_PATH := "user://settings.cfg"
const MUSIC_BUS := "Music"
const MUSIC_GROUP := "music"
const DEFAULT_MASTER := 0.9
const DEFAULT_MUSIC := 0.75

signal changed

var master_volume := DEFAULT_MASTER
var music_volume := DEFAULT_MUSIC
var fullscreen := false


func _ready() -> void:
	_ensure_music_bus()
	_load_config()
	_apply_audio()
	_apply_window()
	# Плееры музыки помечены группой "music": шину назначаем им при появлении в дереве.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is AudioStreamPlayer and node.is_in_group(MUSIC_GROUP):
		node.bus = MUSIC_BUS


func set_master_volume(value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, master_volume):
		return
	master_volume = clamped
	_apply_bus("Master", master_volume)
	_save_config()
	changed.emit()


func set_music_volume(value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, music_volume):
		return
	music_volume = clamped
	_apply_bus(MUSIC_BUS, music_volume)
	_save_config()
	changed.emit()


func set_fullscreen(value: bool) -> void:
	if value == fullscreen:
		return
	fullscreen = value
	_apply_window()
	_save_config()
	changed.emit()


func _ensure_music_bus() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) != -1:
		return

	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, MUSIC_BUS)
	AudioServer.set_bus_send(index, "Master")


func _apply_audio() -> void:
	_apply_bus("Master", master_volume)
	_apply_bus(MUSIC_BUS, music_volume)


func _apply_bus(bus_name: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return

	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return

	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)


func _window_is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


func _load_config() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		# Первый запуск: берём режим окна из настроек проекта.
		fullscreen = _window_is_fullscreen()
		return

	master_volume = clampf(float(config.get_value("audio", "master", DEFAULT_MASTER)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music", DEFAULT_MUSIC)), 0.0, 1.0)
	fullscreen = bool(config.get_value("video", "fullscreen", _window_is_fullscreen()))


func _save_config() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("video", "fullscreen", fullscreen)

	var err := config.save(CONFIG_PATH)
	if err != OK:
		push_warning("Не удалось сохранить настройки: %s" % error_string(err))
