extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ", label)

func run() -> void:
	var game = root.get_node("GameData")
	game.current_mode = game.GameMode.LOCAL
	for id in ["goku", "naruto", "madara", "vegetto"]:
		game.player1_data = load("res://resources/characters/goku.tres")
		game.player2_data = load("res://resources/characters/%s.tres" % id)
		var stage: CombatStage = load("res://scenes/maps/test_map.tscn").instantiate()
		root.add_child(stage)
		current_scene = stage
		var attacker := stage.player1
		var defender := stage.player2
		var hitbox := attacker.get_node("Hitbox") as Hitbox
		var target := defender.get_node("Hurtbox") as Hurtbox
		defender.state_machine.transition_to("Attack")
		var attack := defender.state_machine.current_state as AttackState
		check(not attack.whiff_recovery, id + " startup safe")
		for frame in 32:
			await physics_frame
			if attack.whiff_recovery:
				break
		check(attack.whiff_recovery and defender.state_machine.current_state == attack, id + " missed attack enters recovery")
		attacker.state_machine.transition_to("Attack")
		var before := defender.current_health
		hitbox.activate(10)
		hitbox._on_area_entered(target)
		hitbox._on_area_entered(target)
		check(attacker.current_energy == attacker.data.energy_on_hit_dealt + Hitbox.PUNISH_KI, id + " single Ki reward")
		check(defender.current_health == before - 10, id + " regular damage")
		attacker.state_machine.transition_to("Idle")
		defender.state_machine.transition_to("Attack")
		check(not attack.whiff_recovery, id + " subsequent attack starts clean")
		var their_box := defender.get_node("Hitbox") as Hitbox
		for frame in 32:
			await physics_frame
			if their_box.monitoring:
				their_box._on_area_entered(attacker.get_node("Hurtbox"))
				break
		while defender.state_machine.current_state == attack:
			await physics_frame
			check(not attack.whiff_recovery, id + " connected attack is safe from punish bonus")
		stage.free()
		await process_frame
	print("PUNISH failures=", failures)
	quit(failures)
