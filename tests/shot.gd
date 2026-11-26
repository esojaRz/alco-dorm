extends Node

## Временная сцена для скриншотов интерфейса.

func _ready() -> void:
	# Поддельное сохранение, чтобы увидеть кнопку «Продолжить».
	SaveManager.write_save({"day": 7, "phase": 0})

	var menu: Node = load("res://scene/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	var menu_fade: ColorRect = menu.get_node_or_null("FadeLayer/Fade")
	if menu_fade != null:
		menu.get_node("FadeLayer/Fade/AnimationPlayer").stop()
		menu_fade.color = Color(0, 0, 0, 0)
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://tests/menu_shot.png")

	var settings_panel: Control = menu.get_node_or_null("CanvasLayer/SettingsPanel")
	if settings_panel != null:
		settings_panel.call("open")
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://tests/menu_settings_shot.png")
		settings_panel.call("close")
	menu.queue_free()
	await get_tree().process_frame

	var game: Node = load("res://node_2d.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await get_tree().process_frame
	await get_tree().process_frame

	var interface: Node = game.get_node_or_null("Interface")
	if interface != null:
		interface.visible = false
	var fade_layer: Node = game.get_node_or_null("FadeLayer_Game")
	if fade_layer != null:
		fade_layer.visible = false

	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://tests/game_shot.png")

	var pause: Node = game.get_node_or_null("PauseMenu")
	if pause != null:
		pause.call("open")
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://tests/pause_shot.png")

		pause.get_node("SettingsPanel").call("open")
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://tests/pause_settings_shot.png")

	SaveManager.delete_save()
	get_tree().quit()
