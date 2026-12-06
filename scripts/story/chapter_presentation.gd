extends CanvasLayer

var chapter: StoryChapter
var lines: Array[Dictionary] = []
var cursor := 0
var phase := "intro"
var won := false
var handled := false
var actions: VBoxContainer
var manga: Control
var result_card: Control
var atmosphere: CanvasLayer
var typing: Tween
var cam_tween: Tween
var input_delay := 0.0
var hud: CanvasLayer
var _camera: Camera2D
var _base_cam_zoom := Vector2(1.05, 1.05)

func _ready() -> void:
	layer = 140
	process_mode = Node.PROCESS_MODE_ALWAYS
	chapter = StoryManager.current_chapter

	_apply_chapter_atmosphere()
	_setup_camera_choreography()

	manga = preload("res://scripts/story/manga_dialogue.gd").new()
	add_child(manga)

	result_card = preload("res://scripts/story/story_result_card.gd").new()
	add_child(result_card)
	result_card.hide()
	actions = result_card.actions

	hud = get_parent().get_node_or_null("HUD") as CanvasLayer
	StoryManager.story_match_finished.connect(_result)
	if GameData.round_wins.player1 + GameData.round_wins.player2 == 0:
		_show_lines(chapter.intro_dialogue)
	else:
		manga.hide()
		result_card.hide()

func _apply_chapter_atmosphere() -> void:
	var scenery := get_parent().get_node_or_null("Background") as CanvasItem
	if scenery and chapter.chapter_number == 3:
		scenery.modulate = Color(0.88, 0.78, 0.94)
	elif scenery and chapter.chapter_number == 5:
		scenery.modulate = Color(0.76, 0.62, 0.98)
	elif scenery and chapter.chapter_number == 6:
		scenery.modulate = Color(0.92, 0.74, 1.0)

	atmosphere = preload("res://scripts/story/chapter_atmosphere.gd").new()
	atmosphere.chapter_num = chapter.chapter_number
	get_parent().add_child.call_deferred(atmosphere)

func _setup_camera_choreography() -> void:
	_camera = get_viewport().get_camera_2d()
	if not _camera:
		return
	# Overscan-safe zoom ensures camera pans never expose gray borders on static map textures.
	var start_zoom := _base_cam_zoom * (1.03 if chapter.chapter_number in [4, 6] else 1.01)
	_camera.zoom = start_zoom
	var intro_offsets := {
		2: Vector2(24.0, -4.0),
		3: Vector2(-14.0, -18.0),
		4: Vector2(20.0, -8.0),
		5: Vector2(18.0, -10.0),
		6: Vector2(-22.0, -10.0),
	}
	_camera.offset = intro_offsets.get(chapter.chapter_number, Vector2(-14.0, 0.0))
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_camera, "offset", Vector2.ZERO, 0.85)
	tw.parallel().tween_property(_camera, "zoom", _base_cam_zoom, 0.85)

func _pan_camera_for_side(side: String) -> void:
	if not is_instance_valid(_camera):
		return
	var target_x := 0.0
	if side == "left":
		target_x = -14.0
	elif side == "right":
		target_x = 14.0
	if cam_tween:
		cam_tween.kill()
	cam_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	cam_tween.tween_property(_camera, "offset:x", target_x, 0.36)

func _clear_actions() -> void:
	if result_card:
		result_card.clear_actions()

func _show_lines(sequence: Array[Dictionary]) -> void:
	lines = sequence
	cursor = 0
	if result_card:
		result_card.hide()
	manga.show()
	if hud:
		hud.hide()
	get_tree().paused = true
	_next_line()

func _next_line() -> void:
	_clear_actions()
	if cursor >= lines.size():
		_end_dialogue()
		return
	var entry := lines[cursor]
	cursor += 1
	var who: String = entry.get("speaker", "")
	var words: String = entry.get("text", "")
	var side: String = entry.get("side", "")
	manga.present(who, words, "ECOS · CAPÍTULO %d\n%s" % [chapter.chapter_number, chapter.title])
	_pan_camera_for_side(side)
	if atmosphere and atmosphere.has_method("trigger_surge") and (who.to_lower().contains("eco") or chapter.chapter_number >= 5):
		atmosphere.trigger_surge(0.65)
	if who.to_lower().contains("eco"):
		var am_e := get_node_or_null("/root/AudioManager")
		if am_e and am_e.has_method("play_sfx_cue"):
			am_e.play_sfx_cue("glitch")
	manga.text_label.visible_characters = 0
	if typing:
		typing.kill()
	typing = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	typing.tween_property(manga.text_label, "visible_characters", words.length(), maxf(0.15, words.length() * 0.022))
	input_delay = 0.12

func _result(victory: bool, result_chapter: StoryChapter) -> void:
	if handled or result_chapter != chapter:
		return
	handled = true
	won = victory
	phase = "result"
	if atmosphere and atmosphere.has_method("trigger_surge"):
		atmosphere.trigger_surge(1.0)
	_show_lines(chapter.win_dialogue if won else chapter.lose_dialogue)

func _end_dialogue() -> void:
	manga.hide()
	if phase == "intro":
		if is_instance_valid(_camera):
			if cam_tween:
				cam_tween.kill()
			cam_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			cam_tween.parallel().tween_property(_camera, "offset", Vector2.ZERO, 0.3)
			cam_tween.parallel().tween_property(_camera, "zoom", Vector2(1.02, 1.02), 0.3)
		result_card.hide()
		if hud:
			hud.show()
		get_tree().paused = false
		return

	var portrait_key := chapter.opponent_character_id if won and chapter.has_decision else chapter.player_character_id
	if not won:
		result_card.configure(
			"ECOS · CAPÍTULO %d — UN NUEVO INTENTO" % chapter.chapter_number,
			chapter.title.to_upper(),
			"El combate ha exigido el límite de tu energía. Puedes intentarlo nuevamente desde el inicio.",
			"Consejo: guarda energía para el choque decisivo.",
			"goku",
			false
		)
		result_card.add_action_button("Reintentar capítulo", StoryManager.open_current_chapter, true)
	elif chapter.has_decision:
		result_card.configure(
			"ECOS · CAPÍTULO %d — DECISIÓN CRÍTICA" % chapter.chapter_number,
			chapter.title.to_upper(),
			chapter.decision_prompt,
			"Recompensa registrada · +100 monedas (una vez)   |   Elige tu ruta",
			portrait_key,
			true
		)
		var first_option := true
		for option in chapter.decision_options:
			result_card.add_action_button(option.get("text", "Continuar"), func():
				StoryManager.record_decision(chapter.chapter_id, option.id, option.get("target_chapter_id", ""), option.get("ending_id", ""))
				StoryManager.open_current_chapter(), first_option)
			first_option = false
	elif chapter.is_ending_chapter():
		var ending_label := "FINAL A · TRASCENDENCIA" if StoryManager.current_route_ending() == "ending_a" else "FINAL B · RETORNO"
		result_card.configure(
			"ECOS · CAPÍTULO %d — CONCLUSIÓN" % chapter.chapter_number,
			"EL ÚLTIMO ECO SUPERADO",
			"Has llegado al desenlace de ECOS (%s). Tu legado ha quedado registrado." % ending_label,
			"Recompensa final registrada · +100 monedas (una vez)   |   Campaña completada",
			"goku",
			true
		)
	else:
		result_card.configure(
			"ECOS · CAPÍTULO %d — COMPLETADO" % chapter.chapter_number,
			chapter.title.to_upper(),
			"Has superado este encuentro dimensional y estabilizado la ruta siguiente.",
			"Recompensa del capítulo registrada · +100 monedas (una vez)   |   Siguiente capítulo disponible",
			"goku",
			true
		)
		result_card.add_action_button("Siguiente capítulo  →", func():
			if StoryManager.advance_chapter():
				StoryManager.open_current_chapter(), true)

	result_card.add_action_button("Capítulos", func():
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred("res://scenes/story/chapter_select.tscn"))
	result_card.add_action_button("Menú principal", func():
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file.call_deferred("res://scenes/ui/main_menu.tscn"))

	result_card.show()
	result_card.animate_in()
	var am_res := get_node_or_null("/root/AudioManager")
	if am_res and am_res.has_method("play_ui_cue"):
		am_res.play_ui_cue("reward" if won else "error")

func _exit_tree() -> void:
	get_tree().paused = false

func _process(delta: float) -> void:
	input_delay = maxf(0.0, input_delay - delta)

func _unhandled_input(event: InputEvent) -> void:
	if not manga.visible or input_delay > 0.0 or event.is_echo():
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		var am_adv := get_node_or_null("/root/AudioManager")
		if am_adv and am_adv.has_method("play_ui_cue"):
			am_adv.play_ui_cue("dialogue_next")
		if typing and typing.is_running():
			typing.kill()
			manga.text_label.visible_characters = -1
		else:
			_next_line()
		input_delay = 0.12
