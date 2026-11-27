extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var data = root.get_node("GameData")
	var factory = root.get_node("CharacterFactory")
	data.current_mode = data.GameMode.TRAINING
	data.player1_data = null
	data.player2_data = null
	for id in ["goku", "naruto", "madara", "vegetto"]:
		var fighter = factory.create_character(load("res://resources/characters/%s.tres" % id))
		root.add_child(fighter)
		fighter.set_physics_process(false)
		assert(fighter.current_energy == fighter.data.max_energy)
		fighter.take_damage(999)
		assert(fighter.current_health == fighter.data.max_health)
		assert(fighter.state_machine.current_state.name == "Hurt")
		assert(fighter.spend_energy(20) and fighter.current_energy == fighter.data.max_energy)
		assert(fighter.begin_ultimate() and fighter.current_energy == fighter.data.max_energy)
		fighter.invulnerable = false
		data.current_mode = data.GameMode.LOCAL
		fighter.take_damage(10)
		assert(fighter.current_health < fighter.data.max_health)
		data.current_mode = data.GameMode.TRAINING
		fighter.free()
	var timer = load("res://scripts/ui/round_timer_ui.gd").new()
	root.add_child(timer)
	timer._process(200)
	assert(not timer.is_timer_active and timer._timer_label.text == "∞")
	data.report_round_winner("player1")
	assert(data.round_wins.player1 == 0)
	print("TRAINING checks passed")
	quit()
