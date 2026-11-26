extends Node

## Одно сохранение в user://save.json.
## Автосохранение срабатывает каждые AUTOSAVE_EVERY_DAYS дней,
## вручную сохраниться можно из меню паузы.
## Автолоад: доступен из любого места как SaveManager.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1
const AUTOSAVE_EVERY_DAYS := 5

## Данные, подготовленные для загрузки при переходе из меню в игру.
var pending_load: Dictionary = {}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func read_save() -> Dictionary:
	if not has_save():
		return {}

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Не удалось открыть сохранение: %s" % error_string(FileAccess.get_open_error()))
		return {}

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("Сохранение повреждено: файл не является объектом JSON.")
		return {}

	var data: Dictionary = parsed
	var version := int(data.get("version", 0))
	if version != SAVE_VERSION:
		push_error("Неподдерживаемая версия сохранения: %d (ожидается %d)." % [version, SAVE_VERSION])
		return {}

	return data


func write_save(data: Dictionary) -> bool:
	if data.is_empty():
		return false

	data["version"] = SAVE_VERSION
	data["saved_at_unix"] = int(Time.get_unix_time_from_system())
	data["saved_at_text"] = Time.get_datetime_string_from_system(false, true)

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Не удалось записать сохранение: %s" % error_string(FileAccess.get_open_error()))
		return false

	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func delete_save() -> void:
	pending_load.clear()
	if not has_save():
		return

	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if err != OK:
		push_warning("Не удалось удалить сохранение: %s" % error_string(err))


## Готовит сохранение к загрузке из главного меню.
func load_pending() -> bool:
	var data := read_save()
	if data.is_empty():
		return false
	pending_load = data
	return true


func has_pending_load() -> bool:
	return not pending_load.is_empty()


func clear_pending() -> void:
	pending_load.clear()


## День из сохранения — для подписи кнопки «Продолжить».
func save_summary() -> String:
	var data := read_save()
	if data.is_empty():
		return ""

	var phase_text := "вечер" if int(data.get("phase", 0)) == 1 else "утро"
	return "день %d · %s" % [maxi(1, int(data.get("day", 1))), phase_text]


## Игровая страница, владеющая состоянием партии.
func get_day_cycle() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	return scene.get_node_or_null("Layer_Book/Book/DiaryPages/DayCyclePage")


## Сохраняет текущее состояние игры. Возвращает false, если сохранить нельзя
## (например, посреди перехода между днём и вечером).
func save_day_cycle() -> bool:
	var cycle := get_day_cycle()
	if cycle == null:
		return false
	if cycle.has_method("can_save") and not bool(cycle.call("can_save")):
		return false
	if not cycle.has_method("build_save_data"):
		return false

	var data = cycle.call("build_save_data")
	if not data is Dictionary:
		push_error("Игра вернула некорректные данные для сохранения.")
		return false

	return write_save(data)
