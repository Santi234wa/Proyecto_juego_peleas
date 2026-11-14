extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok: failures += 1
func run() -> void:
	var gd := root.get_node("GameData")
	gd.current_mode = gd.GameMode.LOCAL
	for id in ["goku", "naruto", "madara", "vegetto"]:
		gd.reset_match()
		gd.player1_data = load("res://resources/characters/goku.tres")
		gd.player2_data = load("res://resources/characters/%s.tres" % id)
		var stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate()
		root.add_child(stage)
		current_scene = stage
		await create_timer(0.1).timeout
		var p1: CharacterBase = stage.get_node("Player1")
		var p2: CharacterBase = stage.get_node("Player2")
		check((p2.get_node("AnimatedSprite2D") as AnimatedSprite2D).flip_h, id + ": sprite P2 mira a la izquierda")
		p1.global_position = p2.global_position + Vector2(-38, 0)
		p2.state_machine.transition_to("Walk")
		var key := InputEventKey.new()
		key.keycode = KEY_K
		key.physical_keycode = KEY_K
		key.pressed = true
		Input.parse_input_event(key)
		await process_frame
		await physics_frame
		check(p2.state_machine.current_state.name == "Attack", id + ": K desde Walk sin flecha inicia ataque")
		key = InputEventKey.new()
		key.keycode = KEY_K
		key.physical_keycode = KEY_K
		key.pressed = false
		Input.parse_input_event(key)
		await create_timer(0.5).timeout
		check(p1.current_health < p1.data.max_health, id + ": golpe hacia la izquierda resta vida a P1")
		stage.queue_free()
		await process_frame
	print("P2_ALL failures=", failures)
	quit(failures)
