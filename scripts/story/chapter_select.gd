extends Control
## Manga-arcade Chapter Selector for DRAGON BALL: ECOS matching Story Mode visual direction.

const BASE_W := 1152.0
const BASE_H := 648.0

const C_GOLD := Color("#ffd23f")
const C_ORANGE := Color("#ff942e")
const C_PURPLE_BORDER := Color("#9d52e8")
const C_CYAN := Color("#66d9ff")
const C_MUTED := Color("#b7a3d4")
const C_LOCKED_TEXT := Color("#7d6c96")

var canvas := Control.new()
var foreground_fx := Control.new()
var elapsed := 0.0
var selected_idx := 0

# Left featured detail panel controls
var detail_cap_label := Label.new()
var detail_stage_tex := TextureRect.new()
var detail_title_label := Label.new()
var detail_rival_avatar := TextureRect.new()
var detail_rival_label := Label.new()
var detail_desc_label := Label.new()
var detail_reward_label := Label.new()
var detail_reward_tag := Label.new()

var _chapter_buttons: Array[Button] = []
var _chapter_meta: Array[Dictionary] = []
var _fade_shader: Shader

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	StoryManager.sync_from_save_manager()
	var cfg := Profiles.data()

	_fade_shader = Shader.new()
	_fade_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float mask = smoothstep(0.02, 0.45, UV.x);
	COLOR = vec4(c.rgb * COLOR.rgb, c.a * COLOR.a * mask);
}
"""

	canvas.size = Vector2(BASE_W, BASE_H)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)

	_build_header()
	_build_left_detail_card()
	_build_chapter_rows(cfg)
	_build_footer_bar()

	foreground_fx.size = Vector2(BASE_W, BASE_H)
	foreground_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foreground_fx.draw.connect(_draw_foreground)
	canvas.add_child(foreground_fx)

	resized.connect(_layout)
	_layout()

	# Focus first playable or completed chapter
	var focus_idx := 0
	for i in range(_chapter_buttons.size()):
		if _chapter_meta[i]["available"]:
			focus_idx = i
			if not _chapter_meta[i]["complete"]:
				break
	_chapter_buttons[focus_idx].grab_focus()
	_select_chapter(focus_idx)

	canvas.modulate.a = 0.0
	create_tween().tween_property(canvas, "modulate:a", 1.0, 0.24)

func _layout() -> void:
	var factor := minf(size.x / BASE_W, size.y / BASE_H)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - canvas.size * factor) * 0.5

func _build_header() -> void:
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/ui/brand/ecos.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(24, 10)
	logo.size = Vector2(162, 58)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(logo)

	var title := Label.new()
	title.text = "CAPÍTULOS DE ECOS"
	title.position = Vector2(212, 16)
	title.size = Vector2(680, 48)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", C_GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.10, 0.95))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(title)
	title.add_theme_font_override("font", preload("res://assets/ui/brand/ecos.fnt"))
	title.add_theme_color_override("font_color", Color.WHITE)

func _build_left_detail_card() -> void:
	detail_cap_label.position = Vector2(46, 107)
	detail_cap_label.size = Vector2(210, 26)
	detail_cap_label.add_theme_font_size_override("font_size", 16)
	detail_cap_label.add_theme_color_override("font_color", Color("#180d24"))
	detail_cap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_cap_label)

	detail_stage_tex.position = Vector2(36, 138)
	detail_stage_tex.size = Vector2(316, 168)
	detail_stage_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_stage_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	detail_stage_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_stage_tex)

	detail_title_label.position = Vector2(38, 297)
	detail_title_label.size = Vector2(304, 28)
	detail_title_label.add_theme_font_size_override("font_size", 17)
	detail_title_label.add_theme_color_override("font_color", Color("#ffffff"))
	detail_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	detail_title_label.add_theme_constant_override("shadow_offset_x", 2)
	detail_title_label.add_theme_constant_override("shadow_offset_y", 2)
	detail_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_title_label)

	detail_rival_avatar.position = Vector2(44, 342)
	detail_rival_avatar.size = Vector2(44, 44)
	detail_rival_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_rival_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	detail_rival_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_rival_avatar)

	detail_rival_label.position = Vector2(98, 351)
	detail_rival_label.size = Vector2(250, 28)
	detail_rival_label.add_theme_font_size_override("font_size", 17)
	detail_rival_label.add_theme_color_override("font_color", Color("#f2eaff"))
	detail_rival_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_rival_label)

	detail_desc_label.position = Vector2(42, 398)
	detail_desc_label.size = Vector2(304, 96)
	detail_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_desc_label.add_theme_font_size_override("font_size", 14)
	detail_desc_label.add_theme_color_override("font_color", C_MUTED)
	detail_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_desc_label)

	var rw_badge := ColorRect.new()
	rw_badge.color = Color("#150d26")
	rw_badge.position = Vector2(138, 494)
	rw_badge.size = Vector2(112, 18)
	rw_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(rw_badge)

	var rw_head := Label.new()
	rw_head.text = "RECOMPENSA"
	rw_head.position = Vector2(138, 493)
	rw_head.size = Vector2(112, 20)
	rw_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rw_head.add_theme_font_size_override("font_size", 12)
	rw_head.add_theme_color_override("font_color", C_ORANGE)
	rw_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(rw_head)

	detail_reward_label.position = Vector2(82, 524)
	detail_reward_label.size = Vector2(170, 28)
	detail_reward_label.add_theme_font_size_override("font_size", 18)
	detail_reward_label.add_theme_color_override("font_color", C_GOLD)
	detail_reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_reward_label)

	detail_reward_tag.position = Vector2(238, 528)
	detail_reward_tag.size = Vector2(104, 22)
	detail_reward_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	detail_reward_tag.add_theme_font_size_override("font_size", 12)
	detail_reward_tag.add_theme_color_override("font_color", Color("#7dffcc"))
	detail_reward_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(detail_reward_tag)

func _build_chapter_rows(cfg) -> void:
	var row_x := 396.0
	var row_y := 104.0
	var row_w := 716.0
	var row_h := 70.0
	var row_gap := 8.0

	for i in range(StoryManager.chapters.size()):
		var ch := StoryManager.chapters[i]
		var complete: bool = cfg.get_value("rewards", ch.chapter_id, false)
		var available := complete or ch.chapter_number <= StoryManager.current_chapter_index
		var y := row_y + float(i) * (row_h + row_gap)

		var card := Button.new()
		card.position = Vector2(row_x, y)
		card.size = Vector2(row_w, row_h)
		card.flat = false
		card.clip_contents = true
		card.focus_mode = Control.FOCUS_ALL

		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			var box := StyleBoxFlat.new()
			if state_name in ["focus", "hover", "pressed"]:
				box.bg_color = Color("#24153df2")
				box.border_color = Color("#ffb636")
				box.set_border_width_all(3)
			elif state_name == "disabled":
				box.bg_color = Color("#130d20e0")
				box.border_color = Color("#3a2859")
				box.set_border_width_all(1)
			else:
				box.bg_color = Color("#1c1130ec")
				box.border_color = Color("#5f3894") if available else Color("#3a2859")
				box.set_border_width_all(2 if available else 1)
			box.corner_radius_top_left = 4
			box.corner_radius_top_right = 4
			box.corner_radius_bottom_left = 4
			box.corner_radius_bottom_right = 4
			card.add_theme_stylebox_override(state_name, box)

		# Right panoramic stage preview with smooth fade-in gradient
		var stage_path := _get_stage_art_path(ch)
		if ResourceLoader.exists(stage_path):
			var map_preview := TextureRect.new()
			map_preview.texture = load(stage_path)
			map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			map_preview.position = Vector2(row_w - 252.0, 2.0)
			map_preview.size = Vector2(250.0, row_h - 4.0)
			map_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			map_preview.modulate = Color(1.0, 1.0, 1.0, 0.92 if available else 0.42)
			var mat := ShaderMaterial.new()
			mat.shader = _fade_shader
			map_preview.material = mat
			card.add_child(map_preview)

		# Left angled character cut-in portrait
		var portrait_tex := _get_portrait_texture(ch.chapter_number, ch.opponent_character_id)
		var portrait_wrap := Control.new()
		portrait_wrap.position = Vector2(3.0, 3.0)
		portrait_wrap.size = Vector2(126.0, row_h - 6.0)
		portrait_wrap.clip_contents = true
		portrait_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait_wrap)

		var portrait := TextureRect.new()
		portrait.texture = portrait_tex
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.position = Vector2(0.0, 0.0)
		portrait.size = Vector2(126.0, row_h - 6.0)
		portrait.modulate = Color(1.0, 1.0, 1.0, 1.0) if available else Color(0.55, 0.50, 0.65, 0.85)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_wrap.add_child(portrait)

		# Center title & status (NO emojis!)
		var title_lbl := Label.new()
		title_lbl.text = "%02d · %s" % [ch.chapter_number, ch.title.to_upper()]
		title_lbl.position = Vector2(146.0, 11.0)
		title_lbl.size = Vector2(400.0, 26.0)
		title_lbl.add_theme_font_size_override("font_size", 18)
		title_lbl.add_theme_color_override("font_color", Color("#ffffff") if available else Color("#8f7eab"))
		title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		title_lbl.add_theme_constant_override("shadow_offset_x", 1)
		title_lbl.add_theme_constant_override("shadow_offset_y", 1)
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(title_lbl)

		var status_text := "Completado" if complete else ("Disponible" if available else "Bloqueado")
		var status_lbl := Label.new()
		status_text = "%s · vs %s" % [status_text, _rival_label(ch.opponent_character_id)]
		status_lbl.text = status_text
		status_lbl.position = Vector2(166.0, 39.0)
		status_lbl.size = Vector2(360.0, 22.0)
		status_lbl.add_theme_font_size_override("font_size", 14)
		status_lbl.add_theme_color_override("font_color", C_GOLD if complete else (C_CYAN if available else C_LOCKED_TEXT))
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(status_lbl)

		# Custom vector badge on right if completed (no AI clipart / emoji)
		if complete:
			var badge_bg := ColorRect.new()
			badge_bg.color = Color("#180d24d8")
			badge_bg.position = Vector2(row_w - 134.0, 21.0)
			badge_bg.size = Vector2(118.0, 26.0)
			badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(badge_bg)

			var badge_lbl := Label.new()
			badge_lbl.text = "COMPLETADO"
			badge_lbl.position = Vector2(row_w - 134.0, 23.0)
			badge_lbl.size = Vector2(118.0, 22.0)
			badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge_lbl.add_theme_font_size_override("font_size", 12)
			badge_lbl.add_theme_color_override("font_color", C_GOLD)
			badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(badge_lbl)

		var idx := i
		card.focus_entered.connect(func():
			if selected_idx != idx:
				var am := get_node_or_null("/root/AudioManager")
				if am and am.has_method("play_ui_cue") and card.is_visible_in_tree():
					am.play_ui_cue("move")
			_select_chapter(idx))
		card.mouse_entered.connect(func():
			if selected_idx != idx:
				var am := get_node_or_null("/root/AudioManager")
				if am and am.has_method("play_ui_cue") and card.is_visible_in_tree():
					am.play_ui_cue("move")
			_select_chapter(idx))
		card.pressed.connect(func():
			var am := get_node_or_null("/root/AudioManager")
			if _chapter_meta[idx]["available"]:
				if am and am.has_method("play_ui_cue"):
					am.play_ui_cue("start")
				play(ch.chapter_number)
			else:
				if am and am.has_method("play_ui_cue"):
					am.play_ui_cue("error")
				_select_chapter(idx))

		canvas.add_child(card)
		_chapter_buttons.append(card)
		_chapter_meta.append({
			"chapter": ch,
			"complete": complete,
			"available": available,
			"row_rect": Rect2(row_x, y, row_w, row_h)
		})

	# Wire clean Up/Down focus chain even across locked items so player can inspect all 6 chapters
	for i in range(_chapter_buttons.size()):
		var prev_i := (i - 1 + _chapter_buttons.size()) % _chapter_buttons.size()
		var next_i := (i + 1) % _chapter_buttons.size()
		_chapter_buttons[i].focus_neighbor_top = _chapter_buttons[i].get_path_to(_chapter_buttons[prev_i])
		_chapter_buttons[i].focus_neighbor_bottom = _chapter_buttons[i].get_path_to(_chapter_buttons[next_i])

func _build_footer_bar() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(40, 603)
	row.size = Vector2(880, 32)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(row)

	for pair in [["↑ ↓", "Elegir capítulo"], ["Enter", "Confirmar"], ["Esc", "Volver al menú principal"]]:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pstyle := StyleBoxFlat.new()
		pstyle.bg_color = Color("#1c1130")
		pstyle.border_color = C_GOLD
		pstyle.set_border_width_all(1)
		pstyle.corner_radius_top_left = 3
		pstyle.corner_radius_top_right = 3
		pstyle.corner_radius_bottom_left = 3
		pstyle.corner_radius_bottom_right = 3
		pstyle.content_margin_left = 8
		pstyle.content_margin_right = 8
		pstyle.content_margin_top = 2
		pstyle.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", pstyle)
		var klbl := Label.new()
		klbl.text = pair[0]
		klbl.add_theme_font_size_override("font_size", 13)
		klbl.add_theme_color_override("font_color", C_GOLD)
		pill.add_child(klbl)
		row.add_child(pill)

		var desc := Label.new()
		desc.text = "%s     " % pair[1]
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", Color("#edd9ff"))
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(desc)

	var back_btn := Button.new()
	back_btn.text = "Volver"
	back_btn.position = Vector2(986, 599)
	back_btn.size = Vector2(140, 36)
	back_btn.focus_mode = Control.FOCUS_NONE
	for state_name in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#2a1945") if state_name == "normal" else Color("#43296e")
		box.border_color = C_ORANGE if state_name != "normal" else C_PURPLE_BORDER
		box.set_border_width_all(2)
		box.skew = Vector2(-0.08, 0.0)
		back_btn.add_theme_stylebox_override(state_name, box)
	back_btn.add_theme_color_override("font_color", Color("#ffffff"))
	back_btn.pressed.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("back")
		get_tree().change_scene_to_file(Profiles.MENU))
	canvas.add_child(back_btn)

func _select_chapter(idx: int) -> void:
	if idx < 0 or idx >= _chapter_meta.size():
		return
	selected_idx = idx
	var entry := _chapter_meta[idx]
	var ch: StoryChapter = entry["chapter"]
	var complete: bool = entry["complete"]
	var available: bool = entry["available"]

	detail_cap_label.text = "CAPÍTULO %02d" % ch.chapter_number
	detail_title_label.text = ch.title.to_upper()
	detail_rival_label.text = "Rival: %s" % _rival_label(ch.opponent_character_id)
	detail_desc_label.text = ch.description
	detail_reward_label.text = "+100 MONEDAS"
	detail_reward_tag.text = "COBRADA" if complete else ("DISPONIBLE" if available else "BLOQUEADA")
	detail_reward_tag.add_theme_color_override("font_color", Color("#7dffcc") if complete else (C_GOLD if available else C_LOCKED_TEXT))

	var stage_path := _get_stage_art_path(ch)
	if ResourceLoader.exists(stage_path):
		detail_stage_tex.texture = load(stage_path)

	detail_rival_avatar.texture = _get_rival_square_texture(ch.opponent_character_id)
	queue_redraw()

func _get_stage_art_path(ch: StoryChapter) -> String:
	if ch.chapter_number == 1:
		return "res://assets/story/prologue_sky.png"
	var map := ch.map_id
	if map in ["torneo", "tournament"]:
		map = "torneo_artes_marciales"
	elif map in ["valle_del_fin", "valley_of_end"]:
		map = "valle_del_fin"
	return "res://assets/maps/%s.png" % map

func _get_portrait_texture(chapter_number: int, opponent_id: String) -> Texture2D:
	if chapter_number == 1:
		return _crop_banner("goku")
	var key := opponent_id.to_lower()
	if key in ["naruto", "madara", "vegetto", "goku"]:
		return _crop_banner(key)
	return load("res://assets/story/portrait_echo.png")

func _get_rival_square_texture(opponent_id: String) -> Texture2D:
	var key := opponent_id.to_lower()
	if key in ["naruto", "madara", "vegetto", "goku"]:
		return _crop_banner(key)
	return load("res://assets/story/portrait_echo.png")

func _crop_banner(char_id: String) -> Texture2D:
	var art: Texture2D = load("res://assets/ui/menu/banner_%s.png" % char_id)
	var crop := AtlasTexture.new()
	crop.atlas = art
	crop.region = Rect2(art.get_size() * Vector2(0.18, 0.03), art.get_size() * Vector2(0.58, 0.42))
	return crop

func _rival_label(opp_id: String) -> String:
	match opp_id.to_lower():
		"dummy": return "Eco Inestable"
		"naruto": return "Naruto"
		"madara": return "Madara"
		"vegetto": return "Vegetto"
		"goku_echo": return "Eco de Goku"
		_: return opp_id.capitalize()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	if is_instance_valid(foreground_fx):
		foreground_fx.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d081a"))
	draw_set_transform(canvas.position, 0.0, canvas.scale)

	# Full atmospheric dimension backdrop
	draw_texture_rect(preload("res://assets/maps/dimension_ecos.png"), Rect2(0, 0, BASE_W, BASE_H), false, Color(0.32, 0.24, 0.56))
	draw_rect(Rect2(0, 0, BASE_W, BASE_H), Color(0.07, 0.04, 0.14, 0.48))

	# Subtle animated energy motes
	for i in range(28):
		var px := fmod(float(i) * 89.0 + elapsed * 14.0, BASE_W)
		var py := fposmod(float(i) * 47.0 - elapsed * 9.0, BASE_H)
		draw_rect(Rect2(px, py, 2.5, 2.5), Color(0.75, 0.48, 1.0, 0.55) if i % 2 == 0 else Color(1.0, 0.82, 0.35, 0.55))

	# Top header bar + amber divider
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(BASE_W, 0), Vector2(BASE_W - 28, 76), Vector2(0, 76)]), Color("#160f28f0"))
	draw_line(Vector2(0, 77), Vector2(BASE_W, 77), C_ORANGE, 3.0)

	# Left featured detail card frame
	var card_rect := Rect2(26, 92, 336, 486)
	draw_rect(card_rect, Color("#150d26f4"))
	draw_rect(card_rect, C_ORANGE, false, 2.5)
	draw_rect(Rect2(30, 96, 328, 478), Color("#6d38ad"), false, 1.5)

	# Featured angled CAPITULO badge
	draw_colored_polygon(PackedVector2Array([Vector2(34, 102), Vector2(228, 102), Vector2(212, 134), Vector2(34, 134)]), C_GOLD)

	# Fiery orange-red angled title ribbon across stage image bottom
	draw_colored_polygon(PackedVector2Array([Vector2(30, 290), Vector2(358, 286), Vector2(346, 330), Vector2(30, 332)]), Color("#d85816"))
	draw_line(Vector2(30, 290), Vector2(358, 286), C_GOLD, 2.0)

	# Rival avatar gold trim
	draw_rect(Rect2(42, 340, 48, 48), C_PURPLE_BORDER, false, 2.0)

	# Reward panel inside detail card
	var rw_rect := Rect2(42, 504, 304, 58)
	draw_rect(rw_rect, Color("#1d1234"))
	draw_rect(rw_rect, Color("#7341a8"), false, 1.5)
	# Vector gold coin icon (clean vector shapes, no emoji)
	draw_circle(Vector2(62, 536), 11.0, C_GOLD)
	draw_circle(Vector2(62, 536), 8.0, C_ORANGE)
	draw_circle(Vector2(62, 536), 4.0, C_GOLD)

	# Right chapter list outer container
	var right_rect := Rect2(380, 92, 748, 486)
	draw_rect(right_rect, Color("#130b24ee"))
	draw_rect(right_rect, C_ORANGE, false, 2.5)

	# Footer bar
	draw_rect(Rect2(0, 590, BASE_W, 58), Color("#120b22ee"))
	draw_line(Vector2(0, 590), Vector2(BASE_W, 590), Color("#4f2c7d"), 2.0)

func _draw_foreground() -> void:
	# Draw crisp vector status glyphs ON TOP of chapter cards (star/play/dash — zero emoji!)
	for i in range(_chapter_meta.size()):
		var meta := _chapter_meta[i]
		var r: Rect2 = meta["row_rect"]
		var gx := r.position.x + 153.0
		var gy := r.position.y + 50.0
		if meta["complete"]:
			foreground_fx.draw_colored_polygon(PackedVector2Array([
				Vector2(gx, gy - 5.5), Vector2(gx + 5.5, gy),
				Vector2(gx, gy + 5.5), Vector2(gx - 5.5, gy)
			]), C_GOLD)
		elif meta["available"]:
			foreground_fx.draw_colored_polygon(PackedVector2Array([
				Vector2(gx - 4.0, gy - 5.0), Vector2(gx + 5.0, gy), Vector2(gx - 4.0, gy + 5.0)
			]), C_CYAN)
		else:
			foreground_fx.draw_rect(Rect2(gx - 4.5, gy - 1.5, 9.0, 3.0), C_LOCKED_TEXT)

func play(number: int) -> void:
	var cfg := Profiles.data()
	var ch := StoryManager.chapters[number - 1]
	if number <= StoryManager.current_chapter_index or cfg.get_value("rewards", ch.chapter_id, false):
		StoryManager.load_chapter(number)
		StoryManager.open_current_chapter()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ui_cue"):
			am.play_ui_cue("back")
		get_tree().change_scene_to_file(Profiles.MENU)
