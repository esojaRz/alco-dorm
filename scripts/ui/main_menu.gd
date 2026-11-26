extends Node2D

## Главное меню: новая игра, продолжение с сохранения, настройки.

const GAME_SCENE := "res://node_2d.tscn"

var _is_leaving := false

@onready var play_button: Button = $CanvasLayer/Main_menu/play_button
@onready var continue_button: Button = $CanvasLayer/Main_menu/ContinueButton
@onready var save_info: Label = $CanvasLayer/Main_menu/SaveInfo
@onready var settings_button: Button = $CanvasLayer/Main_menu/settings_button
@onready var settings_panel: Control = $CanvasLayer/SettingsPanel


func _ready() -> void:
	# Загрузка начинается только по кнопке «Продолжить».
	SaveManager.clear_pending()

	play_button.pressed.connect(_on_play_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	settings_panel.closed.connect(_on_settings_closed)

	var save_data := SaveManager.read_save()
	var has_save := not save_data.is_empty()
	continue_button.visible = has_save
	save_info.visible = has_save
	if has_save:
		save_info.text = _save_caption(save_data)


func _save_caption(data: Dictionary) -> String:
	var phase_text := "вечер" if int(data.get("phase", 0)) == 1 else "утро"
	return "день %d · %s" % [maxi(1, int(data.get("day", 1))), phase_text]


func _on_play_pressed() -> void:
	if _is_leaving:
		return

	if SaveManager.has_save():
		_confirm_new_game()
	else:
		_start_new_game()


func _confirm_new_game() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Новая игра"
	dialog.dialog_text = "Текущее сохранение будет удалено. Начать заново?"
	dialog.ok_button_text = "Начать заново"
	dialog.cancel_button_text = "Отмена"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dialog)

	dialog.confirmed.connect(_on_new_game_confirmed.bind(dialog))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()


func _on_new_game_confirmed(dialog: ConfirmationDialog) -> void:
	dialog.queue_free()
	SaveManager.delete_save()
	_start_new_game()


func _start_new_game() -> void:
	if _is_leaving:
		return

	_is_leaving = true
	play_button.disabled = true
	await _fade_to_black()
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_continue_pressed() -> void:
	if _is_leaving:
		return

	if not SaveManager.load_pending():
		# Файл успели удалить или он повреждён — просто прячем кнопку.
		continue_button.visible = false
		save_info.visible = false
		return

	_is_leaving = true
	continue_button.disabled = true
	await _fade_to_black()
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_settings_pressed() -> void:
	settings_panel.call("open")


func _on_settings_closed() -> void:
	settings_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# Esc закрывает настройки в главном меню.
	if settings_panel.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		settings_panel.call("close")


func _fade_to_black() -> void:
	var fade_layer: CanvasLayer = $FadeLayer
	var fade: ColorRect = $FadeLayer/Fade
	var animation_player: AnimationPlayer = $FadeLayer/Fade/AnimationPlayer

	# Останавливаем fade_in, сохранив текущую прозрачность.
	animation_player.stop(true)
	fade_layer.visible = true

	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 1.0)
	await tween.finished
	fade.color = Color(0, 0, 0, 1)
