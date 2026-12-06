extends CanvasLayer

var overlay: Control
var shade: ColorRect
var panel: Control
var owns_pause := false
var leaving := false
var transitioning := false
var motion: Tween
var selection_motion: Tween
var saved_time_scale := 1.0
const ACTIONS := ["resume", "restart", "characters", "menu", "fps"]
static var show_fps := false
var fps_label := Label.new()
var next_sample_ms := 0

func _ready() -> void:
	name = "PauseMenu"
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(overlay)
	shade = ColorRect.new()
	shade.color = Color(0.025,0.015,0.06,0.30)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	overlay.add_child(shade)
	panel = preload("res://scripts/ui/pause_panel.gd").new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("help", "%s / %s Navegar · %s Confirmar · Esc Continuar" % [_key("ui_up"),_key("ui_down"),_key("ui_accept")])
	overlay.add_child(panel)
	get_viewport().size_changed.connect(_layout)
	_layout()
	overlay.hide()
	add_child(fps_label)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fps_label.offset_left = -110
	fps_label.offset_right = -12
	fps_label.offset_top = -38
	fps_label.offset_bottom = -10
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_constant_override("outline_size", 5)
	fps_label.add_theme_color_override("font_outline_color", Color("151019"))
	_update_fps_visibility()

func _update_fps_visibility() -> void:
	fps_label.visible = show_fps
	panel.set_meta("fps_enabled", show_fps)
	panel.queue_redraw()
	set_process(show_fps)
	if show_fps:
		next_sample_ms = 0
		_process(0)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now >= next_sample_ms:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
		next_sample_ms = now + 500

func _key(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode).replace("Up", "↑").replace("Down", "↓")
	return action

func _layout() -> void:
	overlay.size = get_viewport().get_visible_rect().size
	shade.size = overlay.size
	panel.scale = overlay.size / Vector2(1152,648)

func _input(event: InputEvent) -> void:
	if leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		show_fps = not show_fps
		_update_fps_visibility()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if transitioning:
			return
		if owns_pause:
			_activate("resume")
		elif not get_tree().paused and not get_tree().root.has_node("VictoryScreenLayer") and not (get_tree().current_scene and get_tree().current_scene.has_node("KOCinematicLayer")):
			_open()
		return
	if not owns_pause:
		return
	if transitioning:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up"):
		_select(posmod(panel.selected - 1, ACTIONS.size()))
	elif event.is_action_pressed("ui_down"):
		_select((panel.selected+1)%ACTIONS.size())
	elif event.is_action_pressed("ui_accept"):
		_activate(ACTIONS[panel.selected])
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var local: Vector2 = panel.get_global_transform_with_canvas().affine_inverse() * event.position
		for i in range(ACTIONS.size()):
			if Geometry2D.is_point_in_polygon(local,panel.button_polygon(i)):
				_select(i)
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_activate(ACTIONS[i])
	get_viewport().set_input_as_handled()

func _select(index: int) -> void:
	if panel.selected == index:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_ui_cue") and overlay.visible:
		am.play_ui_cue("move")
	panel.selected = index
	if selection_motion and selection_motion.is_valid():
		selection_motion.kill()
	selection_motion = create_tween().set_parallel(true).set_ignore_time_scale(true)
	for i in range(ACTIONS.size()):
		selection_motion.tween_method(func(value: float):
			panel.shifts[i] = value
			panel.queue_redraw(),float(panel.shifts[i]),8.0 if i==index else 0.0,0.15)
	panel.queue_redraw()

func _open() -> void:
	owns_pause = true
	transitioning = true
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_ui_cue"):
		am.play_ui_cue("rift", -4.0)
	saved_time_scale = Engine.time_scale if Engine.time_scale >= 0.5 else 1.0
	get_tree().paused = true
	overlay.show()
	panel.selected = 0
	panel.shifts = [8.0,0.0,0.0,0.0,0.0]
	panel.queue_redraw()
	panel.position.x = -550 * panel.scale.x
	shade.modulate.a = 0
	motion = create_tween().set_parallel(true).set_ignore_time_scale(true)
	motion.tween_property(panel,"position:x",0.0,0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(shade,"modulate:a",1.0,0.20)
	motion.finished.connect(func(): transitioning = false)

func _activate(action: String) -> void:
	if leaving or transitioning or not owns_pause:
		return
	var am := get_node_or_null("/root/AudioManager")
	if action == "fps":
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("move")
		show_fps = not show_fps
		_update_fps_visibility()
		return
	if am and am.has_method("play_ui_cue"):
		am.play_ui_cue("back" if action in ["resume", "characters", "menu"] else "confirm")
	transitioning = true
	leaving = action != "resume"
	motion = create_tween().set_parallel(true).set_ignore_time_scale(true)
	motion.tween_property(panel,"position:x",-550 * panel.scale.x,0.16)
	motion.tween_property(shade,"modulate:a",0.0,0.16)
	motion.finished.connect(func():
		overlay.hide()
		get_tree().paused = false
		owns_pause = false
		transitioning = false
		Engine.time_scale = saved_time_scale if action == "resume" else 1.0
		if action != "resume":
			_leave(action))

func _leave(action: String) -> void:
	GameData.reset_match()
	InputManager.set_player_ai(1,false)
	InputManager.set_player_ai(2,false)
	if action == "restart":
		get_tree().reload_current_scene.call_deferred()
	else:
		if action == "characters" and GameData.current_mode == GameData.GameMode.STORY:
			GameData.current_mode = GameData.GameMode.LOCAL
		var scene := "res://scenes/ui/character_select.tscn" if action=="characters" else "res://scenes/ui/main_menu.tscn"
		get_tree().change_scene_to_file.call_deferred(scene)

func _exit_tree() -> void:
	if owns_pause:
		get_tree().paused = false
		Engine.time_scale = 1.0
