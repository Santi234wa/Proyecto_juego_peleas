extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func wait_real(seconds: float) -> void:
	await create_timer(seconds,true,false,true).timeout

func run() -> void:
	var data = root.get_node("GameData")
	data.player1_data = load("res://resources/characters/goku.tres")
	data.player2_data = load("res://resources/characters/vegetto.tres")
	for mode in [data.GameMode.LOCAL,data.GameMode.VS_AI,data.GameMode.STORY,data.GameMode.TRAINING]:
		data.current_mode = mode
		data.reset_match()
		var stage = load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(stage)
		current_scene = stage
		await wait_real(0.5)
		var menu = stage.get_node("PauseMenu")
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = true
		menu._input(event)
		assert(paused)
		await menu.motion.finished
		assert(not menu.transitioning)
		menu._activate("fps")
		assert(paused and menu.fps_label.visible and menu.fps_label.text.ends_with(" FPS"))
		var shortcut := InputEventKey.new()
		shortcut.keycode = KEY_F7
		shortcut.pressed = true
		menu._input(shortcut)
		assert(paused and not menu.fps_label.visible)
		var p1pos: Vector2 = stage.player1.position
		var p2pos: Vector2 = stage.player2.position
		var timer = stage.find_child("TimerLabel",true,false)
		var text_before: String = timer.text if timer else ""
		await wait_real(0.25)
		assert(stage.player1.position == p1pos and stage.player2.position == p2pos)
		assert(not timer or timer.text == text_before)
		menu._select(2)
		await wait_real(0.18)
		assert(menu.panel.selected == 2)
		menu._select(0)
		await wait_real(0.18)
		if mode == data.GameMode.LOCAL and "--preview" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://pause_manga_combat.png")
		menu._input(event)
		await menu.motion.finished
		assert(not paused and not menu.overlay.visible)
		menu._open()
		await menu.motion.finished
		stage.free()
		assert(not paused and Engine.time_scale == 1.0)
	data.current_mode = data.GameMode.LOCAL
	for action in ["restart", "characters", "menu"]:
		var combat = load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(combat)
		current_scene = combat
		var pause_ui = combat.get_node("PauseMenu")
		pause_ui._open()
		await pause_ui.motion.finished
		pause_ui._activate(action)
		await wait_real(0.6)
		assert(not paused and Engine.time_scale == 1.0)
		var expected := "res://scenes/maps/dimension_ecos.tscn" if action == "restart" else ("res://scenes/ui/character_select.tscn" if action == "characters" else "res://scenes/ui/main_menu.tscn")
		assert(current_scene.scene_file_path == expected, "Correct destination")
		current_scene.free()
	print("PAUSE COMBAT: LOCAL / VS_AI / STORY / TRAINING passed")
	quit()
