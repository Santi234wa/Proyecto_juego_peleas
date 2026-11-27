extends SceneTree

var failures := 0
func _initialize() -> void: call_deferred("run")
func wait(seconds: float) -> void:
	await create_timer(seconds,true,false,true).timeout
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var data = root.get_node("GameData")
	data.player1_data = load("res://resources/characters/goku.tres")
	data.player2_data = load("res://resources/characters/naruto.tres")
	for mode in [data.GameMode.LOCAL,data.GameMode.VS_AI,data.GameMode.TRAINING]:
		data.current_mode = mode
		data.reset_match()
		var stage = load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(stage)
		current_scene = stage
		await wait(0.5)
		var hud = stage.get_node("HUD/MangaCombatHUD")
		var left = hud.get_child(0)
		check(hud.get_child_count()==2,"Both fighters bound")
		check(left.ultimate_status()==("ready" if mode==data.GameMode.TRAINING else "unavailable"),"Ultimate initial state")
		var menu = stage.get_node("PauseMenu")
		menu._open()
		await menu.motion.finished
		var time_before: float = hud.timer._time_remaining
		var pos_before: Vector2 = stage.player2.position
		await wait(0.2)
		check(paused and time_before==hud.timer._time_remaining and pos_before==stage.player2.position,"Timer and opponent freeze")
		menu._activate("resume")
		await menu.motion.finished
		check(not paused,"Resume")
		stage.player1.gain_energy(100)
		await wait(0.25)
		if mode != data.GameMode.TRAINING:
			check(stage.player1.begin_transform(),"Begin transformation")
			stage.player1.finish_transform()
			await wait(0.3)
			check(left.energy<1.0 and absf(left.energy-stage.player1.current_energy/100.0)<0.03,"Transformed Ki drains in HUD")
			stage.player1.end_transformation()
		stage.player1.gain_energy(100)
		stage.player1.state_machine.transition_to("Ultimate")
		check(left.ultimate_status()=="active","Ultimate active indicator")
		check(stage.player1.current_energy==(100 if mode==data.GameMode.TRAINING else 30),"Ultimate cost unchanged")
		await wait(0.12)
		stage.player1.state_machine.transition_to("Idle")
		stage.player1.invulnerable = false
		if mode != data.GameMode.TRAINING:
			stage.player1.take_damage(stage.player1.data.max_health*0.9,stage.player2)
			await wait(0.15)
			check(left.health_ui.value==stage.player1.current_health,"Critical health follows fighter")
			check(left.ultimate_status()=="unavailable","No ready indicator during hurt / low Ki")
			if mode==data.GameMode.LOCAL:
				hud.timer._time_remaining=9
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://hud_critical.png")
				root.size=Vector2i(960,540)
				await wait(0.2)
				check(hud.position.x>=0 and hud.scale.x*1152<=root.get_visible_rect().size.x+1,"HUD fits resized viewport")
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://hud_960.png")
				root.size=Vector2i(1152,648)
		else:
			check(hud.timer._timer_label.text=="∞","Training timer")
		stage.free()
		Engine.time_scale=1.0
		paused=false
	# Chapter 1 assigns paths after _ready; ensure binding and cinematic visibility.
	data.current_mode=data.GameMode.STORY
	data.player2_data=load("res://resources/characters/dummy.tres")
	var story=load("res://scenes/story/story_stage.tscn").instantiate()
	root.add_child(story)
	current_scene=story
	await wait(0.4)
	var story_hud=story.get_node("CombatHUD/MangaCombatHUD")
	check(story_hud.get_child_count()==2,"Story delayed paths bound")
	check(not story.combat_hud.visible,"HUD stays hidden in intro")
	story._start_combat_phase()
	await wait(0.5)
	check(story.combat_hud.visible,"Story combat shows HUD")
	story.dummy_instance.take_damage(10,story.goku_instance)
	check(story_hud.get_child(1).health_ui.value==story.dummy_instance.current_health,"Story dummy health")
	story.free()
	# Real round result and victory UI, using the existing match flow.
	data.current_mode=data.GameMode.LOCAL
	data.player2_data=load("res://resources/characters/naruto.tres")
	data.reset_match()
	var final_stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
	root.add_child(final_stage)
	current_scene=final_stage
	await wait(0.3)
	final_stage.player1.current_health=0
	final_stage.player1.health_changed.emit(0,final_stage.player1.data.max_health)
	check(final_stage.get_node("HUD/MangaCombatHUD").get_child(0).health_ui.value==0,"Zero health is empty")
	data.report_round_winner("player1")
	check(data.round_wins.player1==1,"Round increments")
	data.report_round_winner("player1")
	await wait(0.3)
	check(root.has_node("VictoryScreenLayer"),"Match end opens victory")
	if root.has_node("VictoryScreenLayer"): root.get_node("VictoryScreenLayer").free()
	final_stage.free()
	paused=false
	Engine.time_scale=1.0
	data.reset_match()
	print("HUD integration failures: ",failures)
	quit(1 if failures else 0)
