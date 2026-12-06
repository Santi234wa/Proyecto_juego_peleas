extends SceneTree
var samples: Array[Dictionary] = []

func _initialize() -> void: call_deferred("run")

func measure(scene: Node, label_: String, seconds: float) -> void:
	root.add_child(scene)
	current_scene=scene
	await create_timer(1,true,false,true).timeout
	if scene is CombatStage:
		scene.player1.position.x=500
		scene.player2.position.x=585
	var beginning := Time.get_ticks_usec()
	var previous := beginning
	var frame := 0
	while Time.get_ticks_usec()-beginning < seconds*1000000:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append({
			"scenario":label_,
			"frame_ms":float(now-previous)/1000,
			"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000,
			"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,
			"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576,
			"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		})
		previous=now
		frame+=1
		if scene is CombatStage:
			if frame%30==0: Input.action_press("p1_attack")
			if frame%30==1: Input.action_release("p1_attack")
	Input.action_release("p1_attack")
	scene.free()
	await process_frame
	paused=false
	Engine.time_scale=1

func run() -> void:
	root.size=Vector2i(1152,648)
	Engine.max_fps=60
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(112233)
	var game = root.get_node("GameData")
	var factory = root.get_node("CharacterFactory")
	await measure(load("res://scenes/ui/main_menu.tscn").instantiate(),"menu",4)
	for map_id in ["torneo","valle_del_fin","dimension_ecos"]:
		game.reset_match()
		game.current_mode=game.GameMode.VS_AI
		game.ai_difficulty=1
		game.player1_data=load("res://resources/characters/goku.tres")
		game.player2_data=load("res://resources/characters/naruto.tres")
		game.selected_map_id=map_id
		await measure(load(factory.get_map_scene_path(map_id)).instantiate(),map_id,6)
	var file := FileAccess.open("user://performance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"resolution":[1152,648],"renderer":RenderingServer.get_current_rendering_method(),"target_fps":60,"warmup_seconds":1,"samples":samples}, "\t"))
	file.close()
	print("PERFORMANCE_CAPTURE saved")
	quit()
