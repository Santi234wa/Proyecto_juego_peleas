extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var factory := root.get_node("CharacterFactory")
	for direction in [-1, 1]:
		for transformed in [false, true]:
			var g = factory.create_character(load("res://resources/characters/goku.tres"))
			var n = factory.create_character(load("res://resources/characters/naruto.tres"))
			g.player_id = 1 if direction > 0 else 2
			world.add_child(g)
			world.add_child(n)
			g.set_physics_process(false)
			n.set_physics_process(false)
			g.opponent = n
			n.opponent = g
			g.position = Vector2(500, 300)
			n.position = Vector2(500 + direction * 90, 300)
			g.is_facing_right = direction > 0
			if transformed:
				g.finish_transform()
			g.current_energy = 100
			await physics_frame
			await physics_frame
			g.state_machine.transition_to("Ultimate")
			var u = g.state_machine.current_state
			check(g.current_energy == 30, "Consumes full bar")
			check(u._contact(), "Contact works both directions")
			var wall := StaticBody2D.new()
			var collider := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(8, 300)
			collider.shape = box
			wall.add_child(collider)
			wall.position = Vector2(500 + direction * 45, 300)
			world.add_child(wall)
			await physics_frame
			await physics_frame
			check(not u._contact(), "Wall prevents confirmation")
			wall.free()
			await physics_frame
			u._confirm()
			check(u.captured, "Confirmed contact captures")
			u.physics_update(0.23)
			u.physics_update(0.11)
			u.physics_update(0.49)
			u.physics_update(0.10)
			if "--preview" in OS.get_cmdline_user_args() and direction == 1 and not transformed:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://goku_sheet_ultimate_preview.png")
			u.physics_update(0.56)
			check(is_equal_approx(n.current_health, n.data.max_health - 40.0), "Total damage remains 40")
			check(not n.invulnerable and n.process_mode != Node.PROCESS_MODE_DISABLED, "Releases opponent")
			check(g.state_machine.current_state.name == "Idle", "Returns control")
			check(g.is_transformed == transformed, "Preserves original form")
			n.position.x = g.position.x - direction * 300
			await physics_frame
			await physics_frame
			check(not u._contact(), "Cannot hit behind or at long distance")
			g.current_energy = 100
			g.state_machine.transition_to("Ultimate")
			u.physics_update(0.13)
			u.physics_update(0.21)
			u.physics_update(0.39)
			check(g.state_machine.current_state.name == "Idle", "Miss recovers without capture")
			g.current_energy = 100
			g.state_machine.transition_to("Ultimate")
			n.is_blocked = true
			u._confirm()
			check(not u.captured and u.phase == u.Phase.RECOVERY, "Block prevents cinematic")
			g.state_machine.transition_to("Idle")
			n.is_blocked = false
			g.current_energy = 100
			g.state_machine.transition_to("Ultimate")
			u._confirm()
			g.state_machine.transition_to("KO")
			check(not n.invulnerable and n.process_mode != Node.PROCESS_MODE_DISABLED, "Interrupted cinematic releases opponent")
			g.free()
			n.free()
	print("GOKU ULTIMATE failures=", failures)
	quit(failures)
