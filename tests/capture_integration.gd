extends SceneTree
func _initialize() -> void: call_deferred("run")
func shot(label: String) -> void:
	for i in range(120 if label=="victory" else 30): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://integration_"+label+".png")
func run() -> void:
	root.size=Vector2i(1152,648)
	var data=root.get_node("GameData")
	data.player1_data=load("res://resources/characters/goku.tres")
	data.player2_data=load("res://resources/characters/naruto.tres")
	for id in ["main_menu","character_select","map_select","shop"]:
		var ui=load("res://scenes/ui/%s.tscn"%id).instantiate()
		root.add_child(ui)
		current_scene=ui
		await shot(id)
		ui.free()
	data.current_mode=data.GameMode.VS_AI
	data.reset_match()
	var stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
	root.add_child(stage)
	current_scene=stage
	await shot("combat")
	var menu=stage.get_node("PauseMenu")
	menu._open()
	await menu.motion.finished
	await shot("pause")
	menu._activate("resume")
	await menu.motion.finished
	data.report_round_winner("player1")
	data.report_round_winner("player1")
	await shot("victory")
	print("PRESENTATION captured")
	quit()
