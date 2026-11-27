extends SceneTree

var failures := 0
var checks := 0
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
			var v = factory.create_character(load("res://resources/characters/vegetto.tres"))
			var rival = factory.create_character(load("res://resources/characters/%s.tres" % id))
			v.player_id = 1 if direction > 0 else 2
			world.add_child(v)
			world.add_child(rival)
			v.set_physics_process(false)
			rival.set_physics_process(false)
			v.opponent = rival
			rival.opponent = v
			v.position = Vector2(500, 300)
			rival.position = Vector2(500 + direction * 185, 300)
			v.set_facing(direction > 0)
			await sync()
			v.current_energy = 100
			v.state_machine.transition_to("Ultimate")
			var u = v.state_machine.current_state
			check(v.current_energy == 30 and not v.invulnerable, "Cost and vulnerable startup")
			check(not u._contact(), "Short blade cannot hit at full reach")
			var wall := StaticBody2D.new()
			var collider := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = Vector2(8, 200)
			collider.shape = shape
			wall.add_child(collider)
			wall.position = v.position + Vector2(direction * 90, 0)
			world.add_child(wall)
			await sync()
			u._update_blade(u.REACH, 0)
			check(not u._contact(), "Wall stops blade contact")
			wall.free()
			await sync()
			u.physics_update(0.25)
			u.physics_update(0.13)
			check(u.captured, "Estocada confirms " + id)
			if "--preview" in OS.get_cmdline_user_args() and direction == -1 and id == "goku":
				await create_timer(0.10).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://vegetto_ultimate_preview.png")
			u.physics_update(0.19)
			u.physics_update(0.13)
			check(is_equal_approx(rival.current_health, rival.data.max_health - 40), "40 total damage " + id)
			check(not rival.invulnerable and rival.process_mode != Node.PROCESS_MODE_DISABLED, "Opponent released")
			u.physics_update(0.41)
			check(v.state_machine.current_state.name == "Idle" and not v.is_transformed, "No transformation; returns Idle")
			check(v.current_energy == 30, "No energy refund")
			# Block: only the reduced opener, never the finishing slash.
			rival.is_blocked = true
			v.current_energy = 100
			var before: float = rival.current_health
			v.state_machine.transition_to("Ultimate")
			u.physics_update(0.25)
			u.physics_update(0.13)
			check(not u.captured and is_equal_approx(rival.current_health, before - 4), "Block cancels finisher")
			u.physics_update(0.41)
			rival.is_blocked = false
			# Wrong side and out of range cannot start the cinematic.
			rival.position.x = v.position.x - direction * 350
			await sync()
			v.current_energy = 100
			v.state_machine.transition_to("Ultimate")
			u.physics_update(0.25)
			u.physics_update(0.23)
			check(not u.captured, "Cannot hit behind")
			u.physics_update(0.41)
			check(v.state_machine.current_state.name == "Idle", "Miss recovers")
			# Interruption and external scene removal both restore ownership.
			rival.position.x = v.position.x + direction * 185
			await sync()
			v.current_energy = 100
			v.state_machine.transition_to("Ultimate")
			u.physics_update(0.25)
			u.physics_update(0.13)
			v.state_machine.transition_to("Idle")
			check(not rival.invulnerable and rival.process_mode != Node.PROCESS_MODE_DISABLED, "Interrupted capture releases")
			v.current_energy = 100
			v.state_machine.transition_to("Ultimate")
			u.physics_update(0.25)
			u.physics_update(0.13)
			v.free()
			check(not rival.invulnerable and rival.process_mode != Node.PROCESS_MODE_DISABLED, "Freed attacker releases")
			rival.free()
	print("VEGETTO ULTIMATE checks=%d failures=%d" % [checks, failures])
	quit(failures)

