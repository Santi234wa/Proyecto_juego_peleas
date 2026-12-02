extends SceneTree

var failures := 0
var arena: CombatStage

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, title: String) -> void:
	print("PASS " if ok else "FAIL ", title)
	if not ok:
		failures += 1

func spawn() -> void:
	arena = load("res://scenes/maps/test_map.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena

func run() -> void:
	var game = root.get_node("GameData")
	var saves = root.get_node("SaveManager")
	saves.save_path = "user://rival_test_%d.cfg" % Time.get_ticks_usec()
	game.current_mode = game.GameMode.VS_AI
	game.player1_data = load("res://resources/characters/goku.tres")
	game.player2_data = load("res://resources/characters/naruto.tres")
	game.reset_match()
	spawn()
	check(arena.player1.current_health == 154 and arena.player2.current_health == 140, "Durability follows fighter data")
	for i in 7:
		arena.player1.state_machine.transition_to("Attack")
		arena.player1.state_machine.transition_to("Idle")
	var melee: float = game.rival_memory.tendency("Attack")
	check(melee > 0.45, "Observed melee changes rival profile")
	arena.player1.gain_energy(36)
	arena.player2.gain_energy(68)
	game.report_round_winner("player2")
	arena.free()
	spawn()
	check(arena.player1.current_energy == 36 and arena.player2.current_energy == 68, "Loser and winner keep separate Ki")
	check(is_equal_approx(game.rival_memory.tendency("Attack"), melee), "Learning survives round reload")
	var ai = arena.player2.get_node("EnemyAI")
	var first_interval: float = ai._reaction_interval()
	game.report_round_winner("player2")
	arena.free()
	root.get_node("VictoryScreenLayer").free()
	game.reset_match()
	spawn()
	check(arena.player1.current_energy == 0 and arena.player2.current_energy == 0, "Fresh match resets both meters")
	check(game.rival_memory.matches == 1 and is_equal_approx(game.rival_memory.tendency("Attack"), melee), "Completed match and habits loaded from save")
	check(arena.player2.get_node("EnemyAI")._reaction_interval() < first_interval, "Next opponent reacts faster")
	for i in 18:
		game.rival_memory.observe("Blocking")
	check(game.rival_memory.tendency("Blocking") > game.rival_memory.tendency("Attack"), "Changing tactics updates the prediction")
	arena.free()
	game.reset_match()
	game.current_mode = game.GameMode.TRAINING
	spawn()
	check(not game.rival_memory.active and arena.player1.current_energy == arena.player1.data.max_energy, "Training stays isolated")
	arena.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.save_path))
	quit(failures)
