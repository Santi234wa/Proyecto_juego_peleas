extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func _run() -> void:
	var game_data := root.get_node("GameData")
	game_data.player1_data = load("res://resources/characters/goku.tres")
	game_data.player2_data = load("res://resources/characters/madara.tres")
	game_data.current_mode = game_data.GameMode.LOCAL
	game_data.reset_match()
	var stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(stage)
	current_scene = stage
	await physics_frame
	var madara: CharacterBase = stage.get_node("Player2")
	var goku: CharacterBase = stage.get_node("Player1")
	goku.global_position = madara.global_position + Vector2(-38.0, 0.0)
	goku.set_facing(true)
	_check(InputMap.has_action("p2_attack"), "P2 tiene una acción de ataque")
	var k_is_mapped := false
	for event in InputMap.action_get_events("p2_attack"):
		if event is InputEventKey and (event.physical_keycode == KEY_K or event.keycode == KEY_K):
			k_is_mapped = true
	_check(k_is_mapped, "K está asignada al ataque de P2")
	var madara_start_x := madara.global_position.x
	Input.action_press("p2_attack")
	await process_frame
	await physics_frame
	_check(madara.state_machine.current_state.name == "Attack", "Madara P2 entra en su combo al pulsar ataque")
	_check(madara.global_position.x < madara_start_x, "Madara avanza hacia el rival al atacar desde P2")
	Input.action_release("p2_attack")
	await create_timer(0.16).timeout
	_check(goku.current_health < goku.data.max_health, "El ataque de Madara conecta cuando P1 está a alcance")

	var goku_hitbox: Area2D = goku.get_node("Hitbox")
	var madara_hurtbox: Hurtbox = madara.get_node("Hurtbox")
	madara_hurtbox.receive_hit(madara.current_health + 1.0, goku_hitbox)
	_check(madara.state_machine.current_state.name == "KO", "Madara cambia al estado KO al ser derrotado")
	madara.apply_knockback(Vector2(-400.0, -120.0))
	_check(is_zero_approx(madara.velocity.x), "El empuje posterior al KO no reactiva el movimiento")
	madara.velocity.x = -400.0
	await physics_frame
	await physics_frame
	_check(is_zero_approx(madara.velocity.x), "KO elimina velocidad horizontal en cada tick")
	stage.queue_free()
	await process_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "Salir de la escena durante el hitstop restaura el tiempo")
	print("P2_MADARA checks=%d failures=%d" % [checks, failures])
	quit(failures)
