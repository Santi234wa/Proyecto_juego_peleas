extends Control

const GOLD := Color("#ffd23f")
const ORANGE := Color("#ff9644")
const BLUE := Color("#66d9ff")
const MUTED := Color("#c2accf")
var canvas: Control
var column: VBoxContainer
var notice: Label
var elapsed := 0.0

func setup(heading: String) -> void:
	canvas = Control.new()
	column = VBoxContainer.new()
	notice = Label.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size = Vector2(960, 540)
	canvas.theme = Theme.new()
	canvas.theme.default_font = preload("res://assets/ui/brand/game_text.tres")
	canvas.theme.default_font_size = 18
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/ui/brand/ecos.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place(logo, Rect2(30, 12, 152, 55))
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = Color.WHITE
	place(title, Rect2(218, 15, 690, 48))
	title.add_theme_font_override("font", preload("res://assets/ui/brand/ecos.fnt"))
	title.add_theme_color_override("font_color", Color.WHITE)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(scroll, Rect2(340, 97, 580, 378))
	scroll.add_child(column)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	notice.modulate = ORANGE
	place(notice, Rect2(36, 491, 894, 38))
	resized.connect(layout)
	layout()
	var tween := create_tween()
	canvas.modulate.a = 0.0
	tween.tween_property(canvas, "modulate:a", 1.0, 0.22)

func layout() -> void:
	var factor := minf(size.x / 960.0, size.y / 540.0)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - canvas.size * factor) / 2.0

func place(node: Control, rect: Rect2) -> void:
	canvas.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _process(delta: float) -> void:
	if not canvas: return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if not canvas: return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#100d20"))
	draw_set_transform(canvas.position, 0, canvas.scale)
	draw_texture_rect(preload("res://assets/maps/dimension_ecos.png"), Rect2(0, 0, 960, 540), false, Color(0.43,0.33,0.65))
	for i in 24:
		var point := Vector2(fmod(i * 79.0 + elapsed * 10, 960), fposmod(i * 33.0 - elapsed * 6, 540))
		draw_rect(Rect2(point, Vector2(2, 2)), BLUE)
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(960,0),Vector2(937,74),Vector2(0,74)]), Color("#191328"))
	draw_line(Vector2(0,75),Vector2(936,75), ORANGE, 3)
	draw_colored_polygon(PackedVector2Array([Vector2(329,84),Vector2(947,84),Vector2(931,483),Vector2(310,483)]), Color("#211831f7"))
	draw_rect(Rect2(0,489,960,51), Color("#171123"))

func clear_column() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	notice.text = ""

func line(parent: Control, value: String, color := Color.WHITE, font_size := 18) -> Label:
	var label := Label.new()
	label.text = value
	label.modulate = color
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 36
	for state in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#332344") if state == "normal" else Color("#493651")
		box.border_color = BLUE if state == "focus" else ORANGE
		box.border_width_left = 4
		box.content_margin_left = 14
		if state == "focus":
			box.set_border_width_all(2)
		b.add_theme_stylebox_override(state, box)
	parent.add_child(b)
	_connect_button_audio(b, caption)
	b.pressed.connect(callback)
	return b

func _connect_button_audio(b: Button, caption: String) -> void:
	b.focus_entered.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue") and b.is_visible_in_tree():
			am.play_ui_cue("move"))
	var lower := caption.strip_edges().to_lower()
	var cue := "back" if lower.contains("volver") else "confirm"
	b.pressed.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue(cue))

func choice(parent: Control, items: Array) -> OptionButton:
	var field := OptionButton.new()
	for item in items:
		field.add_item(str(item))
	parent.add_child(field)
	return field
