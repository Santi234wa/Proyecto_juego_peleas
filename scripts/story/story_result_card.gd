extends Control
## Sleek angular manga result / completion / decision card used across all Story Mode chapters.

const BASE_W := 1152.0
const BASE_H := 648.0

var backdrop := ColorRect.new()
var portrait_rect := TextureRect.new()
var eyebrow_label := Label.new()
var title_label := Label.new()
var subtitle_label := Label.new()
var reward_label := Label.new()
var actions := VBoxContainer.new()
var _card_rect := Rect2(146.0, 134.0, 860.0, 380.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(BASE_W, BASE_H)

	backdrop.color = Color(0.04, 0.02, 0.08, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Portrait inside angled frame
	portrait_rect.position = Vector2(174.0, 158.0)
	portrait_rect.size = Vector2(218.0, 332.0)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait_rect)

	eyebrow_label.position = Vector2(422.0, 156.0)
	eyebrow_label.size = Vector2(548.0, 28.0)
	eyebrow_label.add_theme_font_size_override("font_size", 14)
	eyebrow_label.add_theme_color_override("font_color", Color("#ffd23f"))
	eyebrow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(eyebrow_label)

	title_label.position = Vector2(422.0, 184.0)
	title_label.size = Vector2(552.0, 44.0)
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.add_theme_color_override("font_color", Color("#ffffff"))
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)

	subtitle_label.position = Vector2(422.0, 232.0)
	subtitle_label.size = Vector2(548.0, 52.0)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.add_theme_font_size_override("font_size", 17)
	subtitle_label.add_theme_color_override("font_color", Color("#d7c8ea"))
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(subtitle_label)

	reward_label.position = Vector2(436.0, 294.0)
	reward_label.size = Vector2(520.0, 44.0)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_label.add_theme_font_size_override("font_size", 15)
	reward_label.add_theme_color_override("font_color", Color("#7dffcc"))
	reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(reward_label)

	actions.position = Vector2(422.0, 354.0)
	actions.size = Vector2(544.0, 146.0)
	actions.add_theme_constant_override("separation", 8)
	add_child(actions)

	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var factor := minf(vp.x / BASE_W, vp.y / BASE_H)
	scale = Vector2.ONE * factor
	position = (vp - Vector2(BASE_W, BASE_H) * factor) * 0.5

func configure(eyebrow: String, title_text: String, subtitle_text: String, reward_text: String, portrait_id: String = "goku", is_victory: bool = true) -> void:
	eyebrow_label.text = eyebrow.to_upper()
	eyebrow_label.add_theme_color_override("font_color", Color("#ffd23f") if is_victory else Color("#ff6b8b"))
	title_label.text = title_text
	subtitle_label.text = subtitle_text
	reward_label.text = reward_text
	reward_label.visible = not reward_text.strip_edges().is_empty()
	_set_portrait(portrait_id)
	queue_redraw()

func _set_portrait(portrait_id: String) -> void:
	var key := portrait_id.to_lower()
	var tex: Texture2D = null
	if key.contains("echo") or key.contains("eco"):
		tex = load("res://assets/story/portrait_echo.png")
	elif key in ["goku", "naruto", "madara", "vegetto"]:
		tex = load("res://assets/ui/menu/banner_%s.png" % key)
	else:
		tex = load("res://assets/ui/menu/banner_goku.png")
	portrait_rect.texture = tex

func add_action_button(caption: String, callback: Callable, primary: bool = false, cue: String = "") -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(540.0, 38.0)
	btn.add_theme_font_size_override("font_size", 16)
	for state_name in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		if primary:
			box.bg_color = Color("#e87d1a") if state_name == "normal" else Color("#ff9c38")
			box.border_color = Color("#fff2b2") if state_name in ["hover", "focus"] else Color("#ffd23f")
		else:
			box.bg_color = Color("#27193d") if state_name == "normal" else Color("#3c255c")
			box.border_color = Color("#ffd23f") if state_name in ["hover", "focus"] else Color("#8f52c9")
		box.set_border_width_all(2)
		box.border_width_left = 5
		box.skew = Vector2(-0.08, 0.0)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		btn.add_theme_stylebox_override(state_name, box)
	btn.add_theme_color_override("font_color", Color("#160d20") if primary else Color("#f4ecff"))
	btn.add_theme_color_override("font_hover_color", Color("#160d20") if primary else Color("#ffffff"))
	btn.add_theme_color_override("font_focus_color", Color("#160d20") if primary else Color("#ffffff"))
	actions.add_child(btn)
	btn.focus_entered.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue") and btn.is_visible_in_tree():
			am.play_ui_cue("move"))
	var resolved_cue := cue
	if resolved_cue.is_empty():
		var lower := caption.strip_edges().to_lower()
		resolved_cue = "back" if (lower in ["capítulos", "capitulos", "selector de capítulos", "menú principal", "menu principal"] or lower.begins_with("volver")) else "confirm"
	btn.pressed.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue(resolved_cue))
	btn.pressed.connect(callback)
	_refresh_action_layout()
	return btn

func _refresh_action_layout() -> void:
	var count := actions.get_child_count()
	if count == 0:
		return
	var compact := count >= 4
	actions.position.y = 344.0 if compact else 354.0
	actions.add_theme_constant_override("separation", 5 if compact else 8)
	for i in range(count):
		var b := actions.get_child(i) as Button
		if not b:
			continue
		b.custom_minimum_size = Vector2(540.0, 33.0 if compact else 38.0)
		var prev_b := actions.get_child(posmod(i - 1, count))
		var next_b := actions.get_child((i + 1) % count)
		b.focus_neighbor_top = b.get_path_to(prev_b)
		b.focus_neighbor_bottom = b.get_path_to(next_b)

func focus_default_action() -> void:
	if is_inside_tree() and is_visible_in_tree() and actions.get_child_count() > 0:
		var first := actions.get_child(0) as Control
		if first:
			first.grab_focus()

func clear_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()

func animate_in() -> void:
	modulate.a = 0.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.24)
	focus_default_action.call_deferred()

func _draw() -> void:
	# Outer dark shadow polygon
	var shadow_poly := PackedVector2Array([
		Vector2(154.0, 142.0), Vector2(1018.0, 142.0),
		Vector2(998.0, 524.0), Vector2(134.0, 524.0)
	])
	draw_colored_polygon(shadow_poly, Color(0.02, 0.01, 0.05, 0.92))

	# Main dark obsidian-violet manga plate
	var card_poly := PackedVector2Array([
		Vector2(146.0, 134.0), Vector2(1010.0, 134.0),
		Vector2(990.0, 514.0), Vector2(126.0, 514.0)
	])
	draw_colored_polygon(card_poly, Color("#160e26f8"))

	# Top gold header stripe inside plate
	var header_poly := PackedVector2Array([
		Vector2(146.0, 134.0), Vector2(1010.0, 134.0),
		Vector2(1008.0, 145.0), Vector2(144.0, 145.0)
	])
	draw_colored_polygon(header_poly, Color("#ffd23f"))

	# Portrait frame backing
	var p_frame := PackedVector2Array([
		Vector2(170.0, 154.0), Vector2(398.0, 154.0),
		Vector2(385.0, 494.0), Vector2(157.0, 494.0)
	])
	draw_colored_polygon(p_frame, Color("#f5a32a"))

	# Reward callout plate if visible
	if reward_label.visible:
		var rw_poly := PackedVector2Array([
			Vector2(424.0, 289.0), Vector2(968.0, 289.0),
			Vector2(962.0, 341.0), Vector2(418.0, 341.0)
		])
		draw_colored_polygon(rw_poly, Color("#24173df0"))
		rw_poly.append(rw_poly[0])
		draw_polyline(rw_poly, Color("#6fe8b6"), 1.5, true)

	# Outer luminous purple & gold kinetic trim
	var border_loop := card_poly.duplicate()
	border_loop.append(card_poly[0])
	draw_polyline(border_loop, Color("#bd67f0"), 3.0, true)
	draw_line(Vector2(416.0, 280.0), Vector2(968.0, 280.0), Color("#633399"), 1.5)
