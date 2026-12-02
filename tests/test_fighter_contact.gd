extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, reason: String) -> void:
	print("PASS " if ok else "FAIL ", reason)
	if not ok:
		failures += 1

func _run() -> void:
	var game = root.get_node("GameData")
	game.current_mode = game.GameMode.LOCAL
	for pair in [["goku", "naruto"], ["madara", "vegetto"]]:
		game.player1_data = load("res://resources/characters/%s.tres" % pair[0])
		game.player2_data = load("res://resources/characters/%s.tres" % pair[1])
		var arena: CombatStage = load("res://scenes/maps/dimension_ecos.tscn").instantiate()
		root.add_child(arena)
		current_scene = arena
		var a := arena.player1
		var b := arena.player2
		await frames(45)
		a.position.x = 500
		b.position.x = 580
		Input.action_press("p1_right")
		await frames(65)
		check(a.position.x < b.position.x - 10, "Ground approach stops at opponent")
		a.dash_direction = 1
		a.state_machine.transition_to("Dash")
		await frames(14)
		check(a.position.x < b.position.x - 10, "Dash respects contact")
		Input.action_press("p1_jump")
		await frames(1)
		Input.action_release("p1_jump")
		await frames(95)
		Input.action_release("p1_right")
		check(a.position.x > b.position.x and a.is_on_floor(), "Jump crosses and lands behind")
		# Descend directly onto P2 while pressed against the right wall.
		b.move_and_collide(Vector2(1152, 0))
		a.position = b.position - Vector2(0, 200)
		a.velocity = Vector2.ZERO
		await frames(100)
		check(a.is_on_floor() and absf(a.position.x - b.position.x) > 10, "Stack separates onto stage floor")
		check(a.position.x < 1152 and b.position.x < 1152, "Wall contains both fighters")
		a.set_facing(b.position.x > a.position.x)
		var health_before := b.current_health
		Input.action_press("p1_attack")
		await frames(2)
		Input.action_release("p1_attack")
		await frames(35)
		check(b.current_health < health_before, "Basic attack connects at contact distance")
		arena.free()
		await process_frame
	quit(failures)
