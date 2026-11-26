extends CanvasLayer

## Меню паузы: Esc открывает и закрывает его в игровой сцене.
## Сохраняет состояние вручную и умеет выйти в главное меню.

const MENU_SCENE := "res://scene/menu.tscn"

var _is_open := false

@onready var pause_root: Control = $PauseRoot
@onready var day_info: Label = %DayInfo
@onready var continue_button: Button = %ContinueButton
@onready var save_button: Button = %SaveButton
@onready var settings_button: Button = %SettingsButton
@onready var menu_button: Button = %MenuButton
@onready var status_label: Label = %StatusLabel
@onready var settings_panel: Control = $SettingsPanel


func _ready() -> void:
	pause_root.visible = false
	get_tree().paused = false

	continue_button.pressed.connect(close)
	save_button.pressed.connect(_on_save_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	settings_panel.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	get_viewport().set_input_as_handled()

	if not _is_open:
		open()
	elif settings_panel.visible:
		settings_panel.call("close")
	else:
		close()


func open() -> void:
	if _is_open:
		return

	_is_open = true
	status_label.text = "Esc — закрыть"
	pause_root.visible = true
	get_tree().paused = true
	_refresh()
	continue_button.grab_focus()


func close() -> void:
	if not _is_open:
		return

	if settings_panel.visible:
		settings_panel.call("close")

	_is_open = false
	pause_root.visible = false
	get_tree().paused = false


func _refresh() -> void:
	var cycle := SaveManager.get_day_cycle()
	if cycle == null:
		day_info.text = ""
		save_button.disabled = true
		return

	if cycle.has_method("state_summary"):
		day_info.text = String(cycle.call("state_summary"))

	var can_save := true
	if cycle.has_method("can_save"):
		can_save = bool(cycle.call("can_save"))
	save_button.disabled = not can_save


func _on_save_pressed() -> void:
	if SaveManager.save_day_cycle():
		status_label.text = "Сохранено: %s" % Time.get_time_string_from_system()
	else:
		status_label.text = "Сейчас сохранить нельзя."


func _on_settings_pressed() -> void:
	settings_panel.call("open")


func _on_settings_closed() -> void:
	continue_button.grab_focus()


func _on_menu_pressed() -> void:
	# Выход в меню тоже сохраняет прогресс, чтобы его нельзя было потерять случайно.
	SaveManager.save_day_cycle()

	_is_open = false
	pause_root.visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func _exit_tree() -> void:
	# Страховка: игра не должна остаться на паузе после смены сцены.
	var tree := get_tree()
	if tree != null:
		tree.paused = false
