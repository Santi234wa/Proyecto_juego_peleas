extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func wait(seconds: float) -> void: await create_timer(seconds,true,false,true).timeout
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)
func run() -> void:
	var data=root.get_node("GameData")
	var input=root.get_node("InputManager")
	data.current_mode=data.GameMode.TRAINING
	set_meta("ecos_training_mode",0)
	for id in ["goku","naruto","madara","vegetto"]:
		data.player1_data=load("res://resources/characters/%s.tres" % id)
		data.player2_data=load("res://resources/characters/naruto.tres")
		var stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(stage)
		current_scene=stage
		await wait(0.5)
		var lab=stage.get_node("TrainingLab")
		check(lab.dummy_mode==0,"Default stationary dummy")
		for hit in range(3):
			stage.player2.take_damage(10,stage.player1)
			await wait(0.07)
		check(lab.hits==3 and lab.chain_damage==30 and lab.goals[0],"Three hit chain with real damage signal")
		check(stage.player2.current_health==stage.player2.data.max_health,"Infinite life remains")
		stage.player2.invulnerable=true
		stage.player2.take_damage(20,stage.player1)
		check(lab.hits==3,"Invulnerability does not count false hit")
		stage.player2.invulnerable=false
		paused=true
		var remaining: float=lab.chain_time
		await wait(0.2)
		check(lab.chain_time==remaining,"Lab chain clock pauses")
		paused=false
		await wait(1.0)
		stage.player2.take_damage(7,stage.player1)
		check(lab.hits==1 and lab.chain_damage==7 and lab.best_hits==3,"Chain expires and record persists")
		await wait(0.6)
		lab.set_dummy_mode(1)
		await wait(0.25)
		check(stage.player2.is_blocked,"Guard actually blocks")
		stage.player2.take_damage(10,stage.player1)
		check(lab.blocked_hits==1 and lab.last_damage==5,"Guard observes reduced damage separately")
		lab.set_dummy_mode(2)
		check(stage.player2.get_node("EnemyAI").enabled,"AI enabled")
		lab.set_dummy_mode(3)
		check(not input.is_player_ai(2),"Human P2 restored")
		lab.set_dummy_mode(0)
		var key=InputEventAction.new()
		key.action="p1_attack"
		key.pressed=true
		lab._input(key)
		check(lab.history[0]=="GOLPE","Mapped input history")
		if not stage.player1.data.transform_name.is_empty():
			stage.player1.finish_transform()
			check(lab.goals[1],"Transformation goal")
			stage.player1.end_transformation()
		else:
			stage.player1.is_blocked=true
			stage.player1.take_damage(10,stage.player2)
			check(lab.goals[1],"Guard goal for fighter without transformation")
			stage.player1.is_blocked=false
		stage.player1.state_machine.transition_to("Ultimate")
		await wait(0.1)
		check(lab.goals[2],"Ultimate goal")
		stage.player1.state_machine.transition_to("Idle")
		stage.player1.state_machine.transition_to("Special")
		await wait(0.1)
		check(lab.goals[3],"Special goal")
		stage.player1.state_machine.transition_to("Idle")
		stage.player1.invulnerable=false
		stage.player1.perfect_guard_cooldown=0
		stage.player1.set_facing(stage.player2.global_position.x>stage.player1.global_position.x)
		Input.action_press("p1_block")
		stage.player1.state_machine.transition_to("Blocking")
		var rival_hitbox=stage.player2.get_node("Hitbox")
		rival_hitbox.activate(10)
		rival_hitbox._on_area_entered(stage.player1.get_node("Hurtbox"))
		rival_hitbox.deactivate()
		Input.action_release("p1_block")
		check(lab.goals[4] and lab.perfect_guards==1,"Perfect guard training goal")
		stage.player1.state_machine.transition_to("Idle")
		if id=="goku":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://training_lab.png")
		lab.clear_stats()
		check(lab.best_hits==0 and lab.history.is_empty() and not lab.goals[0],"Clear stats")
		stage.free()
		check(not input.is_player_ai(2),"No virtual input leaks after leaving")
		Engine.time_scale=1
	# Restart from an ultimate, checking deferred scene replacement and mode retention.
	var restart_stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
	root.add_child(restart_stage)
	current_scene=restart_stage
	await wait(0.2)
	restart_stage.get_node("TrainingLab").set_dummy_mode(1)
	restart_stage.player1.state_machine.transition_to("Ultimate")
	var reset_event:=InputEventKey.new()
	reset_event.keycode=KEY_F3
	reset_event.pressed=true
	restart_stage.get_node("TrainingLab")._input(reset_event)
	await wait(0.6)
	check(is_instance_valid(current_scene) and current_scene!=restart_stage,"Practice restarts safely")
	check(current_scene.get_node("TrainingLab").dummy_mode==1,"Dummy preference survives restart")
	check(not paused and Engine.time_scale==1,"Restart restores time")
	current_scene.free()
	data.current_mode=data.GameMode.LOCAL
	var local_stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
	root.add_child(local_stage)
	current_scene=local_stage
	await wait(0.2)
	check(not local_stage.has_node("TrainingLab"),"Local match unaffected")
	local_stage.free()
	print("TRAINING LAB failures: ",failures)
	quit(1 if failures else 0)
