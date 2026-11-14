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
	game_data.player2_data = load("res://resources/characters/naruto.tres")
	game_data.current_mode = game_data.GameMode.LOCAL
	game_data.rounds_to_win = 2
	game_data.reset_match()

	var first_stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(first_stage)
	current_scene = first_stage
	await process_frame
	var first_loser: CharacterBase = first_stage.get_node("Player2")
	var first_attacker: CharacterBase = first_stage.get_node("Player1")
	var first_hitbox: Area2D = first_attacker.get_node("Hitbox")
	var first_hurtbox: Hurtbox = first_loser.get_node("Hurtbox")
	first_hurtbox.receive_hit(first_loser.current_health + 1.0, first_hitbox)
	await process_frame
	await create_timer(1.65, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, 1.0), "Hitstop restaura time_scale")
	_check(int(game_data.round_wins.get("player1", 0)) == 1, "KO registra una sola victoria de ronda")
	_check(first_stage.find_child("KOBannerLayer", true, false) != null, "Ronda intermedia conserva el flujo para continuar")
	_check(int(game_data.combat_stats.hits.player1) == 1, "Un impacto real suma un golpe conectado")
	_check(is_equal_approx(float(game_data.combat_stats.damage.player1), float(first_loser.data.max_health)), "El daño registrado respeta la vida realmente restada")
	_check(int(game_data.combat_stats.max_combo.player1) == 1, "Un impacto registra combo máximo de un golpe")
	var naruto_sprite := first_loser.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_check(naruto_sprite.animation == "idle" and absf(naruto_sprite.rotation) > 0.8, "Naruto usa la caída visual de reemplazo sin sprite KO")
	first_loser.take_damage(10.0)
	await create_timer(0.12, true, false, true).timeout
	_check(int(game_data.round_wins.get("player1", 0)) == 1, "Daño repetido en KO no duplica la ronda")
	first_stage.queue_free()
	await process_frame
	if root.has_node("KOBannerLayer"):
		root.get_node("KOBannerLayer").queue_free()

	# Madara y Vegetto disponen de animación KO propia.
	first_stage = null
	game_data.player1_data = load("res://resources/characters/madara.tres")
	game_data.player2_data = load("res://resources/characters/vegetto.tres")
	game_data.reset_match()
	var madara_stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(madara_stage)
	current_scene = madara_stage
	await process_frame
	var madara: CharacterBase = madara_stage.get_node("Player1")
	var vegetto: CharacterBase = madara_stage.get_node("Player2")
	(madara.get_node("Hurtbox") as Hurtbox).receive_hit(madara.current_health + 1.0, vegetto.get_node("Hitbox"))
	var madara_sprite := madara.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_check(madara_sprite.animation == "ko", "Madara reproduce su animación KO original")
	var vegetto_sprite := madara_stage.get_node("Player2/AnimatedSprite2D") as AnimatedSprite2D
	_check(vegetto_sprite.sprite_frames.has_animation("ko"), "Vegetto conserva sus fotogramas KO")
	await create_timer(1.65, true, false, true).timeout
	_check(int(game_data.round_wins.get("player2", 0)) == 1, "KO de Madara registra al ganador correcto")
	madara_stage.queue_free()
	await process_frame

	# El modo VS IA comparte el mismo KO y abre la victoria solo tras el anuncio.
	game_data.player1_data = load("res://resources/characters/goku.tres")
	game_data.player2_data = load("res://resources/characters/naruto.tres")
	game_data.current_mode = game_data.GameMode.VS_AI
	game_data.rounds_to_win = 1
	game_data.reset_match()
	var ai_stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(ai_stage)
	current_scene = ai_stage
	await process_frame
	var ai_loser: CharacterBase = ai_stage.get_node("Player2")
	ai_loser.state_machine.get_node("KO").visual_intensity = KOState.EffectsIntensity.REDUCED
	(ai_loser.get_node("Hurtbox") as Hurtbox).receive_hit(ai_loser.current_health + 1.0, ai_stage.get_node("Player1/Hitbox"))
	await create_timer(1.65, true, false, true).timeout
	_check(int(game_data.round_wins.get("player1", 0)) == 1, "VS IA resuelve la partida después del KO")
	_check(root.has_node("VictoryScreenLayer"), "VS IA muestra la victoria tras el anuncio KO")
	var victory_screen := root.get_node("VictoryScreenLayer")
	_check(victory_screen.find_child("RematchButton", true, false) != null, "Resultados ofrecen revancha")
	_check(victory_screen.find_child("CharacterSelectButton", true, false) != null, "Resultados ofrecen selección de personajes")
	_check(victory_screen.find_child("MenuButton", true, false) != null, "Resultados ofrecen menú principal")
	_check(int(game_data.combat_stats.hits.player1) == 1 and float(game_data.combat_stats.damage.player1) > 0.0, "Pantalla final recibe estadísticas reales del KO")
	ai_stage.queue_free()
	await process_frame
	if root.has_node("VictoryScreenLayer"):
		root.get_node("VictoryScreenLayer").queue_free()

	# Story debe procesar el resultado sin crear la pantalla local de victoria.
	game_data.reset_match()
	game_data.rounds_to_win = 1
	game_data.current_mode = game_data.GameMode.STORY
	var story_stage: Node2D = load("res://scenes/maps/test_map.tscn").instantiate() as Node2D
	root.add_child(story_stage)
	current_scene = story_stage
	await process_frame
	var story_loser: CharacterBase = story_stage.get_node("Player2")
	(story_loser.get_node("Hurtbox") as Hurtbox).receive_hit(story_loser.current_health + 1.0, story_stage.get_node("Player1/Hitbox"))
	await create_timer(1.65, true, false, true).timeout
	_check(int(game_data.round_wins.get("player1", 0)) == 1, "Historia recibe el resultado de combate")
	_check(not root.has_node("VictoryScreenLayer"), "Historia no abre la pantalla de victoria local")
	_check(is_equal_approx(Engine.time_scale, 1.0), "Time scale queda normal en historia")
	story_stage.queue_free()
	print("KO_CINEMATIC checks=%d failures=%d" % [checks, failures])
	quit(failures)
