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
const ACTIONS := ["resume", "restart", "characters", "menu"]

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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if transitioning:
			return
		if owns_pause:
			_activate("resume")
		elif not get_tree().paused and not get_tree().root.has_node("VictoryScreenLayer"):
			_open()
		return
	if not owns_pause:
		return
	if transitioning:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up"):
		_select((panel.selected+3)%4)
	elif event.is_action_pressed("ui_down"):
		_select((panel.selected+1)%4)
	elif event.is_action_pressed("ui_accept"):
		_activate(ACTIONS[panel.selected])
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var local: Vector2 = panel.get_global_transform_with_canvas().affine_inverse() * event.position
		for i in range(4):
			if Geometry2D.is_point_in_polygon(local,panel.button_polygon(i)):
				_select(i)
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_activate(ACTIONS[i])
	get_viewport().set_input_as_handled()

func _select(index: int) -> void:
	if panel.selected == index:
		return
	panel.selected = index
	if selection_motion and selection_motion.is_valid():
		selection_motion.kill()
	selection_motion = create_tween().set_parallel(true).set_ignore_time_scale(true)
	for i in range(4):
		selection_motion.tween_method(func(value: float):
			panel.shifts[i] = value
			panel.queue_redraw(),float(panel.shifts[i]),8.0 if i==index else 0.0,0.15)
	panel.queue_redraw()

func _open() -> void:
	owns_pause = true
	transitioning = true
	saved_time_scale = Engine.time_scale
	get_tree().paused = true
	overlay.show()
	panel.selected = 0
	panel.shifts = [8.0,0.0,0.0,0.0]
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
