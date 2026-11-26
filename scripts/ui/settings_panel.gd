extends Control

## Панель настроек. Используется и в главном меню, и в меню паузы.

signal closed

var _syncing := false

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var master_value: Label = %MasterValue
@onready var music_value: Label = %MusicValue
@onready var fullscreen_button: Button = %FullscreenButton
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	fullscreen_button.toggled.connect(_on_fullscreen_toggled)
	close_button.pressed.connect(close)
	_refresh_from_settings()


func open() -> void:
	_refresh_from_settings()
	visible = true
	close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _refresh_from_settings() -> void:
	_syncing = true
	master_slider.value = Settings.master_volume
	music_slider.value = Settings.music_volume
	fullscreen_button.button_pressed = Settings.fullscreen
	_syncing = false
	_update_labels()
	_update_fullscreen_text()


func _update_labels() -> void:
	master_value.text = "%d%%" % roundi(master_slider.value * 100.0)
	music_value.text = "%d%%" % roundi(music_slider.value * 100.0)


func _update_fullscreen_text() -> void:
	fullscreen_button.text = "ВКЛ" if fullscreen_button.button_pressed else "ВЫКЛ"


func _on_master_changed(value: float) -> void:
	if _syncing:
		return
	Settings.set_master_volume(value)
	_update_labels()


func _on_music_changed(value: float) -> void:
	if _syncing:
		return
	Settings.set_music_volume(value)
	_update_labels()


func _on_fullscreen_toggled(pressed: bool) -> void:
	_update_fullscreen_text()
	if _syncing:
		return
	Settings.set_fullscreen(pressed)
