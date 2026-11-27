extends SceneTree

var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func sync() -> void:
	await physics_frame
	await physics_frame
func run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var factory := root.get_node("CharacterFactory")
	for direction in [-1, 1]:
		for id in ["goku", "naruto", "madara", "vegetto"]:
			var m = factory.create_character(load("res://resources/characters/madara.tres"))
			var rival = factory.create_character(load("res://resources/characters/%s.tres" % id))
			m.player_id = 1 if direction > 0 else 2
			world.add_child(m)
			world.add_child(rival)
			m.set_physics_process(false)
			rival.set_physics_process(false)
			m.position = Vector2(500, 340)
			rival.position = Vector2(500 + direction * 190, 340)
			m.opponent = rival
			m.set_facing(direction > 0)
			await sync()
			m.current_energy = 100
			m.state_machine.transition_to("Ultimate")
			var u = m.state_machine.current_state
			check(m.current_energy == 30 and not m.invulnerable, "Costs 70 Ki, vulnerable startup")
			u.physics_update(0.47)
			check(rival.current_health == rival.data.max_health, "Startup does not damage")
			u.physics_update(0.25)
			check(is_equal_approx(rival.current_health, rival.data.max_health - 40), "Sweep hits " + id)
			if "--preview" in OS.get_cmdline_user_args() and direction == 1 and id == "goku":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://madara_ultimate_preview.png")
			u.physics_update(0.1)
			check(is_equal_approx(rival.current_health, rival.data.max_health - 40), "No duplicate damage")
			u.physics_update(0.6)
			check(m.state_machine.current_state.name == "Idle" and not m.is_transformed, "No forced transformation, restores control")
			check(not rival.invulnerable and rival.process_mode != Node.PROCESS_MODE_DISABLED, "Opponent never captured")
			# Block and interruption.
			rival.is_blocked = true
			m.current_energy = 100
			var before: float = rival.current_health
			m.state_machine.transition_to("Ultimate")
			u.physics_update(0.79)
			check(is_equal_approx(rival.current_health, before - 20), "Blocking halves damage")
			m.state_machine.transition_to("Idle")
			rival.is_blocked = false
			m.current_energy = 100
			m.state_machine.transition_to("Ultimate")
			m.take_damage(1, rival)
			check(m.state_machine.current_state.name == "Hurt" and not u._active, "Startup can be interrupted")
			m.state_machine.transition_to("Idle")
			# A solid obstacle prevents the sweep from connecting.
			var wall := StaticBody2D.new()
			var collider := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(10, 400)
			collider.shape = box
			wall.add_child(collider)
			wall.position = m.position + Vector2(direction * 100, 0)
			world.add_child(wall)
			await sync()
			m.current_energy = 100
			m.state_machine.transition_to("Ultimate")
			u.physics_update(0.79)
			check(not u.struck, "Walls prevent contact")
			wall.free()
			m.state_machine.transition_to("Idle")
			await sync()
			m.finish_transform()
			m.current_energy = 100
			rival.current_health = rival.data.max_health
			m.state_machine.transition_to("Ultimate")
			u.physics_update(0.79)
			check(m.is_transformed and is_equal_approx(rival.current_health, rival.data.max_health - 40), "Sharingan keeps fixed ultimate damage")
			u.physics_update(0.56)
			check(m.current_energy == 30, "Keeps the unspent 30 Ki after Sharingan ultimate")
			m.end_transformation()
			for offset in [Vector2(direction * 500, 0), Vector2(-direction * 190, 0), Vector2(direction * 190, -400)]:
				rival.position = m.position + offset
				await sync()
				m.current_energy = 100
				m.state_machine.transition_to("Ultimate")
				u.physics_update(0.79)
				check(not u.struck, "Cannot hit outside blade area")
				u.physics_update(0.56)
				check(m.state_machine.current_state.name == "Idle", "Miss recovery ends")
			m.free()
			rival.free()
	print("MADARA ULTIMATE checks=%d failures=%d" % [checks, failures])
	quit(failures)

