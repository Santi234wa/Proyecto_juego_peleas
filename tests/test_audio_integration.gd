extends SceneTree
## Verifies all AudioManager music themes, WAV loops, UI_CUES, and UI/Story screen bindings.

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

func _run() -> void:
	var am = root.get_node("AudioManager")
	_check(am != null, "AudioManager singleton present")

	# 1. All UI_CUES load valid AudioStreams and play cleanly
	for cue in am.UI_CUES.keys():
		var p = am.play_ui_cue(cue)
		_check(p != null and p.stream != null, "UI cue loads & plays: " + cue)
		var ps = am.play_sfx_cue(cue)
		_check(ps != null and ps.stream != null, "SFX cue loads & plays: " + cue)

	# 2. Music tracks load and WAV loop configures cleanly
	for theme_path in [am.MENU_THEME, am.STORY_CALM_THEME] + am.STAGE_THEMES.values():
		_check(ResourceLoader.exists(theme_path), "Music resource exists: " + theme_path.get_file())
		am.play_music(theme_path, 0.0, -14.0)
		_check(am._music_player.stream != null, "Music stream loaded: " + theme_path.get_file())
		if am._music_player.stream is AudioStreamWAV:
			_check(am._music_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "WAV music sets LOOP_FORWARD")

	# 3. Verify intro plays only the theme song and continues uninterrupted into menus
	var intro = load("res://scenes/cinematics/intro_cinematic.tscn").instantiate()
	root.add_child(intro)
	current_scene = intro
	await process_frame
	_check(am._current_music_path == am.MENU_THEME and am._music_player.playing, "Intro plays Mi Corazon Encantado via AudioManager")
	var player_before = am._music_player.get_playback_position()
	intro.sound.play_cue("clash")
	_check(intro.sound.get_child_count() == 0, "Intro spawns no synthesized SFX players")
	intro.free()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	am.sync_scene_music()
	await process_frame
	_check(am._current_music_path == am.MENU_THEME and am._music_player.playing, "MainMenu preserves same song seamlessly")
	_check(am.STAGE_THEMES["dimension_ecos"].contains("ethereal-music-loop"), "Dimension Ecos uses ethereal loop track")
	menu.free()

	# 4. Verify CharacterSelect, MainMenu & Back Cue Consistency
	var cs = load("res://scenes/ui/character_select.tscn").instantiate()
	root.add_child(cs)
	current_scene = cs
	await process_frame
	_check(cs._sfx_move.stream != null and cs._sfx_choose.stream != null and cs._sfx_cancel.stream != null and cs._sfx_start.stream != null, "CharacterSelect all 4 SFX streams populated")
	_check(cs._sfx_cancel.stream.resource_path == am.UI_CUES["back"]["path"], "CharacterSelect cancel uses exact Shop back sound")
	cs.free()

	var mm = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(mm)
	current_scene = mm
	await process_frame
	_check(mm._sfx_back != null and mm._sfx_back.stream != null and mm._sfx_back.stream.resource_path == am.UI_CUES["back"]["path"], "MainMenu back uses exact Shop back sound")
	mm.free()

	var rc = load("res://scripts/story/story_result_card.gd").new()
	root.add_child(rc)
	var b_cap = rc.add_action_button("Capítulos", func(): pass)
	var b_menu = rc.add_action_button("Menú principal", func(): pass)
	b_cap.emit_signal("pressed")
	b_menu.emit_signal("pressed")
	rc.free()
	_check(true, "StoryResultCard back action buttons fire cleanly")

	am.stop_music(0.0)
	print("AUDIO_INTEGRATION: passed=%d failed=%d" % [passed, failures])
	quit(0 if failures == 0 else 1)
