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
		for sage in [false, true]:
			for id in ["goku", "naruto", "madara", "vegetto"]:
				var n = factory.create_character(load("res://resources/characters/naruto.tres"))
				var r = factory.create_character(load("res://resources/characters/%s.tres" % id))
				n.player_id = 1 if direction > 0 else 2
				world.add_child(n)
				world.add_child(r)
				check(n.player_id == (1 if direction > 0 else 2), "Naruto preserves assigned player at spawn")
				n.set_physics_process(false)
				r.set_physics_process(false)
				n.opponent = r
				n.position = Vector2(500, 340)
				r.position = Vector2(500 + direction * 90, 340)
				n.set_facing(direction > 0)
				if sage:
					n.finish_transform()
				await sync()
				n.current_energy = 100
				n.state_machine.transition_to("Ultimate")
				var u = n.state_machine.current_state
				check(n.current_energy == 30 and not n.invulnerable, "Cost and startup")
				check(is_instance_valid(u.art) and not n.get_node("AnimatedSprite2D").visible, "Uploaded sheet replaces body in both forms")
				u.physics_update(0.15)
				u.physics_update(0.1)
				check(u.captured and u.clones.size() == 2, "Valid hit creates two clones")
				if "--preview" in OS.get_cmdline_user_args() and direction == 1 and not sage and id == "goku":
					await create_timer(0.12).timeout
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("user://naruto_clones_preview.png")
				u.physics_update(0.25)
				u.physics_update(0.27)
				u.physics_update(0.16)
				check(not u.rasengan.visible, "Only one Rasengan while charging")
				if "--preview" in OS.get_cmdline_user_args() and direction == 1 and not sage and id == "goku":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("user://naruto_rasengan_preview.png")
				u.physics_update(0.17)
				u.physics_update(0.19)
				check(not u.rasengan.visible, "Base impact uses the sheet explosion")
				if "--preview" in OS.get_cmdline_user_args() and direction == 1 and not sage and id == "goku":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("user://naruto_impact_preview.png")
				check(is_equal_approx(r.current_health, r.data.max_health - 40), "Total 40 damage " + id)
				check(not r.invulnerable and r.process_mode != Node.PROCESS_MODE_DISABLED, "Releases opponent")
				u.physics_update(0.39)
				check(n.get_node("AnimatedSprite2D").visible, "Original sprite restored")
				check(n.state_machine.current_state.name == "Idle" and n.is_transformed == sage, "Restores control and preserves form during sequence")
				check(n.current_energy == 30, "No energy refund")
				var wall := StaticBody2D.new()
				var collider := CollisionShape2D.new()
				var box := RectangleShape2D.new()
				box.size = Vector2(8, 300)
				collider.shape = box
				wall.add_child(collider)
				wall.position = (n.position + r.position) * 0.5
				world.add_child(wall)
				await sync()
				check(not u._contact(), "Wall prevents contact")
				wall.free()
				await sync()
				# Block, whiff, interruption, low health during clone hit.
				r.is_blocked = true
				n.current_energy = 100
				n.state_machine.transition_to("Ultimate")
				u._confirm()
				check(not u.captured and u.clones.is_empty(), "Block prevents clones")
				n.state_machine.transition_to("Idle")
				r.is_blocked = false
				r.position.x = n.position.x - direction * 350
				await sync()
				n.current_energy = 100
				n.state_machine.transition_to("Ultimate")
				u.physics_update(0.15)
				u.physics_update(0.19)
				u.physics_update(0.39)
				check(n.state_machine.current_state.name == "Idle" and not u.captured, "Miss recovery")
				n.current_energy = 100
				n.state_machine.transition_to("Ultimate")
				u._confirm()
				n.state_machine.transition_to("Idle")
				check(not r.invulnerable and r.process_mode != Node.PROCESS_MODE_DISABLED, "Interruption releases")
				r.current_health = 10
				n.current_energy = 100
				n.state_machine.transition_to("Ultimate")
				u._confirm()
				u.physics_update(0.25)
				check(r.current_health == 0 and not u.captured, "KO during clones aborts capture")
				check(r.process_mode != Node.PROCESS_MODE_DISABLED and not r.invulnerable, "KO remains unlocked")
				n.free()
				r.free()
	print("NARUTO ULTIMATE checks=%d failures=%d" % [checks, failures])
	quit(failures)

