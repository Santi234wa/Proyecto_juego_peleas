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
		for player in [1, 2]:
			var fighter = factory.create_character(load("res://resources/characters/%s.tres" % id))
			fighter.player_id = player
			root.add_child(fighter)
			fighter.set_physics_process(false)
			var machine = fighter.state_machine
			check(machine.has_node("Dash"), id + " registers Dash")
			for direction in [-1, 1]:
				fighter._dash_tap_direction = 0
				check(not fighter._register_dash_tap(direction), id + " first tap does not dash")
				check(fighter._register_dash_tap(direction), id + " second matching tap dashes")
				check(not fighter._register_dash_tap(direction), id + " consumes the pair of taps")
				fighter._dash_tap_remaining = 0.0
				check(not fighter._register_dash_tap(direction), id + " expired tap does not dash")
				check(not fighter._register_dash_tap(-direction), id + " opposite tap does not dash")
				for transformed in [false, true]:
					fighter.is_transformed = transformed
					fighter.dash_direction = direction
					var sprite = fighter.get_node("AnimatedSprite2D")
					var original_speed: float = sprite.speed_scale
					machine.transition_to("Dash")
					check(fighter.velocity.x * direction > 0.0, id + " moves in requested direction")
					check(not fighter.invulnerable, id + " dash grants no invulnerability")
					machine.physics_update(0.17)
					check(machine.current_state.name == "Idle", id + " dash ends on time")
					check(fighter.dash_cooldown > 0.0, id + " recovery prevents repetition")
					check(is_equal_approx(sprite.speed_scale, original_speed), id + " restores animation speed")
			fighter.is_transformed = false
			machine.transition_to("Dash")
			var before: float = fighter.current_health
			fighter.take_damage(1.0)
			check(fighter.current_health < before and machine.current_state.name == "Hurt", id + " damage interrupts dash")
			fighter.free()
	print("DASH failures=%d" % failures)
	quit(failures)
