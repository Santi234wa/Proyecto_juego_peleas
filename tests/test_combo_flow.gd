extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var factory := root.get_node("CharacterFactory")
	for id in ["goku", "goku_echo", "naruto", "madara", "vegetto"]:
		for transformed in [false, true]:
			var fighter = factory.create_character(load("res://resources/characters/%s.tres" % id))
			root.add_child(fighter)
			fighter.set_physics_process(false)
			fighter.is_transformed = transformed
			var machine = fighter.get_node("StateMachine")
			machine.transition_to("Attack")
			var attack = machine.current_state
			var specialized: bool = id in ["madara", "vegetto"]
			var first: int = 1 if specialized else 0
			var buffer: String = "_buffered_next_attack" if specialized else "_buffered"
			var active_end: String = "_step_active_end" if specialized else "_active_end"
			var duration: String = "_step_duration" if specialized else "_total_duration"
			check(attack.combo_step == first, id + " starts with first punch")
			for step in 2:
				attack.set(buffer, true)
				attack.physics_update(float(attack.get(active_end)) + 0.045)
				check(attack.combo_step == first + step + 1, id + " chains before full recovery")
				if id in ["goku","goku_echo"]:
					var sprite=fighter.get_node("AnimatedSprite2D")
					var expected=("ssj_" if transformed else "")+("punch_2" if step==0 else "kick")
					check(str(sprite.animation)==expected,"Goku plays supplied second punch and kick")
					check("imported_animations" in sprite.sprite_frames.get_frame_texture(expected,0).resource_path,"Combo uses new GIF frames")
			attack.set(buffer, true)
			attack.physics_update(float(attack.get(active_end)) + 0.045)
			check(machine.current_state == attack, id + " kick keeps recovery")
			attack.physics_update(float(attack.get(duration)))
			check(machine.current_state.name == "Idle", id + " kick ends chain even with buffered input")
			machine.transition_to("Attack")
			check(attack.combo_step == first, id + " starts a fresh combo after kick")
			fighter.is_transformed = false
			fighter.take_damage(1.0)
			var hurt = machine.current_state
			hurt._timer = 0.01
			fighter.take_damage(1.0)
			check(hurt._timer > 0.01, id + " fresh hit refreshes hitstun")
			fighter.free()
	print("COMBO_FLOW failures=%d" % failures)
	quit(failures)
