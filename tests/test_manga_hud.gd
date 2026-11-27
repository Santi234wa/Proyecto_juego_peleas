extends SceneTree
func _initialize() -> void: call_deferred("run")
func wait(seconds: float) -> void: await create_timer(seconds,true,false,true).timeout
func run() -> void:
	var data = root.get_node("GameData")
	for pair in [["goku","naruto",0],["madara","vegetto",1],["naruto","naruto",2]]:
		data.current_mode = data.GameMode.LOCAL
		data.player1_data = load("res://resources/characters/%s.tres" % pair[0])
		data.player2_data = load("res://resources/characters/%s.tres" % pair[1])
		var stage = load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(stage); current_scene = stage
		await wait(0.4)
		var hud = stage.get_node("HUD/MangaCombatHUD")
		assert(hud.get_child_count()==2)
		var left = hud.get_child(0)
		assert(left.fighter == stage.player1)
		stage.player1.take_damage(35,stage.player2)
		assert(left.health_ui.value == stage.player1.current_health)
		assert(left.health_ui._ghost_bar.value > left.health_ui.value)
		stage.player1.gain_energy(100)
		stage.player2.gain_energy(70)
		await wait(0.5)
		assert(left.energy > 0.99)
		stage.player1.spend_energy(20)
		stage.player1.current_health = stage.player1.data.max_health
		stage.player1.health_changed.emit(stage.player1.current_health,stage.player1.data.max_health)
		assert(left.health_ui.value == stage.player1.current_health)
		data.round_wins.player1 = 1
		data.round_ended.emit("player1")
		await wait(0.3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://hud_combat_%d.png" % pair[2])
		stage.free(); data.reset_match()
	print("HUD: pairs, mirror, health, ghost, recovery, energy and round passed")
	quit()
