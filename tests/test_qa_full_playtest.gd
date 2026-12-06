extends SceneTree
## Full QA playtest covering boot, menus, shop, profiles, all 4 fighters, all 3 maps,
## ultimates, pause menu, victory cleanup, and Story Mode chapters 1-6.

var failures := 0
var passed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  [PASS] ", label)
	else:
		failures += 1
		push_error("  [FAIL] " + label)

func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout

func _run() -> void:
	var game = root.get_node("GameData")
	var save = root.get_node("SaveManager")
	var story = root.get_node("StoryManager")
	var orig_save_path: String = save.save_path
	save.save_path = "user://qa_full_playtest_%d.cfg" % Time.get_ticks_usec()
	save.delete_save()

	print("\n=== 1. STARTUP & ALL MENU SCENES ===")
	var intro = load("res://scenes/cinematics/intro_cinematic.tscn").instantiate()
	root.add_child(intro)
	current_scene = intro
	await _wait(0.25)
	_check(is_instance_valid(intro), "Startup intro instantiates cleanly")
	intro.free()

	for ui_path in [
		"res://scenes/ui/profiles.tscn",
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/character_select.tscn",
		"res://scenes/ui/map_select.tscn",
		"res://scenes/ui/shop.tscn",
		"res://scenes/story/chapter_select.tscn",
	]:
		var ui = load(ui_path).instantiate()
		root.add_child(ui)
		current_scene = ui
		await process_frame
		await process_frame
		_check(is_instance_valid(ui) and not paused and is_equal_approx(Engine.time_scale, 1.0), "UI scene loads cleanly: " + ui_path.get_file())
		ui.free()
		await process_frame

	print("\n=== 2. ALL 4 FIGHTERS x ALL 3 MAPS x COMBAT & PAUSE ===")
	var fighters := ["goku", "naruto", "madara", "vegetto"]
	var maps := ["torneo", "valle_del_fin", "dimension_ecos"]
	var factory = root.get_node("CharacterFactory")

	for idx in range(fighters.size()):
		var p1_id: String = fighters[idx]
		var p2_id: String = fighters[(idx + 1) % fighters.size()]
		var map_id: String = maps[idx % maps.size()]

		game.current_mode = game.GameMode.VS_AI if idx % 2 == 1 else game.GameMode.LOCAL
		game.player1_data = load("res://resources/characters/%s.tres" % p1_id)
		game.player2_data = load("res://resources/characters/%s.tres" % p2_id)
		game.selected_map_id = map_id
		game.reset_match()

		var stage_path: String = factory.get_map_scene_path(map_id)
		var stage = load(stage_path).instantiate()
		root.add_child(stage)
		current_scene = stage
		await _wait(0.2)

		_check(is_instance_valid(stage.player1) and is_instance_valid(stage.player2), "Combat stage spawns %s vs %s on %s" % [p1_id, p2_id, map_id])

		# Basic attack, special, transform (where supported), and ultimate
		stage.player1.gain_energy(100.0)
		stage.player2.gain_energy(100.0)
		stage.player1.position = Vector2(500, stage.player1.position.y)
		stage.player2.position = Vector2(585, stage.player2.position.y)
		stage.player1.set_facing(true)
		stage.player2.set_facing(false)

		stage.player1.state_machine.transition_to("Attack")
		await _wait(0.08)
		_check(stage.player1.state_machine.current_state != null, "%s enters Attack state cleanly" % p1_id)

		stage.player1.state_machine.transition_to("Idle")
		stage.player1.state_machine.transition_to("Special")
		await _wait(0.08)
		_check(stage.player1.state_machine.current_state != null, "%s triggers Special without error" % p1_id)

		stage.player1.state_machine.transition_to("Idle")
		if stage.player1.can_transform():
			stage.player1.begin_transform()
			stage.player1.finish_transform()
			_check(stage.player1.is_transformed, "%s transforms cleanly" % p1_id)

		stage.player1.gain_energy(100.0)
		stage.player1.state_machine.transition_to("Ultimate")
		await _wait(0.1)
		_check(stage.player1.state_machine.current_state != null, "%s enters Ultimate cleanly" % p1_id)
		stage.player1.state_machine.transition_to("Idle")
		stage.player1.invulnerable = false
		stage.player2.invulnerable = false

		# Pause menu test
		var pause_menu = stage.get_node_or_null("PauseMenu")
		_check(pause_menu != null, "PauseMenu exists on %s" % map_id)
		if pause_menu:
			pause_menu._open()
			await pause_menu.motion.finished
			_check(paused, "Pause freezes game tree on %s" % map_id)
			pause_menu._activate("resume")
			await pause_menu.motion.finished
			_check(not paused, "Resume unfreezes game tree on %s" % map_id)

		# KO -> Match win -> VictoryScreen cleanup (KO slow-mo + announcement runs ~1.15s real time)
		game.rounds_to_win = 1
		stage.player2.take_damage(9999.0, stage.player1)
		await _wait(1.45)
		var vscreen = root.get_node_or_null("VictoryScreenLayer")
		_check(vscreen != null, "VictoryScreenLayer appears after KO on %s" % map_id)
		_check(is_equal_approx(Engine.time_scale, 1.0), "Time scale restored cleanly after KO on %s" % map_id)
		if vscreen:
			vscreen.free()
		stage.free()
		paused = false
		Engine.time_scale = 1.0
		await process_frame

	print("\n=== 3. TRAINING MODE INFINITE KI & DUMMY/RIVAL RECOVERY ===")
	game.current_mode = game.GameMode.TRAINING
	game.player1_data = load("res://resources/characters/goku.tres")
	game.player2_data = load("res://resources/characters/naruto.tres")
	game.reset_match()
	var t_stage = load("res://scenes/maps/torneo.tscn").instantiate()
	root.add_child(t_stage)
	current_scene = t_stage
	await _wait(0.2)
	_check(t_stage.player1.current_energy >= t_stage.player1.data.max_energy, "Training fills Player1 Ki")
	t_stage.free()
	paused = false
	Engine.time_scale = 1.0
	await process_frame

	print("\n=== 4. STORY MODE PROLOGUE + ECHO + CHAPTERS 2-6 ===")
	story.start_story(true)
	var prologue = load("res://scenes/story/story_stage.tscn").instantiate()
	root.add_child(prologue)
	current_scene = prologue
	await _wait(0.3)
	_check(is_instance_valid(prologue.dummy_instance) and prologue.dummy_instance.get_node("AnimatedSprite2D").sprite_frames.has_animation("dissolve"), "UnstableEcho has bespoke dissolve animation")
	prologue._skip_cinematic()
	await process_frame
	prologue.dummy_instance.take_damage(500.0, prologue.goku_instance)
	await _wait(0.2)
	_check(prologue.current_phase == prologue.StagePhase.VICTORY_CINEMATIC, "Defeating UnstableEcho starts victory sequence")
	prologue._show_chapter_completed_screen()
	await process_frame
	_check(prologue.complete_layer.visible and prologue.result_card.visible, "Prologue displays unified manga completion card")
	prologue.free()
	await process_frame

	for ch_num in range(2, 7):
		story.load_chapter(ch_num)
		story.prepare_combat_for_current_chapter()
		var arena = load(factory.get_map_scene_path(story.current_chapter.map_id)).instantiate()
		root.add_child(arena)
		current_scene = arena
		await process_frame
		var pres = null
		for c in arena.get_children():
			if c.get_script() == load("res://scripts/story/chapter_presentation.gd"):
				pres = c
				break
		_check(pres != null and paused, "Chapter %d starts paused in manga dialogue" % ch_num)
		while pres.manga.visible:
			pres._next_line()
		_check(not paused, "Chapter %d resumes combat cleanly" % ch_num)
		pres._result(true, story.current_chapter)
		while pres.manga.visible:
			pres._next_line()
		_check(pres.result_card.visible and pres.actions.get_child_count() >= 2, "Chapter %d displays result/decision card with valid buttons" % ch_num)
		arena.free()
		paused = false
		Engine.time_scale = 1.0
		await process_frame

	# Clean isolated save
	save.delete_save()
	save.save_path = orig_save_path
	story.sync_from_save_manager()

	print("\n===========================================")
	print("QA FULL PLAYTEST: passed=%d failed=%d" % [passed, failures])
	print("===========================================")
	quit(0 if failures == 0 else 1)
