extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var data = root.get_node("GameData")
	data.current_mode = data.GameMode.LOCAL
	data.player1_data = load("res://resources/characters/naruto.tres")
	data.player2_data = load("res://resources/characters/goku.tres")
	var stage = load("res://scripts/maps/combat_stage.gd").new()
	root.add_child(stage)
	current_scene = stage
	var p1 = stage.player1
	var p2 = stage.player2
	assert(p1.player_id == 1 and p2.player_id == 2, "Player assignment must survive ready")
	assert(p1.data.id == "naruto" and p2.data.id == "goku", "Selected character data must survive ready")
	var inputs = root.get_node("InputManager")
	inputs.set_player_ai(1, false)
	inputs.set_player_ai(2, false)
	Input.action_press("p1_attack")
	assert(inputs.is_action_held(p1.player_id, "attack"))
	assert(not inputs.is_action_held(p2.player_id, "attack"))
	Input.action_release("p1_attack")
	Input.action_press("p2_right")
	assert(not inputs.is_action_held(p1.player_id, "right"))
	assert(inputs.is_action_held(p2.player_id, "right"))
	Input.action_release("p2_right")
	print("NARUTO PLAYER ASSIGNMENT passed")
	quit()
