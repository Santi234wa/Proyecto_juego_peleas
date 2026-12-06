extends Control

var name_label := Label.new()
var text_label := Label.new()
var face := TextureRect.new()
var hint := Label.new()
var title := Label.new()
var _badge_color := Color("#ffd23f")
var _frame_color := Color("#f5a32a")
var _border_color := Color("#bb66ef")
var _last_speaker := ""
var _last_visible_chars := 0

func _process(_delta: float) -> void:
	if not visible:
		_last_visible_chars = 0
		return
	var vc := text_label.visible_characters
	if vc > _last_visible_chars and vc > 0:
		if vc % 4 == 1:
			var am := get_node_or_null("/root/AudioManager")
			if am and am.has_method("play_ui_cue"):
				am.play_ui_cue("dialogue_tick")
		_last_visible_chars = vc
	elif vc < 0:
		_last_visible_chars = text_label.text.length()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1152, 648)
	for child in [name_label, text_label, face, hint, title]:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(child)
	name_label.position = Vector2(195, 505)
	name_label.size = Vector2(290, 34)
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color("#17101f"))
	text_label.position = Vector2(197, 543)
	text_label.size = Vector2(875, 82)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 21)
	text_label.add_theme_color_override("font_color", Color("#f8f4ff"))
	face.position = Vector2(30, 505)
	face.size = Vector2(145, 117)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hint.position = Vector2(1090, 595)
	hint.text = "▼"
	hint.modulate = Color("#ffd23f")
	title.position = Vector2(28, 21)
	title.size = Vector2(400, 60)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("#ffffff"))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 1)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var viewport := get_viewport_rect().size
	var factor := minf(viewport.x / 1152.0, viewport.y / 648.0)
	scale = Vector2.ONE * factor
	position = (viewport - Vector2(1152.0, 648.0) * factor) * 0.5

func present(who: String, words: String, chapter_title: String) -> void:
	name_label.text = who
	text_label.text = words
	title.text = chapter_title
	var id := who.to_lower()
	var is_echo := id.contains("eco") or id.contains("???") or id.contains("desconocid")
	var dark_badge_text := true

	if is_echo:
		_badge_color = Color("#b45cff")
		_frame_color = Color("#9b42e8")
		_border_color = Color("#d88cff")
		dark_badge_text = false
		face.visible = true
		face.texture = load("res://assets/story/portrait_echo.png")
	elif id.contains("naruto"):
		_badge_color = Color("#ff8f2c")
		_frame_color = Color("#ff7a18")
		_border_color = Color("#ffb35c")
		_set_banner_crop("naruto")
	elif id.contains("madara"):
		_badge_color = Color("#d9384a")
		_frame_color = Color("#b82536")
		_border_color = Color("#ff5b6e")
		dark_badge_text = false
		_set_banner_crop("madara")
	elif id.contains("vegetto"):
		_badge_color = Color("#46d8ff")
		_frame_color = Color("#28b6f6")
		_border_color = Color("#7ae8ff")
		_set_banner_crop("vegetto")
	elif id.contains("goku"):
		_badge_color = Color("#ffd23f")
		_frame_color = Color("#f5a32a")
		_border_color = Color("#bb66ef")
		_set_banner_crop("goku")
	else:
		_badge_color = Color("#b45cff")
		_frame_color = Color("#9b42e8")
		_border_color = Color("#d88cff")
		dark_badge_text = false
		face.visible = true
		face.texture = load("res://assets/story/portrait_echo.png")

	name_label.add_theme_color_override("font_color", Color("#17101f") if dark_badge_text else Color("#ffffff"))
	queue_redraw()

	if who != _last_speaker:
		_last_speaker = who
		face.modulate.a = 0.0
		var face_tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		face_tw.tween_property(face, "modulate:a", 1.0, 0.16)

	modulate.a = 0.65
	var fade_tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_tw.tween_property(self, "modulate:a", 1.0, 0.14)

func _set_banner_crop(char_id: String) -> void:
	face.visible = true
	var art: Texture2D = load("res://assets/ui/menu/banner_%s.png" % char_id)
	var crop := AtlasTexture.new()
	crop.atlas = art
	crop.region = Rect2(art.get_size() * Vector2(0.20, 0.045), art.get_size() * Vector2(0.53, 0.45))
	face.texture = crop

func _draw() -> void:
	var points := PackedVector2Array([Vector2(20, 517), Vector2(1139, 517), Vector2(1121, 633), Vector2(7, 633)])
	draw_colored_polygon(points, Color("#1a112bf5"))
	points.append(points[0])
	draw_polyline(points, _border_color, 3, true)
	draw_polyline(PackedVector2Array([Vector2(15, 527), Vector2(0, 640), Vector2(1115, 640)]), Color("#652b8f"), 3, true)
	draw_colored_polygon(PackedVector2Array([Vector2(28, 499), Vector2(183, 499), Vector2(171, 627), Vector2(12, 627)]), _frame_color)
	draw_colored_polygon(PackedVector2Array([Vector2(185, 500), Vector2(455, 500), Vector2(432, 534), Vector2(180, 534)]), _badge_color)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 10), Vector2(380, 10), Vector2(358, 81), Vector2(0, 81)]), Color("#1b122cee"))
	draw_line(Vector2(0, 82), Vector2(358, 82), _border_color, 2)
