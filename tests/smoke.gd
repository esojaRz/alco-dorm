extends Node

## Временный дымовой тест: проверяет сохранения, загрузку, паузу и настройки.
## Запускается headless и удаляется после проверки.

var _failures := 0


func _ready() -> void:
	print("SMOKE: start")
	_test_settings()

	var game: Node = load("res://node_2d.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame

	var music: AudioStreamPlayer = game.get_node_or_null("AudioStreamPlayer")
	_check(music != null and music.bus == "Music", "музыка игры на шине Music")

	var cycle: Node = game.get_node_or_null("Layer_Book/Book/DiaryPages/DayCyclePage")
	_check(cycle != null, "DayCyclePage найден в игровой сцене")
	if cycle == null:
		await _finish()
		return

	_check(int(cycle.get("day")) == 1, "стартовый день = 1")
	_check(bool(cycle.call("can_save")), "в начале дня можно сохраняться")

	var characters: Dictionary = cycle.get("characters")
	var inventory: Dictionary = cycle.get("inventory")
	characters["kirya"]["alive"] = false
	characters["kirya"]["health"] = 0
	characters["vasek"]["hunger"] = 41
	cycle.set("day", 7)
	cycle.set("phase", 1)
	cycle.call("_prepare_event")
	cycle.set("event_choice_made", true)
	cycle.set("event_result_text", "тест-итог")
	inventory["food"] = 3
	inventory["cigarettes"] = 1
	cycle.set("away_id", "vasek")
	var away: Array = cycle.get("away_items")
	away.clear()
	away.append("water")

	var data: Dictionary = cycle.call("build_save_data")
	_check(int(data["day"]) == 7 and int(data["phase"]) == 1, "build_save_data пишет день и фазу")
	_check(SaveManager.write_save(data), "сохранение записано")
	_check(SaveManager.has_save(), "файл сохранения найден")
	_check(SaveManager.save_summary() != "", "подпись сохранения не пустая")

	# Портим состояние, затем восстанавливаем его из сохранения.
	cycle.set("day", 1)
	cycle.set("phase", 0)
	cycle.set("event_choice_made", false)
	cycle.set("event_result_text", "")
	inventory["food"] = 0
	characters["kirya"]["alive"] = true
	characters["vasek"]["hunger"] = 100

	_check(SaveManager.load_pending(), "сохранение прочитано")
	cycle.call("_apply_save_data", SaveManager.pending_load)
	_check(int(cycle.get("day")) == 7, "день восстановлен")
	_check(int(cycle.get("phase")) == 1, "фаза восстановлена")
	_check(int(inventory["food"]) == 3, "запас еды восстановлен")
	_check(not bool(characters["kirya"]["alive"]), "смерть Кири восстановлена")
	_check(int(characters["vasek"]["hunger"]) == 41, "голод восстановлен")
	_check(String(cycle.get("away_id")) == "vasek", "ушедший на пары восстановлен")
	_check(bool(cycle.get("event_choice_made")), "сделанный выбор восстановлен")
	_check(String(cycle.get("event_result_text")) == "тест-итог", "итог события восстановлен")

	var pause: Node = game.get_node_or_null("PauseMenu")
	_check(pause != null, "меню паузы добавлено в игровую сцену")
	if pause != null:
		pause.call("open")
		_check(get_tree().paused, "меню паузы ставит игру на паузу")

		var panel: Control = pause.get_node_or_null("SettingsPanel")
		_check(panel != null, "панель настроек встроена в паузу")
		if panel != null:
			panel.call("open")
			_check(panel.visible, "настройки открываются из паузы")
			panel.call("close")
			_check(not panel.visible, "настройки закрываются")

		pause.call("close")
		_check(not get_tree().paused, "продолжение снимает паузу")

	var menu: Node = load("res://scene/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var continue_button: Button = menu.get_node_or_null("CanvasLayer/Main_menu/ContinueButton")
	_check(continue_button != null and continue_button.visible, "«Продолжить» видна при сохранении")

	# Проверяем настоящий путь загрузки: pending_load и новая копия игровой сцены.
	SaveManager.write_save(data)
	SaveManager.load_pending()
	game.queue_free()
	await get_tree().process_frame

	var loaded: Node = load("res://node_2d.tscn").instantiate()
	get_tree().root.add_child(loaded)
	get_tree().current_scene = loaded
	await get_tree().process_frame
	await get_tree().process_frame

	var loaded_cycle: Node = loaded.get_node_or_null("Layer_Book/Book/DiaryPages/DayCyclePage")
	var loaded_interface: Node = loaded.get_node_or_null("Interface")
	_check(loaded_cycle != null, "загруженная сцена содержит страницу дня")
	if loaded_cycle == null:
		await _finish()
		return

	_check(int(loaded_cycle.get("day")) == 7, "игра стартует с загруженного дня")
	_check(loaded_cycle.visible, "страница дня показана сразу")
	var intro_page: Control = loaded.get_node_or_null("Layer_Book/Book/DiaryPages/Day1Page1")
	_check(intro_page != null and not intro_page.visible, "вступление первого дня скрыто")
	_check(loaded_interface != null and int(loaded_interface.get("day")) == 7, "интро показывает загруженный день")
	_check(SaveManager.get_day_cycle() != null, "SaveManager находит страницу дня в текущей сцене")

	# Эмулируем конец четвёртого дня: на пятый должно сработать автосохранение.
	loaded_cycle.set("day", 4)
	loaded_cycle.set("phase", 1)
	loaded_cycle.set("event_choice_made", true)
	loaded_cycle.set("event_resolved", false)
	loaded_cycle.set("event_result_text", "вечер четвёртого дня")
	loaded_cycle.call("_on_end_day")
	await get_tree().process_frame

	var autosaved := SaveManager.read_save()
	_check(int(autosaved.get("day", 0)) == 5, "автосохранение срабатывает на 5-й день")
	_check(String(loaded_cycle.get("message")).contains("Автосохранение"), "игрок видит отметку об автосохранении")

	var loaded_pause: Node = loaded.get_node_or_null("PauseMenu")
	if loaded_pause != null:
		loaded_pause.call("open")
		loaded_pause.call("_on_save_pressed")
		var status: Label = loaded_pause.get_node_or_null("PauseRoot/Panel/Margin/VBox/StatusLabel")
		_check(status != null and status.text.begins_with("Сохранено"), "ручное сохранение из паузы работает")
		loaded_pause.call("close")

	await _finish()


func _test_settings() -> void:
	_check(AudioServer.get_bus_index("Music") != -1, "шина Music создана")
	Settings.set_master_volume(0.35)
	_check(is_equal_approx(Settings.master_volume, 0.35), "общая громкость применяется")
	Settings.set_music_volume(0.5)
	_check(is_equal_approx(Settings.music_volume, 0.5), "громкость музыки применяется")
	var config := ConfigFile.new()
	_check(config.load("user://settings.cfg") == OK, "настройки записываются на диск")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  ", message)
	else:
		_failures += 1
		print("  FAIL ", message)


func _finish() -> void:
	SaveManager.delete_save()
	Settings.set_master_volume(0.9)
	Settings.set_music_volume(0.75)
	get_tree().paused = false

	# Тест не должен оставлять за собой настройки, которых у игрока не было.
	var config_path := "user://settings.cfg"
	if FileAccess.file_exists(config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path))

	if _failures == 0:
		print("SMOKE OK")
	else:
		print("SMOKE FAILED: %d" % _failures)

	await get_tree().process_frame
	get_tree().quit(1 if _failures > 0 else 0)
