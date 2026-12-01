extends SceneTree
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)
func wait(seconds: float) -> void: await create_timer(seconds,true,false,true).timeout
func arm(fighter: Node) -> void:
	var input=root.get_node("InputManager")
	fighter.state_machine.transition_to("Idle")
	fighter.perfect_guard_cooldown=0
	input.trigger_ai_action(fighter.player_id,"block")
	input.set_ai_action_held(fighter.player_id,"block",true)
	fighter.state_machine.transition_to("Blocking")
func run() -> void:
	var data=root.get_node("GameData")
	var input=root.get_node("InputManager")
	data.current_mode=data.GameMode.LOCAL
	for id in ["goku","naruto","madara","vegetto"]:
		for side in [1,2]:
			data.player1_data=load("res://resources/characters/%s.tres"%(id if side==1 else "naruto"))
			data.player2_data=load("res://resources/characters/%s.tres"%(id if side==2 else "naruto"))
			var stage=load("res://scenes/maps/dimension_ecos.tscn").instantiate()
			root.add_child(stage)
			current_scene=stage
			await wait(0.25)
			var defender=stage.player1 if side==1 else stage.player2
			var attacker=stage.player2 if side==1 else stage.player1
			defender.set_physics_process(false)
			defender.state_machine.transition_to("Walk")
			var block_action: String=input.ACTIONS[side]["block"]
			Input.action_press(block_action)
			defender.state_machine.transition_to("Blocking")
			check(defender.perfect_guard_remaining>0,"Human mapped block press arms window")
			var guard_sprite=defender.get_node("AnimatedSprite2D")
			check(not guard_sprite.is_playing(),"Guard freezes pose after moving")
			check("walk" not in str(guard_sprite.animation) and "run" not in str(guard_sprite.animation),"Guard leaves locomotion animation")
			check(is_instance_valid(defender.state_machine.current_state.shield),"All fighters display shield")
			defender.state_machine.transition_to("Idle")
			defender.perfect_guard_cooldown=0
			await physics_frame
			await physics_frame
			defender.state_machine.transition_to("Blocking")
			check(defender.perfect_guard_remaining==0,"Already-held human block does not rearm")
			Input.action_release(block_action)
			for fighter in [defender,attacker]:
				fighter.set_physics_process(false)
				input.set_player_ai(fighter.player_id,true)
				fighter.get_node("EnemyAI").enabled=false
				fighter.get_node("EnemyAI").set_physics_process(false)
			defender.set_facing(side==1)
			arm(defender)
			check(defender.perfect_guard_remaining>0,"Fresh guard press arms window")
			var hp: float=defender.current_health
			var ki: float=defender.current_energy
			var attack_ki: float=attacker.current_energy
			var hitbox=attacker.get_node("Hitbox")
			var hurtbox=defender.get_node("Hurtbox")
			hitbox.activate(20)
			hitbox.knockback_vector=Vector2(200,0)
			hitbox._on_area_entered(hurtbox)
			check(defender.current_health==hp,"Perfect guard prevents melee damage")
			check(defender.current_energy==ki+10,"Defender gains ten Ki")
			check(attacker.current_energy==attack_ki,"Parried attacker gains no hit Ki")
			check(defender.velocity.x==0,"Perfect guard prevents pushback")
			hitbox._on_area_entered(hurtbox)
			check(defender.current_energy==ki+10,"Same swing cannot reward twice")
			hitbox.deactivate()
			if id=="goku" and side==1:
				attacker.position.x=defender.position.x+150
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://perfect_guard.png")
			input.trigger_ai_action(side,"attack")
			defender.state_machine.current_state.physics_update(0.01)
			check(defender.state_machine.current_state.name=="Attack","Immediate counter from held block")
			defender.state_machine.transition_to("Idle")
			input.trigger_ai_action(side,"block")
			defender.state_machine.transition_to("Blocking")
			check(defender.perfect_guard_remaining==0,"Rapid tapping cannot bypass cooldown")
			arm(defender)
			defender._physics_process(0.15)
			check(defender.perfect_guard_remaining==0,"Window expires")
			hitbox.activate(20)
			hitbox._on_area_entered(hurtbox)
			check(defender.current_health==hp-10,"Late guard uses existing 50 percent damage")
			hitbox.deactivate()
			arm(defender)
			defender.set_facing(side!=1)
			check(not defender.try_perfect_guard(attacker),"Cannot precision guard behind")
			defender.set_facing(side==1)
			attacker.gain_energy(100)
			attacker.state_machine.transition_to("Ultimate")
			check(not defender.try_perfect_guard(attacker),"Ultimate excluded")
			attacker.state_machine.transition_to("Idle")
			arm(defender)
			paused=true
			var window: float=defender.perfect_guard_remaining
			await wait(0.18)
			check(defender.perfect_guard_remaining==window,"Pause preserves guard window")
			paused=false
			# Direct special/ultimate damage never goes through the melee parry path.
			var before: float=defender.current_health
			defender.take_damage(10,attacker)
			check(defender.current_health==before-5,"Direct damage retains normal block")
			stage.free()
			input.set_player_ai(1,false)
			input.set_player_ai(2,false)
			Engine.time_scale=1
	print("PERFECT GUARD failures: ",failures)
	quit(1 if failures else 0)
